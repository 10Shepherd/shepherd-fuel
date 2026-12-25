Refuel = {}

local busy = false
local activeId -- session id from the server, set while a refuel is running
local result -- what the server said when it ended

local function notify(type, message)
    lib.notify({ type = type, description = message })
end

function Refuel.isBusy()
    return busy
end

local function getBoxDistance(vehicle, coords, min, max)
    local offset = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z)

    return #(
        offset
        - vec3(
            Fuel.clamp(offset.x, min.x, max.x),
            Fuel.clamp(offset.y, min.y, max.y),
            Fuel.clamp(offset.z, min.z, max.z)
        )
    )
end

-- Distance from a point to the vehicle's bounding box, so long vehicles work the same as small ones
function Refuel.getDistance(vehicle, coords)
    return getBoxDistance(vehicle, coords, GetModelDimensions(GetEntityModel(vehicle)))
end

-- The same, for measuring one vehicle against many points. Only looks the bounding box up once.
function Refuel.distanceFrom(vehicle)
    local min, max

    return function(coords)
        if not min then
            min, max = GetModelDimensions(GetEntityModel(vehicle))
        end

        return getBoxDistance(vehicle, coords, min, max)
    end
end

-- Not many vehicles have a petrol cap bone, so fall back to a rear wheel
local capBones = { 'petrolcap', 'petroltank_l', 'petroltank_r', 'petroltank', 'wheel_lr', 'wheel_rr' }

-- Where to stand and what to look at. No stand point for boats and aircraft, their bounding boxes are mostly wing.
local function getPositions(vehicle)
    local vehicleType = GetVehicleType(vehicle)
    if vehicleType ~= 'automobile' and vehicleType ~= 'bike' then return nil, GetEntityCoords(vehicle) end

    local min, max = GetModelDimensions(GetEntityModel(vehicle))
    local offset

    for i = 1, #capBones do
        local bone = GetEntityBoneIndexByName(vehicle, capBones[i])

        if bone ~= -1 then
            local coords = GetWorldPositionOfEntityBone(vehicle, bone)
            offset = GetOffsetFromEntityGivenWorldCoords(vehicle, coords.x, coords.y, coords.z)
            break
        end
    end

    offset = offset or vec3(0.0, min.y * 0.6, 0.0)

    local side = offset.x
    if math.abs(side) < 0.2 then -- in the middle, like on a bike, so use the side the player is on
        local ped = GetEntityCoords(cache.ped)
        side = GetOffsetFromEntityGivenWorldCoords(vehicle, ped.x, ped.y, ped.z).x
    end

    local edge = side < 0 and min.x or max.x
    local gap = side < 0 and -0.5 or 0.5

    return GetOffsetFromEntityInWorldCoords(vehicle, edge + gap, offset.y, 0.0),
        GetOffsetFromEntityInWorldCoords(vehicle, edge, offset.y, 0.0)
end

local function flatDistance(a, b)
    return #(vec2(a.x, a.y) - vec2(b.x, b.y))
end

local function approach(vehicle, station, dispenser)
    local stand, face = getPositions(vehicle)

    local canWalk = Config.Refuel.walkToVehicle
        and station
        and stand
        and #(stand - station.dispensers[dispenser]) <= station.hose

    if canWalk and flatDistance(GetEntityCoords(cache.ped), stand) > 0.7 then
        TaskFollowNavMeshToCoord(cache.ped, stand.x, stand.y, stand.z, 1.0, 6000, 0.25, 0, 40000.0)

        local timeout = GetGameTimer() + 6000
        while GetGameTimer() < timeout and flatDistance(GetEntityCoords(cache.ped), stand) > 0.7 do
            if IsEntityDead(cache.ped) or cache.vehicle then return end
            Wait(100)
        end

        ClearPedTasks(cache.ped)
    end

    TaskTurnPedToFaceCoord(cache.ped, face.x, face.y, face.z, 1000)
    Wait(800)

    return face
end

-- Load the dict ourselves first. ox_lib throws on a bad one, and a missing animation shouldn't stop a refuel.
local function loadAnimation(name)
    local data = Config.Animations[name]
    local anim = data and data.anim
    if not anim then return end

    if not pcall(lib.requestAnimDict, anim.dict, 3000) then
        lib.print.warn(("couldn't load animation '%s', carrying on without it"):format(anim.dict))
        return
    end

    return lib.table.clone(anim) -- ox_lib may change the table, so hand it a copy
end

local function request(name, data)
    local response = lib.callback.await('shepherd-fuel:server:' .. name, false, data)
    if type(response) ~= 'table' then response = { error = 'invalid_request' } end

    if response.error then
        notify('error', locale(response.error))
        return
    end

    return response
end

local function askTarget(quote, title)
    local min = math.floor(quote.fuel) + 1
    if min >= 100 then return 100 end

    local fuelType = Config.FuelTypes[quote.fuelType]
    local description = locale('dialog_fill', fuelType.label, quote.units, fuelType.unit)

    local input = lib.inputDialog(('%s: %s'):format(title, description), {
        { type = 'slider', label = locale('dialog_target') .. ' (%)', default = 100, min = min, max = 100, step = 1 },
    })

    return input and math.floor(tonumber(input[1]) or 100)
end

local function showResult(data)
    local message
    local isComplete = data.reason == 'complete'

    if data.units < 0.05 then
        message = locale('stopped_nothing')
    elseif data.mode == 'siphon' then
        message = locale('done_siphon', data.units, data.unit)
    elseif isComplete then
        message = locale(data.electric and 'done_charge' or 'done_refuel', data.units, data.unit)
    else
        message = locale('stopped_refuel', data.units, data.unit)
    end

    if not isComplete and data.reason ~= 'cancelled' then notify('error', locale(data.reason)) end

    notify(isComplete and 'success' or 'inform', message)
end

RegisterNetEvent('shepherd-fuel:client:finished', function(id, data)
    if source == '' then return end -- only the server can send this

    result = { id = id, data = data }

    if id == activeId and lib.progressActive() then lib.cancelProgress() end
end)

local modes = {
    pump = { animation = 'pump', label = 'progress_refuel' },
    charger = { animation = 'charger', label = 'progress_charge' },
    can = { animation = 'jerryCan', label = 'progress_pour' },
    siphon = { animation = 'siphon', label = 'progress_siphon' },
}

-- mode is 'pump', 'can' or 'siphon'. Only 'pump' has a station.
local function fill(mode, vehicle, station, dispenser)
    if not NetworkGetEntityIsNetworked(vehicle) then return notify('error', locale('not_networked')) end

    local data = {
        mode = mode,
        netId = NetworkGetNetworkIdFromEntity(vehicle),
        station = station and station.id,
        dispenser = dispenser,
    }

    local quote = request('quote', data)
    if not quote then return end

    if station then
        data.target = askTarget(quote, station.label)
        if not data.target then return end
    end

    if not DoesEntityExist(vehicle) then return notify('error', locale('vehicle_gone')) end

    local display = modes[station and station.electric and 'charger' or mode]
    local anim = loadAnimation(display.animation)

    local position = approach(vehicle, station, dispenser)
    if IsEntityDead(cache.ped) or cache.vehicle then return end

    result = nil
    local session = request('start', data)
    if not session then return end

    activeId = session.id

    -- The bar is only for show, the server keeps its own time
    if not (result and result.id == activeId) then
        local completed = lib.progressCircle({
            label = locale(display.label),
            duration = session.duration,
            position = 'bottom',
            useWhileDead = false,
            canCancel = true,
            disable = { move = true, car = true, combat = true },
            anim = anim,
        })

        if not completed and not (result and result.id == activeId) then
            TriggerServerEvent('shepherd-fuel:server:stop', activeId)
        end
    end

    local timeout = GetGameTimer() + 5000
    while not (result and result.id == activeId) and GetGameTimer() < timeout do
        Wait(50)
    end

    if result and result.id == activeId then
        activeId = nil
        showResult(result.data)

        -- Explosion type 3 is a molotov. The game syncs it to everyone.
        if result.data.reason == 'fire' and position then
            AddExplosion(position.x, position.y, position.z, 3, 0.5, true, false, 0.5)
        end
    else
        notify('error', locale('timed_out'))
    end
end

-- Runs one action at a time and always cleans up, even if it errors
local function run(action, ...)
    if busy or lib.progressActive() then return notify('error', locale('busy')) end
    if cache.vehicle or IsEntityDead(cache.ped) then return notify('error', locale('invalid_state')) end

    busy = true
    local ok, err = pcall(action, ...)

    if activeId then
        TriggerServerEvent('shepherd-fuel:server:stop', activeId)
        activeId = nil
    end

    busy = false

    if not ok then
        lib.print.error(err)
        notify('error', locale('invalid_request'))
    end
end

function Refuel.atStation(vehicle, station, dispenser)
    run(fill, 'pump', vehicle, station, dispenser)
end

function Refuel.fromCan(vehicle)
    run(fill, 'can', vehicle)
end

function Refuel.siphon(vehicle)
    run(fill, 'siphon', vehicle)
end

local function fillCan(station, dispenser)
    local options = {}

    for _, fuelType in ipairs(Config.JerryCan.fuelTypes) do
        if Fuel.sells(station, fuelType) then
            options[#options + 1] = { value = fuelType, label = Config.FuelTypes[fuelType].label }
        end
    end

    local input = lib.inputDialog(locale('dialog_can'), {
        {
            type = 'select',
            label = locale('dialog_can_type'),
            options = options,
            default = options[1].value,
            required = true,
        },
    })

    if not input then return end

    local response = request('fillCan', { station = station.id, dispenser = dispenser, fuelType = input[1] })
    if not response then return end

    notify('success', locale(response.refilled and 'can_refilled' or 'can_given'))
end

function Refuel.fillCan(station, dispenser)
    run(fillCan, station, dispenser)
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource or not busy then return end

    -- ox_lib owns the animation and drops it when the progress ends
    if lib.progressActive() then lib.cancelProgress() end
    lib.closeInputDialog()
    ClearPedTasks(cache.ped)
end)

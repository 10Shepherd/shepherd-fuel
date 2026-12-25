local active = {} -- [station id] = station, only the ones close enough to matter
local props = {} -- [station id] = spawned objects

local function deleteProps(id)
    for _, object in ipairs(props[id] or {}) do
        if DoesEntityExist(object) then DeleteEntity(object) end
    end

    props[id] = nil
end

-- Local objects, so nothing is networked. The target zone works even if the model doesn't load.
local function spawnProps(station)
    local ok, model = pcall(lib.requestModel, station.prop, 5000)
    if not ok then return lib.print.warn(("couldn't load prop '%s' for %s"):format(station.prop, station.label)) end

    -- The player may have left while it loaded
    if active[station.id] and not props[station.id] then
        local objects = {}

        for i, coords in ipairs(station.dispensers) do
            local object = CreateObjectNoOffset(model, coords.x, coords.y, coords.z, false, false, false)

            if object ~= 0 then
                SetEntityHeading(object, station.headings[i])
                PlaceObjectOnGroundProperly(object)
                FreezeEntityPosition(object, true)
                objects[#objects + 1] = object
            end
        end

        props[station.id] = objects
    end

    SetModelAsNoLongerNeeded(model)
end

-- Closest dispenser that passes the filter. measure returns the distance to a dispenser.
local function findDispenser(measure, filter)
    local bestStation, bestId, bestDistance

    for _, station in pairs(active) do
        if filter(station) then
            for id = 1, #station.dispensers do
                local distance = measure(station.dispensers[id])

                if distance <= station.hose and (not bestDistance or distance < bestDistance) then
                    bestStation, bestId, bestDistance = station, id, distance
                end
            end
        end
    end

    return bestStation, bestId, bestDistance
end

local function isElectric(station)
    return station.electric
end

local function isLiquid(station)
    return not station.electric
end

local function isMapPump(station)
    return not station.electric and not station.prop
end

local function findForVehicle(vehicle, filter)
    return findDispenser(Refuel.distanceFrom(vehicle), filter)
end

-- Match a pump prop to its entry in Config.Stations. Stations that spawn their own props use zones instead.
local function findForPump(entity)
    local coords = GetEntityCoords(entity)

    local station, id, distance = findDispenser(function(dispenser)
        return #(coords - dispenser)
    end, isMapPump)

    if distance and distance <= 2.5 then return station, id end
end

local function fillNearestVehicle(station, dispenser)
    local coords = station.dispensers[dispenser]
    local best, bestDistance

    for _, vehicle in ipairs(GetGamePool('CVehicle')) do
        if #(GetEntityCoords(vehicle) - coords) < station.hose + 40.0 and Fuel.getProfile(vehicle).fuel then
            local distance = Refuel.getDistance(vehicle, coords)

            if distance <= station.hose and (not bestDistance or distance < bestDistance) then
                best, bestDistance = vehicle, distance
            end
        end
    end

    if not best then return lib.notify({ type = 'error', description = locale('no_vehicle') }) end

    Refuel.atStation(best, station, dispenser)
end

local function sellsCans(station)
    if not Config.JerryCan.enabled then return false end

    for _, fuelType in ipairs(Config.JerryCan.fuelTypes) do
        if Fuel.sells(station, fuelType) then return true end
    end

    return false
end

local reach = Config.Distances.target

-- Pumps that are already on the map
exports.ox_target:addModel(Config.PumpModels, {
    {
        name = 'shepherd-fuel:pump',
        icon = 'fa-solid fa-gas-pump',
        label = locale('target_refuel'),
        distance = reach,
        canInteract = function(entity)
            return not Refuel.isBusy() and findForPump(entity) ~= nil
        end,
        onSelect = function(data)
            local station, dispenser = findForPump(data.entity)
            if station then fillNearestVehicle(station, dispenser) end
        end,
    },
    {
        name = 'shepherd-fuel:pump_can',
        icon = 'fa-solid fa-fill-drip',
        label = locale('target_fill_can'),
        distance = reach,
        canInteract = function(entity)
            if Refuel.isBusy() then return false end
            local station = findForPump(entity)
            return station ~= nil and sellsCans(station)
        end,
        onSelect = function(data)
            local station, dispenser = findForPump(data.entity)
            if station then Refuel.fillCan(station, dispenser) end
        end,
    },
})

-- Chargers and pumps this script spawns
local function addZones(station)
    for id, coords in ipairs(station.dispensers) do
        local options = {
            {
                name = 'shepherd-fuel:fill',
                icon = station.electric and 'fa-solid fa-charging-station' or 'fa-solid fa-gas-pump',
                label = locale(station.electric and 'target_charge' or 'target_refuel'),
                distance = reach,
                canInteract = function()
                    return not Refuel.isBusy()
                end,
                onSelect = function()
                    fillNearestVehicle(station, id)
                end,
            },
        }

        if sellsCans(station) then
            options[2] = {
                name = 'shepherd-fuel:can',
                icon = 'fa-solid fa-fill-drip',
                label = locale('target_fill_can'),
                distance = reach,
                canInteract = function()
                    return not Refuel.isBusy()
                end,
                onSelect = function()
                    Refuel.fillCan(station, id)
                end,
            }
        end

        exports.ox_target:addSphereZone({
            coords = coords + vec3(0.0, 0.0, 1.0),
            radius = 1.2,
            options = options,
        })
    end
end

local canWeapon = Fuel.hash(Config.JerryCan.weapon)

local function vehicleOption(name, icon, label, filter)
    return {
        name = name,
        icon = icon,
        label = label,
        distance = reach,
        canInteract = function(entity)
            return next(active) ~= nil
                and not Refuel.isBusy()
                and Fuel.getProfile(entity).fuel ~= nil
                and findForVehicle(entity, filter) ~= nil
        end,
        onSelect = function(data)
            local station, dispenser = findForVehicle(data.entity, filter)
            if station then Refuel.atStation(data.entity, station, dispenser) end
        end,
    }
end

local vehicleOptions = {
    vehicleOption('shepherd-fuel:refuel', 'fa-solid fa-gas-pump', locale('target_refuel'), isLiquid),
    vehicleOption('shepherd-fuel:charge', 'fa-solid fa-charging-station', locale('target_charge'), isElectric),
}

local function canUseCan(vehicle)
    return not Refuel.isBusy()
        and Fuel.hash(GetSelectedPedWeapon(cache.ped)) == canWeapon
        and Fuel.getProfile(vehicle).fuel ~= nil
end

if Config.JerryCan.enabled then
    vehicleOptions[3] = {
        name = 'shepherd-fuel:pour',
        icon = 'fa-solid fa-fill-drip',
        label = locale('target_pour_can'),
        distance = Config.Distances.jerryCan,
        canInteract = canUseCan,
        onSelect = function(data)
            Refuel.fromCan(data.entity)
        end,
    }

    if Config.JerryCan.siphon.enabled then
        vehicleOptions[4] = {
            name = 'shepherd-fuel:siphon',
            icon = 'fa-solid fa-droplet',
            label = locale('target_siphon'),
            distance = Config.Distances.jerryCan,
            canInteract = canUseCan,
            onSelect = function(data)
                Refuel.siphon(data.entity)
            end,
        }
    end
end

exports.ox_target:addGlobalVehicle(vehicleOptions)

local blips = {}

local function addBlip(station)
    local kind = station.electric and 'electric' or station.fuels[1] == 'aviation' and 'aviation' or 'fuel'
    local settings = Config.Blips[kind]
    if not settings.enabled or not station.blip then return end

    local blip = AddBlipForCoord(station.center.x, station.center.y, station.center.z)
    SetBlipSprite(blip, settings.sprite)
    SetBlipColour(blip, settings.color)
    SetBlipScale(blip, settings.scale)
    SetBlipAsShortRange(blip, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(locale('blip_' .. kind))
    EndTextCommandSetBlipName(blip)

    blips[#blips + 1] = blip
end

for _, station in ipairs(Fuel.stations) do
    addBlip(station)
    if station.prop then addZones(station) end

    lib.points.new({
        coords = station.center,
        distance = station.radius + (station.prop and 80.0 or 50.0),
        onEnter = function()
            active[station.id] = station
            if station.prop then CreateThread(function()
                spawnProps(station)
            end) end
        end,
        onExit = function()
            active[station.id] = nil
            deleteProps(station.id)
        end,
    })
end

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    -- ox_target drops our options and zones on its own
    for id in pairs(props) do
        deleteProps(id)
    end
    for _, blip in ipairs(blips) do
        RemoveBlip(blip)
    end
end)

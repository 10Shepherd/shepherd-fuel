-- The source of truth for fuel. Entity(vehicle).state.fuel is a copy published from here for clients to read,
-- and is never read back.

Ledger = {}

local key = Config.State.key
local records = {} -- [vehicle] = { fuel, published, profile }

local function publish(vehicle, record)
    record.published = math.floor(record.fuel * 100 + 0.5) / 100
    Entity(vehicle).state:set(key, record.published, true)
end

local function setFuel(vehicle, record, fuel, force)
    record.fuel = Fuel.clamp(fuel, 0.0, 100.0)

    local change = math.abs(record.fuel - record.published)
    local ranOut = record.fuel == 0 and record.published > 0

    if ranOut or change >= Config.State.publishStep or (force and change > 0) then
        publish(vehicle, record)
    end
end

-- Returns the vehicle's record, creating it if needed. Nil if it isn't a vehicle that uses fuel.
function Ledger.track(vehicle)
    local record = records[vehicle]
    if record then return record end

    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then return end

    local profile = Fuel.getProfile(vehicle)
    if not profile.fuel then return end

    local fuel = Config.State.initialMin + math.random() * (Config.State.initialMax - Config.State.initialMin)

    record = { fuel = fuel, published = fuel, profile = profile }
    records[vehicle] = record
    publish(vehicle, record)

    return record
end

function Ledger.set(vehicle, fuel)
    local record = Ledger.track(vehicle)
    if not record then return false end

    setFuel(vehicle, record, fuel, true)
    return true
end

function Ledger.add(vehicle, percent)
    local record = Ledger.track(vehicle)
    if not record then return false end

    setFuel(vehicle, record, record.fuel + percent)
    return true
end

-- Push the exact level out, ignoring publishStep
function Ledger.flush(vehicle)
    local record = records[vehicle]

    if record and DoesEntityExist(vehicle) then
        setFuel(vehicle, record, record.fuel, true)
    end
end

function Ledger.export()
    local vehicles = {}

    for vehicle, record in pairs(records) do
        if DoesEntityExist(vehicle) then
            vehicles[#vehicles + 1] = {
                netId = NetworkGetNetworkIdFromEntity(vehicle),
                model = Fuel.hash(GetEntityModel(vehicle)),
                fuel = record.fuel
            }
        end
    end

    return vehicles
end

for _, saved in ipairs(Snapshot.vehicles) do
    local vehicle = NetworkGetEntityFromNetworkId(saved.netId)

    if vehicle ~= 0 and DoesEntityExist(vehicle) and Fuel.hash(GetEntityModel(vehicle)) == saved.model then
        Ledger.set(vehicle, saved.fuel)
    end
end

-- Without sv_stateBagStrictMode a client can write to the state of entities it owns. Put our value back when it does.
AddStateBagChangeHandler(key, nil, function(bagName, _, value)
    if bagName:sub(1, 7) ~= 'entity:' then return end

    local vehicle = GetEntityFromStateBagName(bagName)
    local record = records[vehicle]
    if not record or record.restoring then return end
    if type(value) == 'number' and math.abs(value - record.published) < 0.01 then return end

    -- The write lands after this handler returns, so correct it a moment later. The flag keeps spam to one timer.
    record.restoring = true

    SetTimeout(250, function()
        record.restoring = nil

        if records[vehicle] == record and DoesEntityExist(vehicle) then
            publish(vehicle, record)
        end
    end)
end)

AddEventHandler('entityRemoved', function(entity)
    records[entity] = nil
end)

-- Percent used over the given number of seconds
local function getUsage(vehicle, profile, seconds)
    local settings = Config.Consumption
    local speed = math.min(#GetEntityVelocity(vehicle), 150.0)
    local highSpeed = settings.highSpeed / 3.6
    local penalty = 1.0 + math.max(0.0, speed / highSpeed - 1.0) * settings.highSpeedPenalty

    local usage = profile.idle * seconds / 60
    usage = usage + speed * seconds / 1000 * profile.perKm * penalty

    if profile.fuel.liquid and GetVehiclePetrolTankHealth(vehicle) < settings.leakBelowHealth then
        usage = usage + settings.leakPerMinute * seconds / 60
    end

    return usage * settings.multiplier
end

local function consume(seconds)
    for vehicle, record in pairs(records) do
        if not DoesEntityExist(vehicle) then
            records[vehicle] = nil
        elseif record.fuel > 0 and GetIsVehicleEngineRunning(vehicle) and NetworkGetEntityOwner(vehicle) > 0 then
            -- With no owner nobody is simulating it, and the engine and speed are left over from whoever was
            setFuel(vehicle, record, record.fuel - getUsage(vehicle, record.profile, seconds))
        end
    end
end

CreateThread(function()
    local last = GetGameTimer()

    while true do
        Wait(Config.Consumption.interval)

        for _, player in ipairs(GetPlayers()) do
            local ped = GetPlayerPed(player)
            local vehicle = ped ~= 0 and GetVehiclePedIsIn(ped, false) or 0

            if vehicle ~= 0 then Ledger.track(vehicle) end
        end

        local now = GetGameTimer()
        local seconds = math.min((now - last) / 1000, 5.0) -- a server hitch shouldn't drain everyone
        last = now

        if Config.Consumption.enabled then consume(seconds) end
    end
end)

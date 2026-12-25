-- Copies fuel from the state bag into the game. Nothing here sends anything to the server.

State = {}

local key = Config.State.key

function State.getFuel(vehicle)
    local fuel = Entity(vehicle).state[key]
    return type(fuel) == 'number' and fuel or nil
end

local function applyFuel(vehicle, fuel)
    if math.abs(GetVehicleFuelLevel(vehicle) - fuel) > 0.05 then
        SetVehicleFuelLevel(vehicle, fuel + 0.0)
    end
end

-- The game's own fuel use would fight with the server's numbers
SetFuelConsumptionState(false)

AddStateBagChangeHandler(key, nil, function(bagName, _, value)
    if type(value) ~= 'number' then return end

    local vehicle = GetEntityFromStateBagName(bagName)
    if vehicle ~= 0 and IsEntityAVehicle(vehicle) then
        applyFuel(vehicle, value)
    end
end)

local function warnIfLow(vehicle, fuel, last)
    if fuel >= last then return end

    local isElectric = Fuel.getProfile(vehicle).fuelType == 'electric'

    if fuel <= 0 then
        return lib.notify({ type = 'error', description = locale(isElectric and 'out_of_battery' or 'out_of_fuel') })
    end

    for _, level in ipairs(Config.LowFuelWarnings) do
        if fuel <= level and last > level then
            return lib.notify({
                type = 'warning',
                description = locale(isElectric and 'low_battery' or 'low_fuel', math.ceil(fuel))
            })
        end
    end
end

local current = 0

-- Runs once a second, only while you're in a vehicle
local function watchVehicle(vehicle)
    current = current + 1
    local id = current
    local last = 101

    CreateThread(function()
        Wait(0) -- ox_lib updates cache.vehicle after telling us about it

        while id == current and cache.vehicle == vehicle and DoesEntityExist(vehicle) do
            local fuel = State.getFuel(vehicle)
            local isEmpty = false

            if fuel then
                -- Catches vehicles that streamed in after their state did
                applyFuel(vehicle, fuel)

                if cache.seat == -1 then
                    warnIfLow(vehicle, fuel, last)
                    last = fuel

                    isEmpty = fuel <= 0
                    if isEmpty and GetIsVehicleEngineRunning(vehicle) then
                        SetVehicleEngineOn(vehicle, false, true, false)
                    end
                end
            end

            Wait(isEmpty and 250 or 1000)
        end
    end)
end

lib.onCache('vehicle', function(vehicle)
    if vehicle then watchVehicle(vehicle) end
end)

if cache.vehicle then watchVehicle(cache.vehicle) end

exports('GetFuel', State.getFuel)

exports('GetFuelType', function(vehicle)
    return Fuel.getProfile(vehicle).fuelType
end)

local limits = {} -- [source] = { [action] = time it's allowed again }

local function isLimited(source, action)
    local now = GetGameTimer()
    local player = limits[source]

    if not player then
        player = {}
        limits[source] = player
    end

    if (player[action] or 0) > now then return true end

    player[action] = now + Config.RateLimits[action]
    return false
end

-- Turns whatever the client sent into a request with a real vehicle, or nil
local function parseRequest(data)
    if type(data) ~= 'table' or math.type(data.netId) ~= 'integer' or data.netId <= 0 then return end

    local vehicle = NetworkGetEntityFromNetworkId(data.netId)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then return end

    if data.mode == 'pump' then
        return { mode = 'pump', vehicle = vehicle, station = data.station, dispenser = data.dispenser }
    end

    if not Config.JerryCan.enabled then return end

    if data.mode == 'can' or data.mode == 'siphon' and Config.JerryCan.siphon.enabled then
        return { mode = data.mode, vehicle = vehicle }
    end
end

-- Every callback returns a table: { error = locale key } or the result

lib.callback.register('shepherd-fuel:server:quote', function(source, data)
    if isLimited(source, 'quote') then return { error = 'slow_down' } end

    local request = parseRequest(data)
    if not request then return { error = 'invalid_request' } end

    local quote, reason = Sessions.quote(source, request)
    if not quote then return { error = reason } end

    return {
        fuel = quote.fuel,
        units = quote.units,
        tank = quote.profile.tank,
        fuelType = quote.profile.fuelType,
    }
end)

lib.callback.register('shepherd-fuel:server:start', function(source, data)
    if isLimited(source, 'start') then return { error = 'slow_down' } end

    local request = parseRequest(data)
    if not request then return { error = 'invalid_request' } end

    local target

    if request.mode == 'pump' then
        target = data.target
        if not Fuel.isNumber(target) or target % 1 ~= 0 or target < 1 or target > 100 then
            return { error = 'invalid_amount' }
        end
    end

    local session, reason = Sessions.start(source, request, target)
    return session or { error = reason }
end)

RegisterNetEvent('shepherd-fuel:server:stop', function(id)
    Sessions.stop(source, id)
end)

lib.callback.register('shepherd-fuel:server:fillCan', function(source, data)
    if isLimited(source, 'fillCan') then return { error = 'slow_down' } end
    if Sessions.isBusy(source) then return { error = 'busy' } end
    if not Config.JerryCan.enabled or type(data) ~= 'table' then return { error = 'invalid_request' } end

    local ped, reason = Sessions.checkPlayer(source)
    if not ped then return { error = reason } end

    local station, stationReason = Sessions.checkDispenser(source, data.station, data.dispenser)
    if not station then return { error = stationReason } end

    local fuelType = data.fuelType
    if type(fuelType) ~= 'string' or not JerryCan.allows(fuelType) or not Fuel.sells(station, fuelType) then
        return { error = 'invalid_request' }
    end

    local result, fillReason = JerryCan.fill(source, fuelType)

    if result then
        StaffLog('jerryCanFilled', source, { station = station, amount = Config.FuelTypes[fuelType].label })
    end

    return result or { error = fillReason }
end)

RegisterNetEvent('shepherd-fuel:server:holdCan', function()
    if Config.JerryCan.enabled and not isLimited(source, 'holdCan') then JerryCan.hold(source) end
end)

RegisterNetEvent('shepherd-fuel:server:spill', function(units)
    if not Fuel.isNumber(units) or isLimited(source, 'spill') or Sessions.isBusy(source) then return end
    JerryCan.spill(source, units)
end)

RegisterNetEvent('shepherd-fuel:server:lostCan', function()
    if not Sessions.isBusy(source) then JerryCan.lose(source) end
end)

AddEventHandler('playerDropped', function()
    Sessions.drop(source)
    limits[source] = nil
end)

AddEventHandler('onResourceStop', function(resource)
    if resource ~= cache.resource then return end

    Sessions.stopAll()
    Snapshot.save(Ledger.export(), JerryCan.export())
end)

if Config.AdminCommand.enabled then
    lib.addCommand(Config.AdminCommand.name, {
        help = locale('command_help'),
        params = { { name = 'percent', type = 'number', help = '0-100' } },
        restricted = Config.AdminCommand.group,
    }, function(source, args)
        if source == 0 or not Fuel.isNumber(args.percent) then return end

        local vehicle = GetVehiclePedIsIn(GetPlayerPed(source), false)
        local ok = Ledger.set(vehicle, args.percent)

        if ok then StaffLog('setFuel', source, { vehicle = vehicle }) end

        TriggerClientEvent('ox_lib:notify', source, {
            type = ok and 'success' or 'error',
            description = ok and locale('command_done', math.floor(Fuel.clamp(args.percent, 0, 100)))
                or locale('command_no_vehicle'),
        })
    end)
end

-- Server exports. All of them take a vehicle entity handle, not a network id.

exports('GetFuel', function(vehicle)
    local record = Ledger.track(vehicle)
    return record and record.fuel
end)

exports('SetFuel', function(vehicle, percent)
    if not Fuel.isNumber(percent) then error('SetFuel needs a number from 0 to 100') end
    return Ledger.set(vehicle, percent)
end)

exports('GetFuelType', function(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then return end
    return Fuel.getProfile(vehicle).fuelType
end)

-- Catch config typos at startup rather than at the pump
local function checkConfig()
    local function check(fuelType, where)
        if fuelType and fuelType ~= 'none' and not Config.FuelTypes[fuelType] then
            lib.print.error(("%s uses fuel type '%s', which isn't in Config.FuelTypes"):format(where, fuelType))
        end
    end

    check(Config.DefaultVehicle.fuelType, 'Config.DefaultVehicle')
    check(Config.ElectricVehicle.fuelType, 'Config.ElectricVehicle')
    for name, data in pairs(Config.Types) do
        check(data.fuelType, 'Config.Types.' .. name)
    end
    for class, data in pairs(Config.Classes) do
        check(data.fuelType, ('Config.Classes[%s]'):format(class))
    end
    for model, data in pairs(Config.Models) do
        check(data.fuelType, 'Config.Models.' .. model)
    end
    for _, fuelType in ipairs(Config.JerryCan.fuelTypes) do
        check(fuelType, 'Config.JerryCan')
    end
    check(Config.JerryCan.startingFuel, 'Config.JerryCan.startingFuel')

    for _, station in ipairs(Fuel.stations) do
        for _, fuelType in ipairs(station.fuels) do
            check(fuelType, station.label)
        end

        if #station.fuels > 1 and Fuel.sells(station, 'electric') then
            lib.print.error(('%s sells electricity and fuel, split it into two stations'):format(station.label))
        end
    end
end

checkConfig()

if Config.VersionCheck then lib.versionCheck('10Shepherd/shepherd-fuel') end

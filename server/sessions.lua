-- A session is one player filling, or siphoning, one vehicle. The server decides how fast it goes and when it's done.
-- The client only asks to start or stop.

Sessions = {}

local byPlayer = {}
local byVehicle = {}
local nextId = 0
local running = false
local tolerance = Config.Distances.tolerance

local function isAlive(ped)
    return ped ~= 0 and DoesEntityExist(ped) and GetEntityHealth(ped) > 0
end

function Sessions.checkPlayer(source)
    local ped = GetPlayerPed(source)

    if not isAlive(ped) then return nil, 'invalid_state' end
    if GetVehiclePedIsIn(ped, false) ~= 0 then return nil, 'leave_vehicle' end

    return ped
end

function Sessions.checkDispenser(source, stationId, dispenserId)
    local station = math.type(stationId) == 'integer' and Fuel.stations[stationId]
    local dispenser = station and math.type(dispenserId) == 'integer' and station.dispensers[dispenserId]
    if not dispenser then return nil, 'invalid_request' end

    local distance = #(GetEntityCoords(GetPlayerPed(source)) - dispenser)
    if distance > station.hose + tolerance then return nil, 'too_far_pump' end

    return station, dispenser
end

-- Whether an engine that's running is fine, or at least only dangerous
local function allowsEngine(profile, mode)
    if not Config.Refuel.requireEngineOff then return true end
    return Config.EngineFire.enabled and mode ~= 'siphon' and profile.fuel ~= nil and profile.fuel.liquid
end

local function isOccupied(vehicle)
    for seat = -1, 14 do
        if GetPedInVehicleSeat(vehicle, seat) ~= 0 then return true end
    end

    return false
end

-- Checks everything about a refuel that can change while it's running.
-- request = { mode = 'pump', vehicle, station, dispenser } or { mode = 'can' or 'siphon', vehicle }
function Sessions.check(source, request)
    local ped, reason = Sessions.checkPlayer(source)
    if not ped then return false, reason end

    local vehicle = request.vehicle
    if not DoesEntityExist(vehicle) then return false, 'vehicle_gone' end
    if GetPlayerRoutingBucket(source) ~= GetEntityRoutingBucket(vehicle) then return false, 'too_far_vehicle' end

    local profile = Fuel.getProfile(vehicle)
    local coords = GetEntityCoords(vehicle)
    local reach = profile.reach + tolerance

    if request.mode ~= 'pump' then
        if #(GetEntityCoords(ped) - coords) > Config.Distances.jerryCan + reach then return false, 'too_far_vehicle' end
        if not JerryCan.isHolding(source) then return false, 'can_not_held' end
        if request.mode == 'siphon' and isOccupied(vehicle) then return false, 'vehicle_occupied' end
    else
        local station, stationReason = Sessions.checkDispenser(source, request.station, request.dispenser)
        if not station then return false, stationReason end

        local hose = station.hose
        if #(coords - station.dispensers[request.dispenser]) > hose + reach then return false, 'too_far_hose' end
        if #(GetEntityCoords(ped) - coords) > hose + reach then return false, 'too_far_vehicle' end
    end

    if #GetEntityVelocity(vehicle) > (profile.maxSpeed or Config.Refuel.maxVehicleSpeed) then
        return false, 'vehicle_moving'
    end
    if GetIsVehicleEngineRunning(vehicle) and not allowsEngine(profile, request.mode) then return false, 'engine_on' end

    return true
end

local function quoteSiphon(source, record)
    local profile = record.profile
    local can = JerryCan.get(source)
    local inCan = can and can.units or 0.0

    if not profile.fuel.liquid then return nil, 'siphon_electric' end
    if not JerryCan.allows(profile.fuelType) then return nil, 'siphon_type' end
    if inCan > 0 and can.fuelType ~= profile.fuelType then return nil, 'can_other_fuel' end

    local room = Config.JerryCan.capacity - inCan
    if room < 0.1 then return nil, 'can_full' end

    local inTank = record.fuel / 100 * profile.tank
    if inTank < 0.5 then return nil, 'siphon_empty' end

    return { fuel = record.fuel, profile = profile, units = math.min(room, inTank) }
end

-- Returns { fuel, profile, units } for filling to a target percent, or nil and a reason
function Sessions.quote(source, request, target)
    local ok, reason = Sessions.check(source, request)
    if not ok then return nil, reason end

    local record = Ledger.track(request.vehicle)
    if not record then return nil, 'vehicle_excluded' end

    if request.mode == 'siphon' then return quoteSiphon(source, record) end

    local profile = record.profile
    local available

    if request.mode == 'can' then
        local can = JerryCan.get(source)

        if not profile.fuel.liquid then return nil, 'can_on_electric' end
        if not can or can.units <= 0.05 then return nil, 'can_empty' end
        if can.fuelType ~= profile.fuelType then return nil, 'can_wrong_fuel' end

        available = can.units
    else
        local station = Fuel.stations[request.station]

        if not Fuel.sells(station, profile.fuelType) then
            if station.electric then return nil, 'charger_on_fuel' end
            if not profile.fuel.liquid then return nil, 'pump_on_electric' end
            return nil, 'fuel_not_sold'
        end
    end

    if record.fuel > 99.5 then return nil, profile.fuel.liquid and 'tank_full' or 'battery_full' end

    target = target or 100
    if target <= record.fuel then return nil, 'invalid_amount' end

    local units = (target - record.fuel) / 100 * profile.tank
    if available then units = math.min(units, available) end

    return { fuel = record.fuel, profile = profile, units = units }
end

local function release(session)
    session.ended = true

    if byPlayer[session.source] == session then byPlayer[session.source] = nil end
    if byVehicle[session.vehicle] == session then byVehicle[session.vehicle] = nil end
end

local function finish(session, reason)
    if session.ended then return end
    release(session)

    Ledger.flush(session.vehicle)

    if DoesPlayerExist(session.source) then
        TriggerClientEvent('shepherd-fuel:client:finished', session.source, session.id, {
            reason = reason,
            units = session.delivered,
            unit = session.profile.fuel.unit,
            electric = not session.profile.fuel.liquid,
            mode = session.request.mode,
        })
    end

    StaffLogSession(session, reason)
end

local function deliver(session, now)
    local progress = math.min((now - session.started) / session.duration, 1.0)
    local amount = progress * session.units - session.delivered

    local mode = session.request.mode
    local tank = session.profile.tank
    local record = Ledger.track(session.vehicle)
    if not record then return finish(session, 'vehicle_gone') end

    if mode == 'siphon' then
        amount = math.min(amount, record.fuel / 100 * tank)
        JerryCan.add(session.source, session.profile.fuelType, amount)
        Ledger.add(session.vehicle, -amount / tank * 100)
    else
        if mode == 'can' then
            local can = JerryCan.get(session.source)
            if not can then return finish(session, 'can_empty') end

            amount = math.min(amount, can.units)
            can.units = can.units - amount
        end

        Ledger.add(session.vehicle, amount / tank * 100)
    end

    if mode ~= 'pump' then JerryCan.sync(session.source) end

    session.delivered = session.delivered + amount

    if progress >= 1.0 then finish(session, 'complete') end
end

local function catchesFire(session, now)
    local seconds = (now - session.lastRoll) / 1000
    session.lastRoll = now

    return Config.EngineFire.enabled
        and session.request.mode ~= 'siphon'
        and session.profile.fuel.liquid
        and GetIsVehicleEngineRunning(session.vehicle)
        and math.random() < Config.EngineFire.chance / 100 * seconds
end

-- Runs only while someone is refuelling
local function startLoop()
    if running then return end
    running = true

    CreateThread(function()
        while next(byPlayer) do
            local active = {}
            for _, session in pairs(byPlayer) do
                active[#active + 1] = session
            end

            for i = 1, #active do
                local session = active[i]

                if not session.ended then
                    local ok, reason = Sessions.check(session.source, session.request)

                    if not ok then
                        finish(session, reason)
                    elseif catchesFire(session, GetGameTimer()) then
                        finish(session, 'fire')
                    else
                        deliver(session, GetGameTimer())
                    end
                end
            end

            Wait(500)
        end

        running = false
    end)
end

function Sessions.start(source, request, target)
    if byPlayer[source] then return nil, 'busy' end
    if byVehicle[request.vehicle] then return nil, 'vehicle_busy' end

    local quote, reason = Sessions.quote(source, request, target)
    if not quote then return nil, reason end

    nextId = nextId + 1

    local flow = quote.profile.fuel.flow
    if request.mode == 'can' then flow = Config.JerryCan.flow end
    if request.mode == 'siphon' then flow = Config.JerryCan.siphon.flow end

    local seconds = math.min(quote.units / flow, Config.Refuel.maxDuration)

    local session = {
        id = nextId,
        source = source,
        vehicle = request.vehicle,
        request = request,
        profile = quote.profile,
        units = quote.units,
        delivered = 0.0,
        started = GetGameTimer(),
        lastRoll = GetGameTimer(),
        duration = math.max(1500, math.ceil(seconds * 1000)),
    }

    byPlayer[source] = session
    byVehicle[request.vehicle] = session

    startLoop()

    return { id = session.id, duration = session.duration }
end

function Sessions.stop(source, id)
    local session = byPlayer[source]

    if session and session.id == id then
        -- Settle up to this moment first, so stopping between ticks doesn't lose any fuel
        if Sessions.check(source, session.request) then deliver(session, GetGameTimer()) end
        finish(session, 'cancelled')
    end
end

function Sessions.isBusy(source)
    return byPlayer[source] ~= nil
end

function Sessions.drop(source)
    local session = byPlayer[source]
    if session then finish(session, 'cancelled') end
end

function Sessions.stopAll()
    for source in pairs(lib.table.clone(byPlayer)) do
        Sessions.drop(source)
    end
end

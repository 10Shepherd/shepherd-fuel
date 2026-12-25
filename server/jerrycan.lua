-- What's in each player's jerry can. The client shows it as the weapon's ammo, see client/jerrycan.lua.
-- Lost when the player leaves.

JerryCan = {}

local weapon = Fuel.hash(Config.JerryCan.weapon)
local cans = {} -- [source] = { fuelType, units }

function JerryCan.get(source)
    return cans[source]
end

function JerryCan.sync(source)
    if cans[source] and DoesPlayerExist(source) then
        TriggerClientEvent('shepherd-fuel:client:can', source, cans[source].units)
    end
end

-- A can we haven't seen before, from a weapon menu or a pickup
function JerryCan.hold(source)
    if not cans[source] then
        local fuelType = Config.JerryCan.startingFuel
        cans[source] = { fuelType = fuelType, units = fuelType and Config.JerryCan.capacity or 0.0 }
    end

    JerryCan.sync(source)
end

-- Fuel poured on the ground. Lowering is all a client can do.
function JerryCan.spill(source, units)
    local can = cans[source]

    if can and units >= 0 and units < can.units then
        can.units = units
    end
end

function JerryCan.lose(source)
    cans[source] = nil
end

function JerryCan.isHolding(source)
    return Fuel.hash(GetSelectedPedWeapon(GetPlayerPed(source))) == weapon
end

local function giveCan(source)
    GiveWeaponToPed(GetPlayerPed(source), weapon, 100, false, true)
end

function JerryCan.allows(fuelType)
    for i = 1, #Config.JerryCan.fuelTypes do
        if Config.JerryCan.fuelTypes[i] == fuelType then return true end
    end

    return false
end

-- Fills the can in the player's hand, or gives them a full one. Returns nil and a reason if it can't.
function JerryCan.fill(source, fuelType)
    local holding = JerryCan.isHolding(source)
    local can = holding and cans[source]

    if can and can.units > 0 and can.fuelType ~= fuelType then return nil, 'can_other_fuel' end
    if can and Config.JerryCan.capacity - can.units < 0.1 then return nil, 'can_full' end

    if not holding then giveCan(source) end
    cans[source] = { fuelType = fuelType, units = Config.JerryCan.capacity }
    JerryCan.sync(source)

    return { refilled = holding }
end

function JerryCan.add(source, fuelType, units)
    local can = cans[source]

    if not can or can.units <= 0 then
        can = { units = 0.0 }
        cans[source] = can
    end

    can.fuelType = fuelType
    can.units = math.min(can.units + units, Config.JerryCan.capacity)
end

function JerryCan.export()
    local list = {}

    for source, can in pairs(cans) do
        list[#list + 1] = { source = source, fuelType = can.fuelType, units = can.units }
    end

    return list
end

-- Server ids aren't reused while the server is up, so these are still the same players
for _, saved in ipairs(Snapshot.cans) do
    if DoesPlayerExist(saved.source) and (saved.units <= 0 or JerryCan.allows(saved.fuelType)) then
        cans[saved.source] = { fuelType = saved.fuelType, units = saved.units }
    end
end

AddEventHandler('playerDropped', function()
    cans[source] = nil
end)

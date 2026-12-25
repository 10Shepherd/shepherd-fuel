-- What's in each player's jerry can. The weapon itself is worthless without an entry here,
-- so spawning one with a menu gets you nothing. Lost when the player leaves.

JerryCan = {}

local weapon = Fuel.hash(Config.JerryCan.weapon)
local cans = {} -- [source] = { fuelType, units }

function JerryCan.get(source)
    return cans[source]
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
    if DoesPlayerExist(saved.source) and JerryCan.allows(saved.fuelType) then
        cans[saved.source] = { fuelType = saved.fuelType, units = saved.units }
    end
end

AddEventHandler('playerDropped', function()
    cans[source] = nil
end)

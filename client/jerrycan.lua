-- The can's ammo mirrors the fuel in it. The server has the real number.

if not Config.JerryCan.enabled then return end

local weapon = Fuel.hash(Config.JerryCan.weapon)
local lastAmmo
local isKnown = false
local watching = false

local function isHolding()
    return cache.weapon and Fuel.hash(cache.weapon) == weapon
end

local function getMaxAmmo()
    local _, max = GetMaxAmmo(cache.ped, weapon)
    return max and max > 1 and max or 4500
end

local function setAmmo(ammo)
    SetPedAmmo(cache.ped, weapon, ammo)
    SetAmmoInClip(cache.ped, weapon, ammo)
end

-- The game puts the can away at 0 ammo
local function applyUnits(units)
    lastAmmo = math.max(1, math.floor(units / Config.JerryCan.capacity * getMaxAmmo() + 0.5))
    setAmmo(lastAmmo)
end

local function checkAmmo()
    local ammo = GetAmmoInPedWeapon(cache.ped, weapon)

    if ammo > lastAmmo then
        setAmmo(lastAmmo)
    elseif ammo < lastAmmo then
        lastAmmo = ammo
        if ammo < 1 then applyUnits(0) end

        TriggerServerEvent(
            'shepherd-fuel:server:spill',
            ammo <= 1 and 0.0 or ammo / getMaxAmmo() * Config.JerryCan.capacity
        )
    end
end

local function watchCan()
    if watching then return end
    watching = true
    lastAmmo = nil

    CreateThread(function()
        Wait(0) -- ox_lib updates cache.weapon after the callback

        while isHolding() do
            if lastAmmo then
                checkAmmo()
            else
                TriggerServerEvent('shepherd-fuel:server:holdCan')
            end

            Wait(1000)
        end

        watching = false
    end)
end

local function checkLost()
    if isKnown and not HasPedGotWeapon(cache.ped, weapon, false) then
        isKnown = false
        TriggerServerEvent('shepherd-fuel:server:lostCan')
    end
end

RegisterNetEvent('shepherd-fuel:client:can', function(units)
    if source == '' then return end -- only the server can send this

    isKnown = true
    if isHolding() then applyUnits(units) end
end)

lib.onCache('weapon', function(value)
    checkLost()
    if value and Fuel.hash(value) == weapon then watchCan() end
end)

AddEventHandler('playerSpawned', checkLost)

if isHolding() then watchCan() end

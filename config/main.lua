Config = {}

-- flow    units per second at the pump
-- liquid  false means it's a charger: different animation, and no jerry can
Config.FuelTypes = {
    gasoline = { label = 'Gasoline', unit = 'L', flow = 4.0, liquid = true },
    diesel = { label = 'Diesel', unit = 'L', flow = 6.0, liquid = true },
    aviation = { label = 'Aviation fuel', unit = 'L', flow = 40.0, liquid = true },
    electric = { label = 'Electricity', unit = 'kWh', flow = 2.5, liquid = false },
}

Config.Consumption = {
    enabled = true,
    interval = 1000, -- ms between server ticks
    multiplier = 1.0, -- scales everything below and in config/vehicles.lua

    -- Above this speed, fuel use per km climbs. At twice the speed it's (1 + highSpeedPenalty) times as much
    highSpeed = 120.0, -- km/h
    highSpeedPenalty = 1.0,

    -- Damaged tanks leak. GTA tank health runs from 1000 down
    leakBelowHealth = 650.0, -- 0 to turn off
    leakPerMinute = 6.0, -- percent
}

Config.State = {
    key = 'fuel', -- state bag key, Entity(vehicle).state.fuel
    publishStep = 0.25, -- percent of change before clients are updated

    -- Random starting level for vehicles nobody has used yet
    initialMin = 35.0,
    initialMax = 85.0,
}

Config.Refuel = {
    requireEngineOff = true,
    maxDuration = 90, -- seconds. Bigger fills flow faster to stay under this
    maxVehicleSpeed = 1.0, -- m/s, faster than this ends the refuel
    walkToVehicle = true, -- walk to the fuel cap first (cars and bikes)
}

-- Lets people refuel with the engine on, at the risk of a fire. Liquid fuel only, chargers still need it off.
-- The fire is a real one: it spreads, hurts people and can blow up vehicles and pumps, so expect some abuse.
Config.EngineFire = {
    enabled = false,
    chance = 1.0, -- percent per second, so about 14% over a 15 second fill
}

-- Metres
Config.Distances = {
    target = 2.0, -- how close to stand to use a pump, charger or vehicle
    hose = 7.0, -- how far the vehicle and player can be from the pump
    jerryCan = 2.0, -- player to vehicle body when pouring
    tolerance = 2.5, -- extra slack in the server checks, for lag
}

Config.JerryCan = {
    enabled = true,
    weapon = 'WEAPON_PETROLCAN',
    capacity = 20.0, -- units
    flow = 2.0, -- units per second when pouring
    fuelTypes = { 'gasoline', 'diesel' },
    startingFuel = false, -- cans from a weapon menu or pickup start empty. Set a fuel type to start them full of it

    -- Taking fuel out of a parked vehicle, into the can
    siphon = {
        enabled = true,
        flow = 1.0, -- units per second
    },
}

-- Minimum ms between requests from the same player
Config.RateLimits = {
    quote = 500,
    start = 1500,
    fillCan = 2000,
    holdCan = 500,
    spill = 500,
}

-- Percent. The driver gets one warning at each
Config.LowFuelWarnings = { 15, 5 }

Config.PumpModels = {
    'prop_gas_pump_1a',
    'prop_gas_pump_1b',
    'prop_gas_pump_1c',
    'prop_gas_pump_1d',
    'prop_gas_pump_old2',
    'prop_gas_pump_old3',
    'prop_vintage_pump',
}

-- If one won't load, it's skipped and refuelling still works
Config.Animations = {
    pump = {
        anim = { dict = 'timetable@gardener@filling_can', clip = 'gar_ig_5_filling_can', flag = 49 },
    },
    charger = {
        anim = { dict = 'timetable@gardener@filling_can', clip = 'gar_ig_5_filling_can', flag = 49 },
    },
    jerryCan = { -- the can is already in the player's hand
        anim = { dict = 'weapon@w_sp_jerrycan', clip = 'fire', flag = 49 },
    },
    siphon = {
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped', flag = 1 },
    },
}

-- https://docs.fivem.net/docs/game-references/blips/
Config.Blips = {
    fuel = { enabled = true, sprite = 361, color = 1, scale = 0.7 },
    electric = { enabled = false, sprite = 354, color = 5, scale = 0.7 },
    aviation = { enabled = false, sprite = 361, color = 3, scale = 0.7 },
}

Config.AdminCommand = {
    enabled = true,
    name = 'setfuel', -- /setfuel 50, while in a vehicle
    group = 'group.admin',
}

-- Posts to a staff-only Discord channel. The webhook goes in server.cfg, above the ensure lines:
--   set shepherd_fuel_log_webhook "https://discord.com/api/webhooks/..."
Config.StaffLog = {
    username = 'Fuel log',
    events = {
        refuelled = true, -- at a pump or charger. The busiest one, turn it off if it's too much
        jerryCanFilled = true,
        jerryCanPoured = true,
        siphoned = true,
        engineFire = true,
        setFuel = true, -- the admin command
    },
}

-- Prints to the server console when there's a new release on GitHub
Config.VersionCheck = true

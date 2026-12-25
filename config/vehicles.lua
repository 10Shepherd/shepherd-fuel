-- Every vehicle gets its settings from these tables, later ones win:
--   Default -> Types -> Classes -> ElectricModels -> Models
--
-- fuelType  key from Config.FuelTypes, or 'none' to leave the vehicle alone
-- tank      size in litres or kWh, sets how long a fill takes
-- perKm     percent of the tank used per km
-- idle      percent of the tank used per minute with the engine on
-- reach     metres from the centre of the vehicle to its furthest edge, roughly. Used by the server's distance checks
-- maxSpeed  optional, overrides Config.Refuel.maxVehicleSpeed. Boats need it because waves move them

Config.DefaultVehicle = { fuelType = 'gasoline', tank = 60.0, perKm = 2.0, idle = 0.25, reach = 5.0 }

-- What GetVehicleType returns. This is all the server knows about an addon vehicle that isn't in Config.Models
Config.Types = {
    bike = { tank = 18.0, perKm = 1.8, reach = 3.0 },
    boat = { tank = 150.0, perKm = 2.5, reach = 10.0, maxSpeed = 3.0 },
    heli = { fuelType = 'aviation', tank = 500.0, perKm = 1.5, idle = 0.8, reach = 14.0 },
    plane = { fuelType = 'aviation', tank = 1000.0, perKm = 1.0, idle = 0.6, reach = 35.0 },
    submarine = { fuelType = 'diesel', tank = 150.0, perKm = 3.0, reach = 12.0, maxSpeed = 3.0 },
    trailer = { fuelType = 'none' },
    train = { fuelType = 'none' },
}

-- https://docs.fivem.net/natives/?_0x29439776AAA00A62
-- Vanilla models only, from data/vehicle_classes.lua
--
-- Exclude a whole class:       [19] = { fuelType = 'none' }
-- Make a whole class electric: [0] = { fuelType = 'electric', tank = 60.0 }
Config.Classes = {
    [2] = { tank = 80.0, perKm = 2.3 }, -- SUVs
    [4] = { tank = 70.0, perKm = 2.6 }, -- Muscle
    [7] = { tank = 80.0, perKm = 2.8 }, -- Super
    [9] = { tank = 80.0, perKm = 2.4, reach = 6.0 }, -- Off-road
    [10] = { fuelType = 'diesel', tank = 250.0, perKm = 1.6, reach = 9.0 }, -- Industrial
    [11] = { fuelType = 'diesel', tank = 90.0, reach = 7.0 }, -- Utility
    [12] = { tank = 80.0, reach = 7.0 }, -- Vans
    [13] = { fuelType = 'none' }, -- Cycles
    [17] = { tank = 90.0, reach = 9.0 }, -- Service
    [18] = { tank = 80.0, reach = 7.0 }, -- Emergency
    [19] = { fuelType = 'diesel', tank = 250.0, reach = 9.0 }, -- Military
    [20] = { fuelType = 'diesel', tank = 300.0, perKm = 1.4, reach = 10.0 }, -- Commercial
    [21] = { fuelType = 'none' }, -- Trains
}

-- Applied to everything in Config.ElectricModels
Config.ElectricVehicle = { fuelType = 'electric', tank = 75.0, perKm = 1.8, idle = 0.05 }

-- The models GTA itself flags as electric
-- stylua: ignore
Config.ElectricModels = {
    'airtug', 'buffalo5', 'caddy', 'caddy2', 'caddy3', 'coureur', 'cyclone', 'cyclone2', 'imorgon', 'iwagen',
    'khamelion', 'minitank', 'neon', 'omnisegt', 'powersurge', 'raiden', 'rcbandito', 'surge', 'tezeract',
    'virtue', 'vivanite', 'vivanite2', 'voltic', 'voltic2'
}

-- Per-model overrides. Add a class to an addon vehicle to give it that class's settings too
--
-- mytruck = { class = 20 },
-- myevcar = { fuelType = 'electric', tank = 100.0 },
-- adminbuggy = { fuelType = 'none' },
Config.Models = {
    ambulance = { fuelType = 'diesel' },
    firetruk = { fuelType = 'diesel', tank = 200.0, reach = 9.0 },
    riot = { fuelType = 'diesel', tank = 150.0 },
    bus = { fuelType = 'diesel', tank = 250.0, reach = 10.0 },
    coach = { fuelType = 'diesel', tank = 300.0, reach = 10.0 },
    airbus = { fuelType = 'diesel', tank = 250.0, reach = 10.0 },
    trash = { fuelType = 'diesel', tank = 200.0 },
    trash2 = { fuelType = 'diesel', tank = 200.0 },
    cargoplane = { tank = 4000.0, reach = 60.0 },
    jet = { tank = 4000.0, reach = 60.0 },
    kosatka = { fuelType = 'none' },
}

-- label       shown in menus
-- fuels       what it sells, keys from Config.FuelTypes
-- dispensers  one vec3 per pump. The server checks distance against these, so an unlisted pump won't work.
--             Use vec4 (w = heading) when prop is set.
-- prop        optional, spawns this model at each dispenser. Leave it out where the map already has pumps.
-- hose        optional, overrides Config.Distances.hose
-- blip        optional, false hides it

local road = { 'gasoline', 'diesel' }
local electric = { 'electric' }
local aviation = { 'aviation' }

-- GTA has no charger model, so this is a parking pay machine. Swap in a streamed one if you have it.
local charger = 'prop_parkingpay'
local pump = 'prop_gas_pump_1d'

Config.Stations = {
    -- Fuel stations
    {
        label = 'Grove Street LTD',
        fuels = road,
        dispensers = {
            vec3(-63.61, -1767.94, 28.26),
            vec3(-61.03, -1760.85, 28.30),
            vec3(-69.45, -1758.02, 28.54),
            vec3(-72.03, -1765.11, 28.53),
            vec3(-80.17, -1762.14, 28.80),
            vec3(-77.59, -1755.06, 28.81),
        },
    },
    {
        label = 'Strawberry Ave Xero',
        fuels = road,
        dispensers = {
            vec3(256.43, -1253.46, 28.29),
            vec3(256.43, -1261.30, 28.29),
            vec3(256.43, -1268.64, 28.29),
            vec3(265.06, -1268.64, 28.29),
            vec3(265.06, -1261.30, 28.29),
            vec3(265.06, -1253.46, 28.29),
            vec3(273.84, -1253.46, 28.29),
            vec3(273.84, -1261.30, 28.29),
            vec3(273.84, -1268.64, 28.29),
        },
    },
    {
        label = 'Capital Blvd Ron',
        fuels = road,
        dispensers = {
            vec3(1212.94, -1404.03, 34.38),
            vec3(1210.06, -1406.90, 34.38),
            vec3(1204.20, -1401.03, 34.38),
            vec3(1207.07, -1398.16, 34.38),
        },
    },
    {
        label = 'Popular Street Ron',
        fuels = road,
        dispensers = {
            vec3(810.70, -1026.25, 25.44),
            vec3(810.70, -1030.94, 25.44),
            vec3(818.99, -1030.94, 25.44),
            vec3(818.99, -1026.25, 25.44),
            vec3(827.29, -1026.25, 25.64),
            vec3(827.29, -1030.94, 25.64),
        },
    },
    {
        label = 'Mirror Park LTD',
        fuels = road,
        dispensers = {
            vec3(1186.39, -338.23, 68.36),
            vec3(1178.96, -339.54, 68.37),
            vec3(1177.46, -331.01, 68.32),
            vec3(1184.89, -329.70, 68.31),
            vec3(1183.13, -321.00, 68.35),
            vec3(1175.70, -322.31, 68.36),
        },
    },
    {
        label = 'Clinton Ave Globe Oil',
        fuels = road,
        dispensers = {
            vec3(612.42, 273.96, 102.27),
            vec3(612.43, 263.84, 102.27),
            vec3(620.99, 263.84, 102.27),
            vec3(620.99, 273.97, 102.27),
            vec3(629.63, 273.97, 102.27),
            vec3(629.63, 263.84, 102.27),
        },
    },
    {
        label = 'North Rockford Ron',
        fuels = road,
        dispensers = {
            vec3(-1429.08, -279.15, 45.40),
            vec3(-1438.07, -268.70, 45.40),
            vec3(-1444.50, -274.23, 45.40),
            vec3(-1435.51, -284.69, 45.40),
        },
    },
    {
        label = 'Great Ocean Xero',
        fuels = road,
        dispensers = {
            vec3(-2088.76, -327.40, 12.16),
            vec3(-2088.09, -321.04, 12.16),
            vec3(-2087.22, -312.82, 12.16),
            vec3(-2096.10, -311.91, 12.16),
            vec3(-2096.81, -320.12, 12.16),
            vec3(-2097.48, -326.48, 12.16),
            vec3(-2106.07, -325.58, 12.16),
            vec3(-2105.40, -319.22, 12.16),
            vec3(-2104.54, -311.02, 12.16),
        },
    },
    {
        label = 'North Rockford LTD',
        fuels = road,
        dispensers = {
            vec3(-1795.93, 811.96, 137.69),
            vec3(-1790.84, 806.40, 137.70),
            vec3(-1797.22, 800.55, 137.65),
            vec3(-1802.32, 806.11, 137.65),
            vec3(-1808.72, 799.95, 137.69),
            vec3(-1803.62, 794.39, 137.69),
        },
    },
    {
        label = 'Dutch London Xero',
        fuels = road,
        dispensers = {
            vec3(-522.23, -1217.42, 17.33),
            vec3(-524.93, -1216.15, 17.33),
            vec3(-529.52, -1213.96, 17.33),
            vec3(-532.29, -1212.72, 17.33),
            vec3(-528.58, -1204.80, 17.33),
            vec3(-525.81, -1206.04, 17.33),
            vec3(-521.22, -1208.23, 17.33),
            vec3(-518.53, -1209.50, 17.33),
        },
    },
    {
        label = 'Palmino Freeway Ron',
        fuels = road,
        dispensers = {
            vec3(2588.41, 358.56, 107.65),
            vec3(2588.65, 364.06, 107.65),
            vec3(2581.17, 364.38, 107.65),
            vec3(2580.93, 358.89, 107.65),
            vec3(2573.54, 359.21, 107.65),
            vec3(2573.78, 364.71, 107.65),
        },
    },
    {
        label = 'Alta Street Globe Oil',
        fuels = road,
        dispensers = {
            vec3(-329.82, -1471.64, 29.73),
            vec3(-324.75, -1480.41, 29.73),
            vec3(-317.26, -1476.09, 29.73),
            vec3(-322.33, -1467.32, 29.72),
            vec3(-314.92, -1463.04, 29.73),
            vec3(-309.85, -1471.80, 29.72),
        },
    },
    {
        label = 'Davis Avenue Ron',
        fuels = road,
        dispensers = {
            vec3(181.81, -1561.97, 28.33),
            vec3(174.98, -1568.44, 28.33),
            vec3(169.30, -1562.27, 28.33),
            vec3(176.02, -1555.91, 28.33),
        },
    },
    {
        label = 'Little Seoul LTD',
        fuels = road,
        dispensers = {
            vec3(-732.65, -932.52, 18.21),
            vec3(-732.65, -939.32, 18.21),
            vec3(-724.01, -939.32, 18.21),
            vec3(-724.01, -932.52, 18.21),
            vec3(-715.44, -932.52, 18.21),
            vec3(-715.44, -939.32, 18.21),
        },
    },
    {
        label = 'Route 68 Ron',
        fuels = road,
        dispensers = {
            vec3(-2551.40, 2327.12, 32.25),
            vec3(-2558.02, 2326.70, 32.26),
            vec3(-2558.48, 2334.13, 32.26),
            vec3(-2552.61, 2334.47, 32.25),
            vec3(-2552.40, 2341.89, 32.22),
            vec3(-2558.77, 2341.49, 32.23),
        },
    },
    {
        label = 'Route 68 Xero',
        fuels = road,
        dispensers = {
            vec3(50.31, 2778.53, 57.04),
            vec3(48.91, 2779.59, 57.04),
        },
    },
    {
        label = 'Route 68 Workshop Globe Oil',
        fuels = road,
        dispensers = {
            vec3(264.98, 2607.18, 43.98),
            vec3(263.08, 2606.79, 43.98),
        },
    },
    {
        label = 'Harmony Globe Oil',
        fuels = road,
        dispensers = {
            vec3(1208.51, 2659.43, 36.90),
            vec3(1209.58, 2658.35, 36.90),
            vec3(1205.90, 2662.05, 36.90),
        },
    },
    {
        label = "Rex's Diner Globe Oil",
        fuels = road,
        dispensers = {
            vec3(2539.79, 2594.81, 36.96),
        },
    },
    {
        label = 'Senora Freeway Xero',
        fuels = road,
        dispensers = {
            vec3(2680.90, 3266.41, 54.39),
            vec3(2678.51, 3262.34, 54.39),
        },
    },
    {
        label = 'Sandy Shores Xero',
        fuels = road,
        dispensers = {
            vec3(2009.25, 3776.77, 31.40),
            vec3(2006.21, 3774.96, 31.40),
            vec3(2003.91, 3773.48, 31.40),
            vec3(2001.55, 3772.20, 31.40),
        },
    },
    {
        label = 'Grapeseed LTD',
        fuels = road,
        dispensers = {
            vec3(1684.59, 4931.66, 41.23),
            vec3(1690.09, 4927.80, 41.23),
        },
    },
    {
        label = 'Route 68 Globe Oil',
        fuels = road,
        dispensers = {
            vec3(1043.22, 2674.45, 38.70),
            vec3(1035.44, 2674.44, 38.70),
            vec3(1035.44, 2667.90, 38.70),
            vec3(1043.22, 2667.91, 38.70),
        },
    },
    {
        label = 'Sandy Shores Globe Oil',
        fuels = road,
        dispensers = {
            vec3(1785.03, 3331.48, 40.34),
            vec3(1786.08, 3329.85, 40.41),
        },
    },
    {
        label = 'Paleto Globe Oil',
        fuels = road,
        dispensers = {
            vec3(1697.76, 6418.34, 31.76),
            vec3(1701.72, 6416.48, 31.76),
            vec3(1705.74, 6414.60, 31.76),
        },
    },
    {
        label = 'Paleto Ron',
        fuels = road,
        dispensers = {
            vec3(186.97, 6606.22, 31.06),
            vec3(179.67, 6604.93, 31.06),
            vec3(172.33, 6603.64, 31.06),
        },
    },
    {
        label = 'Paleto Blvd Xero',
        fuels = road,
        dispensers = {
            vec3(-97.06, 6416.77, 30.64),
            vec3(-91.29, 6422.54, 30.64),
        },
    },

    -- EV chargers
    {
        label = 'Davis Avenue Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(175.90, -1546.65, 28.26, 224.29) },
    },
    {
        label = 'Grove Street LTD',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-51.09, -1767.02, 28.26, 47.16) },
    },
    {
        label = 'Dutch London Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-514.06, -1216.25, 17.46, 66.29) },
    },
    {
        label = 'Little Seoul LTD',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-704.64, -935.71, 18.21, 90.02) },
    },
    {
        label = 'Strawberry Ave Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(279.79, -1237.35, 28.35, 181.07) },
    },
    {
        label = 'Popular Street Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(834.27, -1028.70, 26.16, 88.39) },
    },
    {
        label = 'Capital Blvd Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1194.41, -1394.44, 34.37, 270.30) },
    },
    {
        label = 'Mirror Park LTD',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1168.38, -323.56, 68.30, 280.22) },
    },
    {
        label = 'Clinton Ave Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(633.64, 247.22, 102.30, 60.29) },
    },
    {
        label = 'North Rockford Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-1420.51, -278.76, 45.26, 137.35) },
    },
    {
        label = 'Great Ocean Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-2080.61, -338.52, 12.26, 352.21) },
    },
    {
        label = 'Paleto Blvd Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-98.12, 6403.39, 30.64, 141.49) },
    },
    { label = 'Paleto Ron', fuels = electric, prop = charger, dispensers = { vec4(181.14, 6636.17, 30.61, 179.96) } },
    {
        label = 'Paleto Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1714.14, 6425.44, 31.79, 155.94) },
    },
    {
        label = 'Grapeseed LTD',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1703.57, 4937.23, 41.08, 55.74) },
    },
    {
        label = 'Sandy Shores Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1994.54, 3778.44, 31.18, 215.25) },
    },
    {
        label = 'Sandy Shores Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1770.86, 3337.97, 40.43, 301.10) },
    },
    {
        label = 'Senora Freeway Xero',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(2690.25, 3265.62, 54.24, 58.98) },
    },
    {
        label = 'Harmony Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1208.26, 2649.46, 36.85, 222.32) },
    },
    {
        label = 'Route 68 Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(1033.32, 2662.91, 38.55, 95.38) },
    },
    {
        label = 'Route 68 Workshop Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(267.96, 2599.47, 43.69, 5.80) },
    },
    { label = 'Route 68 Xero', fuels = electric, prop = charger, dispensers = { vec4(50.21, 2787.38, 56.88, 147.20) } },
    {
        label = 'Route 68 Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-2570.04, 2317.10, 32.22, 21.29) },
    },
    {
        label = "Rex's Diner Globe Oil",
        fuels = electric,
        prop = charger,
        dispensers = { vec4(2545.81, 2586.18, 36.94, 83.74) },
    },
    {
        label = 'Palmino Freeway Ron',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(2561.24, 357.30, 107.62, 266.65) },
    },
    {
        label = 'North Rockford LTD',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-1819.22, 798.51, 137.16, 315.13) },
    },
    {
        label = 'Alta Street Globe Oil',
        fuels = electric,
        prop = charger,
        dispensers = { vec4(-341.63, -1459.39, 29.76, 271.73) },
    },

    -- Airfields, helipads and docks
    {
        label = 'Mission Row Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(442.08, -977.15, 42.69, 269.52) },
    },
    {
        label = 'Pillbox Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(362.65, -592.64, 73.16, 71.26) },
    },
    {
        label = 'Central LS Medical Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(301.12, -1465.61, 45.51, 321.30) },
    },
    {
        label = 'Devin Weston Terminal',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-923.12, -2976.81, 12.95, 149.55) },
    },
    {
        label = 'LSIA Hangars',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-1665.44, -3104.53, 12.94, 329.89) },
    },
    {
        label = 'LSIA Helipads',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-1158.29, -2848.67, 12.95, 240.00) },
    },
    {
        label = 'LSIA Helipad 3',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-1125.15, -2866.97, 12.95, 240.00) },
    },
    {
        label = 'La Puerta Helipad 1',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-706.13, -1464.14, 4.04, 320.00) },
    },
    {
        label = 'La Puerta Helipad 2',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-764.81, -1434.32, 4.06, 320.00) },
    },
    {
        label = 'Fort Zancudo Hangar',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-2148.80, 3283.99, 31.81, 240.00) },
    },
    {
        label = 'Paleto Bay Police Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-486.22, 5977.65, 30.30, 315.40) },
    },
    {
        label = 'Grapeseed Airfield',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(2101.82, 4776.80, 40.02, 21.41) },
    },
    {
        label = 'Vespucci Police Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(-1089.72, -830.60, 36.68, 129.00) },
    },
    {
        label = 'Merryweather Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(483.28, -3382.83, 5.07, 0.00) },
    },
    {
        label = 'Sandy Shores Helipad',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(1771.81, 3229.24, 41.51, 15.00) },
    },
    {
        label = 'Sandy Shores Hangar',
        fuels = aviation,
        prop = pump,
        hose = 20.0,
        dispensers = { vec4(1748.31, 3297.08, 40.16, 15.00) },
    },
    {
        label = 'La Puerta Dock',
        fuels = road,
        prop = pump,
        hose = 15.0,
        dispensers = { vec4(-805.90, -1496.68, 0.60, 200.00) },
    },
    {
        label = 'Alamo Sea Dock',
        fuels = road,
        prop = pump,
        hose = 15.0,
        dispensers = { vec4(1338.13, 4269.62, 30.50, 85.00) },
    },
}

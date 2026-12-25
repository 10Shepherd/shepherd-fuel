lib.locale()

Fuel = {}

-- joaat, GetEntityModel and GetSelectedPedWeapon don't agree on signedness
function Fuel.hash(value)
    return (type(value) == 'number' and value or joaat(value)) & 0xFFFFFFFF
end

function Fuel.clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

function Fuel.isNumber(value)
    return type(value) == 'number' and value == value and value ~= math.huge and value ~= -math.huge
end

local modelClass = {}
for class, models in pairs(VehicleClasses) do
    for i = 1, #models do
        modelClass[Fuel.hash(models[i])] = class
    end
end

local electric = {}
for i = 1, #Config.ElectricModels do
    electric[Fuel.hash(Config.ElectricModels[i])] = true
end

local overrides = {}
for model, override in pairs(Config.Models) do
    overrides[Fuel.hash(model)] = override
end

local function merge(profile, source)
    for key, value in pairs(source or {}) do
        profile[key] = value
    end
end

local profiles = {}

local function buildProfile(model, vehicleType)
    local override = overrides[model] or {}
    local profile = {}

    merge(profile, Config.DefaultVehicle)
    merge(profile, Config.Types[vehicleType])
    merge(profile, Config.Classes[override.class or modelClass[model]])

    if electric[model] and (not override.fuelType or override.fuelType == 'electric') then
        merge(profile, Config.ElectricVehicle)
    end

    merge(profile, override)

    profile.vehicleType = vehicleType
    profile.fuel = Config.FuelTypes[profile.fuelType] -- nil when the vehicle is excluded

    return profile
end

-- Client and server both use this, so they always agree on a vehicle
function Fuel.getProfile(vehicle)
    local model = Fuel.hash(GetEntityModel(vehicle))
    local profile = profiles[model]

    if not profile then
        local vehicleType = GetVehicleType(vehicle)
        profile = buildProfile(model, vehicleType or 'automobile')

        -- A nil type means the entity isn't ready yet, so don't remember that answer
        if vehicleType then
            profiles[model] = profile
        end
    end

    return profile
end

function Fuel.sells(station, fuelType)
    for i = 1, #station.fuels do
        if station.fuels[i] == fuelType then return true end
    end

    return false
end

Fuel.stations = {}

for id, data in ipairs(Config.Stations) do
    local dispensers, headings = {}, {}
    local center = vec3(0.0, 0.0, 0.0)

    for i, coords in ipairs(data.dispensers) do
        dispensers[i] = vec3(coords.x, coords.y, coords.z)
        headings[i] = type(coords) == 'vector4' and coords.w or 0.0
        center = center + dispensers[i]
    end

    center = center / #dispensers

    local radius = 0.0
    for i = 1, #dispensers do
        radius = math.max(radius, #(center - dispensers[i]))
    end

    Fuel.stations[id] = {
        id = id,
        label = data.label,
        fuels = data.fuels,
        electric = data.fuels[1] == 'electric',
        dispensers = dispensers,
        headings = headings,
        center = center,
        radius = radius,
        prop = data.prop,
        hose = data.hose or Config.Distances.hose,
        blip = data.blip ~= false
    }
end

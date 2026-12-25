-- Carries fuel levels and jerry cans over a restart of this resource. Not a server restart, the vehicles are gone by then.

Snapshot = {}

local key = 'snapshot'
local convar = 'shepherd_fuel_run'

-- Convars last until the server process ends, so this tells one server run from the next
local run = GetConvar(convar, '')
if run == '' then
    run = ('%d-%d'):format(os.time(), math.random(1000000))
    SetConvar(convar, run)
end

local saved = GetResourceKvpString(key)
DeleteResourceKvp(key)

local data = saved and json.decode(saved)
local isValid = type(data) == 'table' and data.run == run

Snapshot.vehicles = isValid and data.vehicles or {}
Snapshot.cans = isValid and data.cans or {}

function Snapshot.save(vehicles, cans)
    SetResourceKvp(key, json.encode({ run = run, vehicles = vehicles, cans = cans }))
end

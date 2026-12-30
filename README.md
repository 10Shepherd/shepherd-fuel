# shepherd-fuel

Fuel and EV charging for FiveM. Fully standalone: no framework, no database, and fuel is free.

The server works out fuel use and refuelling itself. Clients never send it a fuel level.

## Install

Needs [ox_lib](https://github.com/overextended/ox_lib), [ox_target](https://github.com/overextended/ox_target), OneSync and server build 7290 or newer. Use the release zip of ox_lib, not the source, or its UI won't be built.

1. Drop `shepherd-fuel` into your `resources` folder.
2. Remove any other fuel script.
3. Add this to `server.cfg`, in this order:

```cfg
set onesync on

ensure ox_lib
ensure ox_target
ensure shepherd-fuel
```

It's written against ox_lib 3.42 and ox_target 1.18.

## Using it

- Target a pump or charger to fill the nearest vehicle, or target the vehicle itself while it's near one.
- The engine has to be off. Holding the exit key when you get out turns it off. `Config.Refuel.requireEngineOff` removes the rule.
- Press X to stop early. You keep what went in.
- Target a pump to fill a jerry can. Hold the can and target a vehicle to pour it, or to siphon fuel out while it's empty of people.
- The can's ammo is the fuel in it. It goes up when you fill it and down as you pour, including onto the ground.

`/setfuel <percent>` sets the vehicle you're in. It's limited to `group.admin`.

## Config

| File | |
| --- | --- |
| `config/main.lua` | Fuel types, fuel use, distances, jerry can, animations, blips |
| `config/vehicles.lua` | What each vehicle type, class and model runs on |
| `config/stations.lua` | Where the pumps and chargers are |
| `locales/en.json` | Text. Add another language file and set `setr ox:locale` |

### Fuel use

```lua
Config.FuelTypes.gasoline = { label = 'Gasoline', unit = 'L', flow = 4.0, liquid = true }
Config.Consumption.multiplier = 1.5 -- everything burns 50% faster
Config.Distances.hose = 9.0 -- vehicles can park further from the pump
```

### Engine-on fires

Off by default. With `Config.EngineFire.enabled`, people can refuel with the engine running, but each second carries a small chance of a fire. It's a real one that can spread and blow up vehicles or pumps. If your anticheat blocks explosions, allow type 3 (molotov).

### Vehicles

Settings stack in this order, and later ones win: default, type, class, electric list, model.

```lua
-- config/vehicles.lua

Config.Classes[19] = { fuelType = 'none' }                   -- military never needs fuel
Config.Classes[0] = { fuelType = 'electric', tank = 60.0 }   -- every compact is electric

Config.Models = {
    myevcar = { fuelType = 'electric', tank = 100.0 },       -- addon EV
    mytruck = { class = 20 },                                -- addon truck, gets the Commercial settings
    adminbuggy = { fuelType = 'none' }                       -- left alone
}
```

**Addon vehicles need an entry if they aren't a normal petrol car.** The server can't read a vehicle's class, so classes come from a list of vanilla models. Without an entry, an addon car runs on gasoline, and an addon helicopter or plane on aviation fuel.

If a large vehicle keeps failing with "too far from the vehicle", raise its `reach`.

### Stations

```lua
{
    label = 'My Station',
    fuels = { 'gasoline', 'diesel' },
    dispensers = { vec3(100.0, 200.0, 30.0), vec3(104.0, 200.0, 30.0) }
},
{
    label = 'My Charger',
    fuels = { 'electric' },
    prop = 'prop_parkingpay', -- spawned for you
    dispensers = { vec4(110.0, 200.0, 30.0, 90.0) }
}
```

Every pump needs an entry, because the server checks distance against this list. Pumps added by a custom map do nothing until they're listed. Electric and fuel have to be separate stations.

GTA has no charger model, so chargers use a parking pay machine. If you stream a better one, set it at the top of `config/stations.lua`.

## Discord log

Add a webhook to `server.cfg`, above the `ensure` lines, to post refuels, jerry cans, siphoning, engine fires and `/setfuel` to a staff-only channel. Use `set`, not `setr` or `sets`:

```cfg
set shepherd_fuel_log_webhook "https://discord.com/api/webhooks/..."
```

Turn each one on or off in `Config.StaffLog`. Without the webhook nothing is posted.

## Exports

```lua
-- server, these take an entity handle rather than a network id
exports['shepherd-fuel']:GetFuel(vehicle)      -- 0 to 100, nil if it doesn't use fuel
exports['shepherd-fuel']:SetFuel(vehicle, 75)
exports['shepherd-fuel']:GetFuelType(vehicle)

-- client, read only
exports['shepherd-fuel']:GetFuel(vehicle)
exports['shepherd-fuel']:GetFuelType(vehicle)
```

`Entity(vehicle).state.fuel` works on both sides too, but only for reading. Anything written to it gets replaced, so use `SetFuel`. The native fuel level is kept in step, so shepherd-hud needs no setup.

## What gets saved

- Fuel lasts as long as the vehicle does, including through a restart of this resource.
- Nothing is saved across a server restart, or after a vehicle is deleted. For garages, save `GetFuel` when storing a vehicle and call `SetFuel` after spawning it.
- Jerry can contents also survive a restart of this resource, but not the player leaving.
- A vehicle nobody has used starts at a random level, set in `Config.State`.

## Limits

- The jerry can is the plain GTA weapon, and its contents belong to the player rather than the can. One from a weapon menu starts empty, which shows as 1 ammo. Set `Config.JerryCan.startingFuel` to `'gasoline'` to start them full; the same player gets a full one at most every `startingFuelCooldown` minutes (10), and an empty one in between. Spawning another while you still have one doesn't refill it.
- By default FiveM lets clients write to the state of vehicles they own. This script never reads that back, and puts its own value in place again.
- Engine state and speed come from whoever is driving, because that's how FiveM syncs vehicles. A modified client could fake them to burn less fuel, but can't add any.

## Test checklist

- [ ] **Startup:** no errors in either console, and blips on the map
- [ ] **Gas car:** drive it and the level drops, then fill to 60% and to 100%. A full tank is refused
- [ ] **Empty:** `/setfuel 1`, drive until it dies, then pour in a jerry can and it starts again
- [ ] **EV:** charge a `neon` at a charger. The pump and the jerry can are both refused
- [ ] **Wrong fuel:** a `sultan` at a charger and at a helipad pump, and a gasoline can on a `mule`, are all refused
- [ ] **Other vehicles:** a bike, a boat at a dock and a helicopter at a helipad all fill. A `bmx` has no options
- [ ] **Cancelling:** stop with X, by dying, by deleting the vehicle and by starting the engine. The animation stops each time, and the vehicle keeps what was delivered
- [ ] **Siphoning:** fuel moves from the vehicle to the can. It's refused with someone inside, on an EV, and with a full can or one holding the other fuel
- [ ] **Engine fires:** with it enabled and `chance` at `50.0`, refuel with the engine on and it catches fire. A charger still refuses
- [ ] **Jerry can ammo:** it's full after filling at a pump, drops as you pour into a vehicle or on the ground, rises as you siphon, and stays right after switching weapons. A can from a weapon menu starts at 1 and can't be poured until it's filled
- [ ] **Two players:** both see the same level after a fill, after swapping drivers, and after one drives away and back. The second player can't fill a vehicle that's already being filled
- [ ] **Bad requests:** from a client console or test resource, call `lib.callback.await('shepherd-fuel:server:start', false, { mode = 'pump', netId = 1, station = 1, dispenser = 1, target = 9999 })` and `Entity(vehicle).state:set('fuel', 100, true)`. The first is refused and the second reverts
- [ ] **Restart:** `restart shepherd-fuel` during a fill. The animation clears, and the vehicle and jerry can keep their levels

## Changelog

Changes between releases are in [CHANGELOG.md](CHANGELOG.md).

## License

MIT with the Commons Clause, see [LICENSE](LICENSE). Use it, edit it and share it for free, but don't sell it, edited or not. Keep the license and credit with any copy you share.

Running this on a server that takes donations is allowed. Selling the script itself, or a modified version of it, is not.

## Credits

Pump positions come from [ox_fuel](https://github.com/overextended/ox_fuel), and charger, helipad and dock positions from [cdn-fuel](https://github.com/CodineDev/cdn-fuel). Vehicle classes come from [gta-v-data-dumps](https://github.com/DurtyFree/gta-v-data-dumps).

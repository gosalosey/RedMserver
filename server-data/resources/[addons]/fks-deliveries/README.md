# fks-deliveries

Commercial logistics for RedM (VORP / RSG): dynamic contracts between towns by wagon and by boat, goods with
weight / fragility / spoilage, multi-stop routes, chained contracts, a dynamic market, random road events and a
persistent career per character.
Every screen and notification is drawn by **fks-core**. This resource ships no HTML, CSS or JS.

## Installation

```cfg
ensure ox_lib
ensure oxmysql
ensure vorp_core          # or rsg-core
ensure fks-core           # 2.1.2 or newer
ensure fks-stables        # optional, before fks-deliveries
ensure fks-deliveries
```

The database tables are created on start (`fks_deliveries_players`, `fks_deliveries_market`).
`sql/install.sql` has the same statements for manual installs.

| Resource | Notes |
|---|---|
| `fks-core` **2.1.2+** | bridge (VORP / RSG), shared UI (menus, Tracker, dialogs), notifications, progress bar |
| `ox_lib` | server callbacks (`lib.callback`) |
| `oxmysql` | career and market |
| `vorp_core` or `rsg-core` | detected by fks-core |
| `fks-stables` *(optional)* | players can use their own wagon (`Config.OwnedWagons.enabled`, off by default) |
| `fks-gangs` *(optional)* | no deliveries while the player has a gang contract |

The server console says when fks-core is missing (with the download link) and whether fks-deliveries is up to date
or outdated compared with GitHub (`Config.VersionCheck`).

## Languages

`Config.Locale` in `config/main.lua`: `en` (default), `zh` (Chinese), `hi` (Hindi), `es` (Spanish), `fr` (French),
`ar` (Arabic), `bn` (Bengali) and `pt` (Portuguese). A key missing from a translation falls back to English.

## How it plays

1. Talk to a company clerk (**G**, blip on the map). The menu has four tabs: **Company** (your level and current
   contract), **Contracts** (the board), **Career** (stats, town reputation, unlocks) and **Market** (demand).
2. Open a contract to compare origin, stops, cargo, distance, time limit, reward, difficulty, risk and bonuses.
   Contracts that need a higher level (or a vehicle you have not unlocked yet) show as locked.
   **Accept** asks which vehicle to use: a company vehicle (with a deposit) or the one you still have from the
   last delivery.
3. The vehicle appears next to the company. Load the cargo standing next to it (**hold E**).
4. Get on the vehicle: the destination blip and the GPS route appear. An on-screen checkpoint over the place to go
   shows the distance in real time. On arrival the route is cleared and the blip moves to **Deliver here**:
   get off and unload (**hold E**).
5. The box at the top shows the destination, time left and cargo integrity.
6. After the last stop you are paid and you get an offer for a contract that **starts where you are** (chained
   route, with a growing bonus). Return company vehicles in any company menu to get the deposit back.

### Boats

- Maritime contracts need a `dock` (in water, next to a pier) on at least two towns and a `boatSpawn` (in water) on
  the company. The default config has docks at Blackwater, Saint Denis, Annesburg and Van Horn.
- Optional pier points let the player load and unload **standing on the pier**: `boatLoad` on the company and
  `pier` on the town (Saint Denis has both). Without them the player works next to the boat.
- The mission boat does not sink (`Config.Boats.noSink`). If it sinks anyway, the contract fails.

### Events

Road ambush, breakdown (**a wheel comes off**, repair it to go on), call for help on the roadside, suspicious
cargo offer and a leaking boat. Each one has its chance, cooldown, level and transport in `config/events.lua`.

## Configuration (everything in `config/`)

| File | What |
|---|---|
| `main.lua` | language, keys, blips / GPS / checkpoint, HUD, timings, integrity rules, physical cargo, integrations, security, admin |
| `locations.lua` | towns: land delivery zone, optional boat `dock` and `pier` |
| `companies.lua` | clerks: model, position, hours, blip, transports, contract kinds, wagon / boat spawn, `boatLoad`, return point |
| `cargo.lua` | categories and goods (weight, value, fragility, spoilage, risk, level, optional inventory item) |
| `vehicles.lua` | vehicle classes, company vehicles (capacity, level, deposit), boats, return rules, accepted fks-stables models |
| `contracts.lua` | board size and refresh, contract templates, reward formula and limits, chained offers |
| `market.lua` | demand per town and good, limits, recovery, drift |
| `progression.lua` | XP curve, XP per contract, titles, level bonus, town reputation |
| `events.lua` | ambush, breakdown, call for help, suspicious cargo, boat leak |

Names of towns, goods, vehicles, contracts and titles come from `locales/`. Add `label = '...'` to any entry in the
config to override it.

Nine companies come configured: Valentine, Blackwater, Rhodes, Saint Denis, Annesburg, Van Horn, Strawberry,
Armadillo and Tumbleweed. To add or move one, stand on the spot and use

```
/deliveries_coords
```

It prints `vector3` / `vector4` of your position (or of the boat you sit in) and whether it is **in water**.

## Reward formula (server only)

```
base  = km x perKm + cargo value x cargoValue + weight x perWeight
gross = base x (1 + risk x R.risk) x (1 + urgency x R.urgency) x (1 + (stops-1) x R.perStop) x demand
final = gross x (1 + level bonus + town reputation bonus + chain bonus) x suspicious x integrity multiplier
        limited by maxPerContract and maxPerHour (per character)
```
Demand is frozen when the contract is generated. With `partial = true` each intermediate stop pays its share at once
and the rest is paid at the end; stops are marked paid, so nothing is paid twice.

## Security

The client never decides money, XP, completion, quantities or the final integrity.

- Every request is rate limited (`Config.Security.rateLimit`) and the mission state is checked (stage, stop, ids).
- Loading / unloading / repairs: the server starts a timer, the client shows the progress bar, the server refuses a
  finish that comes too early and checks the player **and the vehicle** positions again.
- The company vehicle the client creates is checked (model, distance to the spawn) or deleted. fks-stables wagons
  are accepted only with the server state fks-stables puts on them (`fksOwner = player`).
- Contract ids and mission ids are unique and never reused; a taken contract leaves the board for everyone.
- A delivery faster than `straight distance / maxSpeed` is refused; a vehicle moving faster than `maxSpeed x 1.5`
  between server checks is a teleport (logged, fails the contract with `teleportFails`).
- Hourly payment cap per character. Suspicious actions are printed, sent to `Config.Security.webhook` and fired as
  the server event `fks-deliveries:suspicious (src, reason, detail)`.

### Known limits

1. **Impacts are measured on the client** (RedM has no server physics). The server also reads the vehicle health,
   spoilage and event losses are computed on the server, every hit is capped and rewards have per-contract and
   per-hour caps.
2. **Vehicles and event peds are created by the client** (as in every RedM script). The server validates them and
   deletes them itself at the end, on disconnect and on resource stop.
3. **Positions come from OneSync**, which the client owns for its ped and vehicle. Teleports are detected by speed.
4. **fks-stables wagon ownership** relies on the `fksOwner` state bag, which a client can also write on entities it
   owns. The worst case is using a wagon model without owning it (no extra money).
5. **Opening hours** use the client game clock (the server has none). They only decide whether the menu opens.

## Restarts and disconnects

- Deliveries live in server memory. **Disconnect** = contract cancelled (counts as failed only with
  `Config.Missions.disconnectCountsAsFail`), vehicle deleted. The deposit is **not** returned: the player is
  offline and the framework can only pay players who are online.
- **Resource restart** = every delivery ends, vehicles and event peds are deleted, deposits go back to the players
  online. Career and market are already in the database.
- Restarting **fks-core** only redraws the HUD.

## Commands

| Command | Who | |
|---|---|---|
| `/deliveries_abandon` | player | gives up the current contract (asks first) |
| `/deliveries_coords` | everyone (`Config.Admin.coordsCommand`) | prints your position for the config |
| `/deliveries_cancel <id>` | admin | cancels a player's delivery (not counted as failed, deposit back) |
| `/deliveries_reset <id>` | admin | deletes a player's career |
| `/deliveries_refresh` | admin | builds every board again |
| `/deliveries_market [reset]` | admin | prints the demand to the console / resets it |

## For developers

Server exports:
```lua
exports['fks-deliveries']:GetActiveDelivery(src) -- { id, template, stage, integrity, stop, stops } | nil
exports['fks-deliveries']:GetProfile(src)        -- { level, xp, completed, failed, earned } | nil
```
Server events: `fks-deliveries:started (src, missionId, template)`, `fks-deliveries:completed (src, data)`,
`fks-deliveries:failed (src, missionId, reason)`, `fks-deliveries:suspicious (src, reason, detail)`.

## License

GNU GPL v3 or later. See [LICENSE](LICENSE).

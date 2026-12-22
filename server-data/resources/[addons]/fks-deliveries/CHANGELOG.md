# Changelog

## 1.0.1

- **Fix:** a wagon that broke down could not be driven again after the repair, because the wheel that came off
  never went back on. The repair now puts a new wagon of the same model in its place, and the server checks it
  before the delivery moves to it. The player's own fks-stables wagons no longer lose a wheel.
- **Kept vehicles are collected:** a company vehicle left behind after a delivery (`Config.VehicleReturn.idleDistance`
  away for `idleMinutes`) disappears, with a warning first. New `autoMinutes` sets how long the vehicle stays in
  `'auto'` mode.

## 1.0.0

First release. **Requires fks-core 2.1.2+**, ox_lib and oxmysql (VORP or RSG).

- **Companies:** nine trading companies (Valentine, Blackwater, Rhodes, Saint Denis, Annesburg, Van Horn,
  Strawberry, Armadillo, Tumbleweed), each with a clerk NPC, a map blip and optional opening hours.
- **Contracts:** a board per company that refreshes on a timer. Eight templates (trade, fresh goods, fragile,
  distribution route, urgent, valuables, sea freight, valuables by sea), multi-stop routes with partial payments
  and chained offers that start where the last delivery ended, with a growing bonus.
- **Cargo:** goods with weight, value, fragility, spoilage and risk. Integrity drops with crashes, roll-overs,
  vehicle damage and time (perishables); the final pay depends on it. Optional real inventory items.
- **Vehicles:** company wagons and a steamboat with a deposit, unlocked by level, returned in any company menu.
  Optional fks-stables wagons.
- **Boats:** docks and optional pier points to load and unload standing on land. The mission boat does not sink;
  if it does, the contract fails.
- **Navigation:** the destination blip and GPS route appear when the player gets on the vehicle; an on-screen
  checkpoint shows the place to go with the distance in real time; on arrival the blip moves to the unload spot.
- **Events:** road ambush, breakdown (a wheel comes off until it is repaired), call for help, suspicious cargo
  offer (with a law alert) and a leaking boat.
- **Market:** demand per town and good that changes with time and with every delivery.
- **Career:** levels, titles, XP, statistics, town reputation and unlocks per character.
- **Security:** everything is decided on the server (timers, positions, vehicle checks, rate limits, teleport
  detection, per-contract and per-hour payment caps, Discord webhook for suspicious actions).
- **Admin:** `/deliveries_cancel`, `/deliveries_reset`, `/deliveries_refresh`, `/deliveries_market` and
  `/deliveries_coords`.
- Locales: English, Chinese, Hindi, Spanish, French, Arabic, Bengali and Portuguese. The server console warns when
  fks-core is missing and when a new version is out.

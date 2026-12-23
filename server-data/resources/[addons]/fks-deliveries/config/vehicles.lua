---------------------------------------------------------------------------
-- Vehicles
---------------------------------------------------------------------------

-- Vehicle classes: the cargo categories (config/cargo.lua) list which classes can carry them.
-- transport = 'wagon' | 'boat'
Config.VehicleClasses = {
    light      = { transport = 'wagon' },
    cargo      = { transport = 'wagon' },
    heavy      = { transport = 'wagon' },
    armoured   = { transport = 'wagon' },
    boat_small = { transport = 'boat' },
    boat_cargo = { transport = 'boat' },
}

-- Vehicles lent by the companies (modality A).
--   id        unique id
--   model     game model
--   class     id of Config.VehicleClasses
--   capacity  maximum load (sum of cargo weight)
--   level     career level needed
--   deposit   $ charged when taking it, given back when it is returned (0 = free)
--   label     nil = translated name from locales (vehicle_<id>)
Config.CompanyVehicles = {
    { id = 'cart',      model = 'cart01',            class = 'light',    capacity = 300, level = 1,  deposit = 5 },
    { id = 'supply',    model = 'wagon05x',          class = 'cargo',    capacity = 300, level = 3,  deposit = 15 },
    { id = 'freight',   model = 'supplywagon',       class = 'heavy',    capacity = 600, level = 10, deposit = 30 },
    { id = 'armoured',  model = 'stagecoach004_2x',  class = 'armoured', capacity = 250, level = 15, deposit = 60 },
    -- boats (only at companies with a boatSpawn)
    { id = 'steamboat', model = 'boatsteam02x',      class = 'boat_cargo', capacity = 400, level = 1, deposit = 25 },
}

-- Boats: RDR2 sinks boats in "sink zones" (and RedM boats can sink on their own). noSink = the mission boat is
-- invincible and the sink zones are off while the player sails it. Cargo integrity still drops with hard hits.
Config.Boats = {
    noSink = true,
}

-- What happens to a company vehicle after the last delivery:
--   'company' = take it back to any company that lends that kind of vehicle (company menu -> Return vehicle) to
--               get the deposit back. Not returned within `returnMinutes` = it disappears and the deposit is lost.
--   'auto'    = the deposit comes back at once and the vehicle disappears `autoMinutes` later.
-- In both modes the same vehicle can be used for the next (chained) contract.
-- A kept vehicle the player walks away from (`idleDistance`) for `idleMinutes` is collected too, so wagons do not
-- stay in the world ('company' mode: the deposit is lost).
Config.VehicleReturn = {
    mode = 'company',
    returnMinutes = 30,
    returnRadius = 40.0,       -- the vehicle must be this close to the clerk / returnPoint
    autoMinutes = 2,           -- 'auto' mode (never before the chained offer runs out)
    idleMinutes = 3,           -- 0 = off
    idleDistance = 150.0,
    depositOnFail = false,     -- give the deposit back when a contract fails
}

-- Player-owned wagons from fks-stables (modality B). The wagon must be out (spawned by fks-stables) and close to
-- the company. Ownership is checked on the server with the state fks-stables puts on its wagons.
--   models = capacity and class per model. A model not listed here cannot be used.
Config.OwnedWagons = {
    enabled = true,           -- wagons bought at the stables (sb_stables) can haul freight
    models = {
        cart01 = { class = 'light', capacity = 90 },
        cart02 = { class = 'light', capacity = 90 },
        cart03 = { class = 'light', capacity = 110 },
        cart05 = { class = 'light', capacity = 100 },
        cart06 = { class = 'light', capacity = 130 },
        cart04 = { class = 'cargo', capacity = 180 },
        cart07 = { class = 'light', capacity = 140 },
        cart08 = { class = 'light', capacity = 170 },
        wagon02x = { class = 'cargo', capacity = 320 },
        wagon04x = { class = 'cargo', capacity = 350 },
        wagon05x = { class = 'cargo', capacity = 300 },
        wagon06x = { class = 'cargo', capacity = 400 },
        wagon03x = { class = 'heavy', capacity = 550 },
        supplywagon = { class = 'heavy', capacity = 600 },
        chuckwagon000x = { class = 'cargo', capacity = 380 },
        chuckwagon002x = { class = 'cargo', capacity = 360 },
        utilliwag = { class = 'cargo', capacity = 320 },
        gatchuck = { class = 'cargo', capacity = 220 },
        wagondairy01x = { class = 'light', capacity = 140 },
        wagonwork01x = { class = 'light', capacity = 140 },
        stagecoach004_2x = { class = 'armoured', capacity = 250 },
        stagecoach004x = { class = 'armoured', capacity = 300 },
    },
}

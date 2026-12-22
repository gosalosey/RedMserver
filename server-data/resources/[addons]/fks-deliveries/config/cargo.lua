---------------------------------------------------------------------------
-- Cargo categories and goods.
-- Names: leave `label` out to use the translated name from locales/ (key cargo_<id> / category_<id>),
-- or set `label = 'My name'` to override it.
---------------------------------------------------------------------------

--   fragility   0-2: multiplies the damage of every impact (0 = never damaged by hits)
--   perishable  true: integrity drops with time (see `fresh` / `decay` on each good)
--   risk        0-1: added to the contract risk (more pay, more ambushes)
--   vehicles    which vehicle classes can carry it (ids of Config.VehicleClasses in config/vehicles.lua)
Config.CargoCategories = {
    common     = { fragility = 0.6, perishable = false, risk = 0.0,  vehicles = { 'light', 'cargo', 'heavy', 'armoured', 'boat_small', 'boat_cargo' } },
    fragile    = { fragility = 1.6, perishable = false, risk = 0.1,  vehicles = { 'light', 'cargo', 'heavy', 'armoured', 'boat_cargo' } },
    perishable = { fragility = 0.8, perishable = true,  risk = 0.05, vehicles = { 'light', 'cargo', 'heavy', 'boat_small', 'boat_cargo' } },
    valuable   = { fragility = 1.0, perishable = false, risk = 0.6,  vehicles = { 'armoured', 'cargo', 'boat_cargo' } },
}

--   category   id from Config.CargoCategories
--   weight     weight of one unit (crate / sack / bundle). Vehicle capacity is in the same unit.
--   value      base value of one unit ($). Feeds the reward.
--   fragility  optional, overrides the category value
--   risk       optional, added to the category risk
--   fresh      perishable: minutes before it starts to spoil
--   decay      perishable: integrity % lost per minute after `fresh`
--   level      career level needed to get contracts with it (default 1)
--   boat       false = never on boat contracts
--   item       inventory item given / taken when Config.Physical.enabled (nil = always virtual)
Config.Cargo = {
    -- common
    wood       = { category = 'common', weight = 12, value = 2.0 },
    grain      = { category = 'common', weight = 8,  value = 1.6 },
    tools      = { category = 'common', weight = 6,  value = 4.5 },
    cloth      = { category = 'common', weight = 4,  value = 3.5 },
    materials  = { category = 'common', weight = 14, value = 2.4 },
    water      = { category = 'common', weight = 10, value = 1.2, boat = false },
    medicine   = { category = 'common', weight = 2,  value = 7.0, level = 3 },
    industrial = { category = 'common', weight = 10, value = 4.0, level = 3 },

    -- fragile
    glass      = { category = 'fragile', weight = 6, value = 5.0, level = 2 },
    bottles    = { category = 'fragile', weight = 5, value = 4.0 },
    porcelain  = { category = 'fragile', weight = 4, value = 8.0, level = 5 },
    instruments= { category = 'fragile', weight = 5, value = 11.0, fragility = 2.0, level = 8 },

    -- perishable
    meat       = { category = 'perishable', weight = 6, value = 3.5, fresh = 8, decay = 3.0 },
    fish       = { category = 'perishable', weight = 5, value = 3.0, fresh = 6, decay = 4.0 },
    fruit      = { category = 'perishable', weight = 4, value = 2.5, fresh = 10, decay = 2.0 },
    vegetables = { category = 'perishable', weight = 5, value = 2.0, fresh = 12, decay = 1.5 },

    -- valuable
    gold       = { category = 'valuable', weight = 8, value = 40.0, risk = 0.2, level = 15 },
    jewelry    = { category = 'valuable', weight = 2, value = 55.0, fragility = 1.2, level = 20 },
    documents  = { category = 'valuable', weight = 1, value = 30.0, fragility = 0.3, level = 10 },
    luxury     = { category = 'valuable', weight = 4, value = 25.0, fragility = 1.4, level = 12 },
}

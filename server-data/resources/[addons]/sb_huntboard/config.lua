-- Hunting contracts: a butcher wants a certain animal. Sell them to any butcher as usual; the bonus comes with the last one.
Config = {}
Config.Reach     = 3.5     -- metres from a butcher to take or drop a contract (Y)
Config.SellReach = 8.0     -- a sale only counts at a butcher
Config.HourCap   = 60.0    -- most a character can earn from contract bonuses in an hour
Config.TimeLimit = 120     -- minutes to finish before the contract lapses
Config.Rest      = 120     -- seconds after a contract before the next one

-- name = as in vorp_hunting's Config.Animals; good = pelts must be good or perfect (whole carcasses always count)
Config.Contracts = {
    { name = 'Deer',                 from = 2, to = 4, bonus = 4,  xp = 30 },
    { name = 'Buck',                 from = 2, to = 3, bonus = 6,  xp = 35, good = true },
    { name = 'Wild Turkey',          from = 2, to = 4, bonus = 4,  xp = 30 },
    { name = 'Boar',                 from = 2, to = 3, bonus = 6,  xp = 35 },
    { name = 'Coyote',               from = 2, to = 3, bonus = 5,  xp = 35 },
    { name = 'American Red Fox',     from = 1, to = 3, bonus = 6,  xp = 35, good = true },
    { name = 'North American Racoon',from = 2, to = 3, bonus = 4,  xp = 30 },
    { name = 'North American Beaver',from = 2, to = 3, bonus = 7,  xp = 40, good = true },
    { name = 'Elk',                  from = 1, to = 2, bonus = 9,  xp = 50, good = true },
    { name = 'Big Horn Ram',         from = 1, to = 2, bonus = 9,  xp = 50 },
    { name = 'Bison',                from = 1, to = 2, bonus = 10, xp = 55 },
    { name = 'Moose',                from = 1, to = 1, bonus = 10, xp = 55, good = true },
    { name = 'Cougar',               from = 1, to = 1, bonus = 14, xp = 70 },
    { name = 'Big Grey Wolf',        from = 1, to = 2, bonus = 12, xp = 60 },
    { name = 'Bear',                 from = 1, to = 1, bonus = 15, xp = 75, good = true },
    { name = 'Alligator',            from = 1, to = 1, bonus = 15, xp = 75 },
}

-- the butchers (same places as vorp_hunting)
Config.Butchers = {
    { name = 'Valentine Butcher',   at = vector3(-339.0141, 767.6358, 115.5645) },
    { name = 'Strawberry Butcher',  at = vector3(-1753.143, -392.4201, 155.2578) },
    { name = 'Blackwater Butcher',  at = vector3(-754.0, -1285.158, 43.03) },
    { name = 'Annesburg Butcher',   at = vector3(2934.51, 1301.159, 43.48365) },
    { name = 'Van Horn Butcher',    at = vector3(2991.844, 572.0218, 43.36182) },
    { name = 'Rhodes Butcher',      at = vector3(1297.578, -1277.589, 74.88102) },
    { name = 'Armadillo Butcher',   at = vector3(-3691.438, -2623.152, -14.75121) },
    { name = 'Tumbleweed Butcher',  at = vector3(-5510.371, -2947.005, -1.894515) },
    { name = 'Landing Butcher',     at = vector3(-1435.61, -2330.28, 43.66) },
    { name = 'Saint Denis Butcher', at = vector3(2819.54, -1331.21, 45.00) },
}

-- Haul contracts: take an order for timber or stone and ore at a general store, gather it, deliver it.
Config = {}
Config.Debug = false

Config.Reach    = 3.0     -- metres from the store counter to take an order (U timber, K stone and ore)
Config.DropReach = 6.0    -- metres from the drop-off to hand the goods over (on foot, horse or wagon)
Config.MinTrip  = 800.0   -- a drop-off is never closer than this to where the order came from
Config.Base     = 2.00    -- dollars for any delivery
Config.PerKm    = 1.25    -- plus this for every kilometre (straight line) from the store to the drop-off
Config.MaxPay   = 15.00   -- most one delivery pays
Config.HourCap  = 40.00   -- most a character can earn from deliveries in one hour
Config.Rest     = 60      -- seconds after a delivery or cancel before taking a new order
Config.TimeLimit = 90     -- minutes to finish an order before it is called off

-- orders: item, the amount asked (from - to), and how much more it pays than plain goods
Config.Orders = {
    timber = {
        { item = 'wood',   label = 'Soft Wood', from = 30, to = 45, worth = 1.0 },
        { item = 'hwood',  label = 'Hard Wood', from = 15, to = 25, worth = 1.15 },
        { item = 'fibers', label = 'Fibers',    from = 12, to = 20, worth = 1.0 },
    },
    stone = {
        { item = 'rock',   label = 'Rock',    from = 25, to = 40, worth = 1.0 },
        { item = 'iron',   label = 'Iron',    from = 15, to = 30, worth = 1.1 },
        { item = 'coal',   label = 'Coal',    from = 6,  to = 12, worth = 1.25 },
        { item = 'copper', label = 'Copper',  from = 5,  to = 10, worth = 1.3 },
        { item = 'clay',   label = 'Clay',    from = 6,  to = 12, worth = 1.15 },
        { item = 'salt',   label = 'Salt',    from = 5,  to = 10, worth = 1.2 },
    },
}

-- where orders are taken: the general store counters (same places as vorp_stores)
Config.Stores = {
    { name = 'Valentine General Store',   at = vector3(-324.628, 803.9818, 116.88) },
    { name = 'Rhodes General Store',      at = vector3(1330.227, -1293.41, 76.021) },
    { name = 'Strawberry General Store',  at = vector3(-1789.66, -387.918, 159.32) },
    { name = 'Blackwater General Store',  at = vector3(-784.738, -1321.73, 42.884) },
    { name = 'Armadillo General Store',   at = vector3(-3687.34, -2623.53, -13.43) },
    { name = 'Tumbleweed General Store',  at = vector3(-5485.70, -2938.08, -0.299) },
    { name = 'Saint Denis General Store', at = vector3(2824.863, -1319.74, 45.755) },
    { name = 'Van Horn General Store',    at = vector3(3025.420, 561.7910, 43.722) },
}
-- where goods may be delivered: the stores above and the stables (same places as sb_stables)
Config.Drops = {
    { name = 'Valentine Stable',   at = vector3(-365.87, 789.51, 116.17) },
    { name = 'Rhodes Stable',      at = vector3(1432.97, -1295.39, 76.82) },
    { name = 'Wapiti Stable',      at = vector3(482.06, 2215.17, 247.16) },
    { name = 'Saint Denis Stable', at = vector3(2510.58, -1456.83, 46.31) },
    { name = 'Strawberry Stable',  at = vector3(-1816.81, -561.99, 156.07) },
    { name = 'Blackwater Stable',  at = vector3(-876.57, -1365.10, 43.53) },
    { name = 'Tumbleweed Stable',  at = vector3(-5514.24, -3041.81, -2.39) },
}
for _, s in ipairs(Config.Stores) do table.insert(Config.Drops, s) end

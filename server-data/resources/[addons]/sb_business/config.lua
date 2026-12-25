-- sb_business: player-owned businesses on top of the town's NPC businesses.
-- The NPC at every business keeps serving around the clock, owned or not. Owning one adds the owner's side of it:
-- an account, staff, wages and (stage 2) the owner's own counter beside the NPC, open only while staff are clocked in.
-- Deeds are bought from the deed clerk at a bank. One business per character: sell it before buying another.
-- Every sum of money is decided and checked on the server.
Config = {}

Config.Debug = false

-- the deed clerk: one at each bank (banks stay run by the town). An admin can stand where he should be and type
-- /deedclerk to move the nearest one there (kept in clerks.json).
Config.Clerk = { model = 's_m_m_bankclerk_01', reach = 2.2 }
Config.Clerks = {
    valentine  = { label = 'Valentine Land Office',   at = vector4(-306.15, 774.30, 117.70, 18.69) },
    blackwater = { label = 'Blackwater Land Office',  at = vector4(-811.30, -1275.60, 43.64, 176.86) },
    saintdenis = { label = 'Saint Denis Land Office', at = vector4(2643.40, -1293.30, 52.25, 30.64) },
    rhodes     = { label = 'Rhodes Land Office',      at = vector4(1294.60, -1303.80, 77.04, 327.08) },
}

Config.SellBack = 0.5            -- the town buys a deed back for this share of its price
Config.Reach = 6.0               -- how close to the business you stand to open its book or clock in
Config.DutyLeave = 35.0          -- staff further than this from their business are clocked out
Config.BookKey = 0x55            -- U (raw key) opens the business book near your own business
Config.MaxWage = 3.00            -- the most an hour's wage may be ($ per real hour on duty)
Config.NpcCut = 0.05             -- the business account gets this share of what customers spend at its NPC
Config.Repossess = 14            -- days of unpaid upkeep before the town takes the business back
Config.HistoryKeep = 60          -- days of history kept

-- wholesale orders (stage 3): general stores, gunsmiths and butchers can order the goods their town store sells, delivered to
-- the shelf, paid from the account. Never cheaper than SellGuard x what a town store pays for the item (no buy-low-sell-to-town loop).
Config.Wholesale = {
    Kinds     = { store = true, gunshop = true, butcher = true },
    Mul       = 0.65,   -- wholesale price = this x the store price
    SellGuard = 1.25,
    DailyCap  = 400,    -- dollars of wholesale a business can order in a day
}

-- the owner's counter (stage 2): a shelf of goods the staff stock from their own pockets, and a wanted list of goods the business buys from players
Config.Counter = {
    SalesTax  = 0.05,   -- the town takes this share of every shelf sale (paid out of the proceeds, not added to the customer's price)
    MinMul    = 0.5,    -- shelf price can go from MinMul x to MaxMul x the town store price of the item...
    MaxMul    = 2.0,
    FreeMin   = 0.05,   -- ...or, for an item no town store sells, from FreeMin to FreeMax
    FreeMax   = 50.0,
    WantMul   = 1.0,    -- the business never pays a player more than WantMul x the town store price (or FreeMax) on its wanted list
    MaxLines  = 40,     -- different goods on a shelf, and on a wanted list
    MaxQty    = 1000,   -- of one good on a shelf
    SalesKeep = 30,     -- days of sales records kept
    Blocked   = { money = true, gold = true },  -- items that can never go on a shelf or wanted list
}
Config.TransferFee = 0.05        -- the land office keeps this share when a business is sold to another player

-- positions, and what each may do in the book. The owner may do everything.
--   deposit, withdraw, staff (hire / fire / wages), counter (open or close it, stage 2), stock (stage 2), prices (stage 2), history
Config.Roles = {
    manager = { label = 'Manager', can = { deposit = true, withdraw = true, staff = true, counter = true, stock = true, prices = true, history = true } },
    clerk   = { label = 'Clerk',   can = { deposit = true, counter = true, stock = true, history = true } },
    hand    = { label = 'Hand',    can = { deposit = true, stock = true } },
}
Config.MaxStaff = 6

-- kinds of business: what links them to the town's NPC service, and their weekly upkeep as a share of the deed's price
Config.Kinds = {
    store   = { label = 'General Store', upkeep = 0.02 },
    gunshop = { label = 'Gun Shop',      upkeep = 0.02 },
    butcher = { label = 'Butcher',       upkeep = 0.02 },
    stable  = { label = 'Stable',        upkeep = 0.02 },
    tailor  = { label = 'Clothing Store', upkeep = 0.02 },
}

-- every business that can be owned. link = the existing NPC service it sits on (store = a vorp_stores store id,
-- stable = an sb_stables stable name, tailor = a clothing store); at = where its NPC stands (the book opens near it)
Config.Businesses = {
    valentine_store   = { label = 'Valentine General Store',    kind = 'store',   town = 'Valentine',   price = 1500, link = { 'store', 'Valentine' },   at = vector3(-324.63, 803.98, 116.88) },
    rhodes_store      = { label = 'Rhodes General Store',       kind = 'store',   town = 'Rhodes',      price = 1500, link = { 'store', 'Rhodes' },      at = vector3(1330.23, -1293.41, 76.02) },
    strawberry_store  = { label = 'Strawberry General Store',   kind = 'store',   town = 'Strawberry',  price = 1200, link = { 'store', 'Strawberry' },  at = vector3(-1789.66, -387.92, 159.32) },
    blackwater_store  = { label = 'Blackwater General Store',   kind = 'store',   town = 'Blackwater',  price = 2000, link = { 'store', 'Blackwater' },  at = vector3(-784.74, -1321.73, 42.88) },
    armadillo_store   = { label = 'Armadillo General Store',    kind = 'store',   town = 'Armadillo',   price = 1000, link = { 'store', 'Armadillo' },   at = vector3(-3687.34, -2623.53, -13.43) },
    tumbleweed_store  = { label = 'Tumbleweed General Store',   kind = 'store',   town = 'Tumbleweed',  price = 1000, link = { 'store', 'Tumbleweed' },  at = vector3(-5485.70, -2938.08, -0.30) },
    saintdenis_store  = { label = 'Saint Denis General Store',  kind = 'store',   town = 'Saint Denis', price = 2500, link = { 'store', 'StDenis' },     at = vector3(2824.86, -1319.74, 45.76) },
    vanhorn_store     = { label = 'Van Horn Trading Post',      kind = 'store',   town = 'Van Horn',    price = 1200, link = { 'store', 'Vanhorn' },     at = vector3(3025.42, 561.79, 43.72) },
    blackwater_bait   = { label = 'Blackwater Bait Shop',       kind = 'store',   town = 'Blackwater',  price = 800,  link = { 'store', 'BlackwaterFishing' }, at = vector3(-756.07, -1360.76, 43.72) },
    valentine_guns    = { label = 'Valentine Gunsmith',         kind = 'gunshop', town = 'Valentine',   price = 2500, link = { 'store', 'Valentinegunstore' },  at = vector3(-280.46, 779.03, 119.25) },
    saintdenis_guns   = { label = 'Saint Denis Gunsmith',       kind = 'gunshop', town = 'Saint Denis', price = 3000, link = { 'store', 'SaintDgunstore' },     at = vector3(2717.75, -1286.62, 49.64) },
    rhodes_guns       = { label = 'Rhodes Gunsmith',            kind = 'gunshop', town = 'Rhodes',      price = 2500, link = { 'store', 'Rhodesgunstore' },     at = vector3(1322.95, -1323.21, 77.89) },
    annesburg_guns    = { label = 'Annesburg Gunsmith',         kind = 'gunshop', town = 'Annesburg',   price = 2000, link = { 'store', 'Annesburggunstore' },  at = vector3(2948.16, 1318.79, 44.82) },
    tumbleweed_guns   = { label = 'Tumbleweed Gunsmith',        kind = 'gunshop', town = 'Tumbleweed',  price = 2000, link = { 'store', 'Tumbleweedgunstore' }, at = vector3(-5505.97, -2963.91, -0.64) },
    valentine_butcher = { label = 'Valentine Butcher',          kind = 'butcher', town = 'Valentine',   price = 1800, link = { 'store', 'ValentineButcher' },   at = vector3(-335.77, 762.88, 116.54) },
    blackwater_butcher = { label = 'Blackwater Butcher',        kind = 'butcher', town = 'Blackwater',  price = 1800, link = { 'store', 'BlackwaterButcher' },  at = vector3(-752.75, -1288.88, 43.40) },
    saintdenis_butcher = { label = 'Saint Denis Butcher',       kind = 'butcher', town = 'Saint Denis', price = 2200, link = { 'store', 'SaintDenisButcher' },  at = vector3(2821.29, -1327.54, 46.57) },
    valentine_stable  = { label = 'Valentine Stable',           kind = 'stable',  town = 'Valentine',   price = 3000, link = { 'stable', 'Valentine Stable' },   at = vector3(-365.15, 792.68, 115.18) },
    rhodes_stable     = { label = 'Rhodes Stable',              kind = 'stable',  town = 'Rhodes',      price = 2500, link = { 'stable', 'Rhodes Stable' },      at = vector3(1434.64, -1294.89, 76.82) },
    saintdenis_stable = { label = 'Saint Denis Stable',         kind = 'stable',  town = 'Saint Denis', price = 3500, link = { 'stable', 'Saint Denis Stable' }, at = vector3(2512.35, -1456.89, 45.20) },
    strawberry_stable = { label = 'Strawberry Stable',          kind = 'stable',  town = 'Strawberry',  price = 2200, link = { 'stable', 'Strawberry Stable' },  at = vector3(-1818.45, -564.83, 155.06) },
    blackwater_stable = { label = 'Blackwater Stable',          kind = 'stable',  town = 'Blackwater',  price = 3000, link = { 'stable', 'Blackwater Stable' },  at = vector3(-878.35, -1364.81, 42.53) },
    tumbleweed_stable = { label = 'Tumbleweed Stable',          kind = 'stable',  town = 'Tumbleweed',  price = 2000, link = { 'stable', 'Tumbleweed Stable' },  at = vector3(-5515.07, -3039.51, -3.39) },
    valentine_tailor  = { label = 'Valentine Clothing Store',   kind = 'tailor',  town = 'Valentine',   price = 1500, link = { 'tailor', 'Valentine' },   at = vector3(-325.55, 773.02, 116.44) },
    blackwater_tailor = { label = 'Blackwater Clothing Store',  kind = 'tailor',  town = 'Blackwater',  price = 1800, link = { 'tailor', 'Blackwater' },  at = vector3(-761.31, -1293.64, 43.84) },
    rhodes_tailor     = { label = 'Rhodes Clothing Store',      kind = 'tailor',  town = 'Rhodes',      price = 1500, link = { 'tailor', 'Rhodes' },      at = vector3(1323.02, -1292.14, 77.08) },
    saintdenis_tailor = { label = 'Saint Denis Clothing Store', kind = 'tailor',  town = 'Saint Denis', price = 2200, link = { 'tailor', 'Saint Denis' }, at = vector3(2552.89, -1163.73, 53.73) },
    strawberry_tailor = { label = 'Strawberry Clothing Store',  kind = 'tailor',  town = 'Strawberry',  price = 1200, link = { 'tailor', 'Strawberry' },  at = vector3(-1791.07, -392.71, 160.29) },
}

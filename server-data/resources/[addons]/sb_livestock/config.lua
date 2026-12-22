Config = {}

-- Animals for sale. kind: which ones breed together. sex: m / f. price: to buy, sell: what a butcher pays for a grown one.
-- product: what you collect from a grown, fed and watered animal, every `every` minutes.
Config.Animals = {
    hen     = { label = 'Hen',     kind = 'chicken', sex = 'f', model = 'a_c_chicken_01', price = 3,  sell = 2,  product = { item = 'egg',  label = 'eggs', verb = 'Collect eggs', every = 90,  from = 1, to = 2 } },
    rooster = { label = 'Rooster', kind = 'chicken', sex = 'm', model = 'a_c_rooster_01', price = 4,  sell = 2 },
    cow     = { label = 'Cow',     kind = 'cow',     sex = 'f', model = 'a_c_cow',        price = 35, sell = 24, product = { item = 'milk', label = 'milk', verb = 'Milk the cow', every = 180, from = 1, to = 2 } },
    bull    = { label = 'Bull',    kind = 'cow',     sex = 'm', model = 'a_c_bull_01',    price = 45, sell = 30 },
    ewe     = { label = 'Ewe',     kind = 'sheep',   sex = 'f', model = 'a_c_sheep_01',   price = 15, sell = 10, product = { item = 'wool', label = 'wool', verb = 'Shear', every = 360, from = 2, to = 3 } },
    ram     = { label = 'Ram',     kind = 'sheep',   sex = 'm', model = 'a_c_sheep_01',   price = 18, sell = 11, product = { item = 'wool', label = 'wool', verb = 'Shear', every = 360, from = 2, to = 3 } },
    sow     = { label = 'Sow',     kind = 'pig',     sex = 'f', model = 'a_c_pig_01',     price = 12, sell = 14 },
    boar    = { label = 'Boar',    kind = 'pig',     sex = 'm', model = 'a_c_pig_01',     price = 14, sell = 15 },
}
Config.Order = { 'hen', 'rooster', 'cow', 'bull', 'ewe', 'ram', 'sow', 'boar' }

-- livestock dealers: at these butchers, K
Config.Dealers = {
    { name = 'Valentine',  at = vector3(-339.0141, 767.6358, 115.5645) },
    { name = 'Rhodes',     at = vector3(1297.578, -1277.589, 74.88102) },
    { name = 'Blackwater', at = vector3(-754.0, -1285.158, 43.03) },
    { name = 'Strawberry', at = vector3(-1753.143, -392.4201, 155.2578) },
}
Config.DealerReach = 3.0
-- butchers that buy grown animals you lead to them (all of them)
Config.Butchers = {
    vector3(-339.0141, 767.6358, 115.5645), vector3(-1753.143, -392.4201, 155.2578), vector3(-754.0, -1285.158, 43.03),
    vector3(2934.51, 1301.159, 43.48365), vector3(2991.844, 572.0218, 43.36182), vector3(1297.578, -1277.589, 74.88102),
    vector3(-3691.438, -2623.152, -14.75121), vector3(-5510.371, -2947.005, -1.894515), vector3(-1435.61, -2330.28, 43.66),
    vector3(2819.54, -1331.21, 45.00),
}
Config.SellReach = 15.0          -- the animal and you this close to a butcher

Config.MaxPerPlayer = 20         -- animals one character can own
Config.MaxFollowing = 6          -- led at once
Config.WanderRadius = 6.0        -- how far a wandering animal roams from where it was let go
Config.GrowHours = 48            -- real hours for a young one to grow up
Config.Breed = { everyMinutes = 60, chance = 0.12, reach = 25.0 }    -- per kind, per owner, while fed and watered

-- troughs (settlement pieces) keep animals within `reach` fed / watered for `hours`
Config.Troughs = {
    feed  = { piece = 'feedtrough',  models = { 'p_feedtrough01x', 'p_feedtroughsml01x' }, hours = 24, need = 4,
              items = { 'corn', 'wheat', 'carrots', 'potato' }, text = 'Fill the feed trough (4 corn, wheat, carrots or potatoes)' },
    water = { piece = 'watertrough', models = { 'p_watertrough01x', 'p_watertrough02x' }, hours = 24, text = 'Fill the water trough (one pour from a full water jug)' },
}
Config.TroughReach = 30.0
Config.FullCan, Config.EmptyCan, Config.CanUses = 'wateringcan', 'wateringcan_empty', 4   -- the farming water jug

Config.Stream = 110.0            -- animals are drawn this close
Config.Rope = true               -- a lead rope to animals that follow (switch off if it misbehaves)

-- what slaughtering a grown animal gives (a young one gives half, at least 1 of each)
Config.Slaughter = {
    chicken = { { item = 'bird',       label = 'bird meat',  from = 1, to = 2 }, { item = 'chickenf', label = 'feathers', from = 2, to = 4 } },
    cow     = { { item = 'beef',       label = 'beef',       from = 4, to = 6 }, { item = 'Big_Leather', label = 'big leather', from = 1, to = 1 } },
    sheep   = { { item = 'Mutton',     label = 'mutton',     from = 3, to = 4 }, { item = 'wool', label = 'wool', from = 2, to = 3 } },
    pig     = { { item = 'pork',       label = 'pork',       from = 3, to = 5 }, { item = 'porkfat', label = 'pig fat', from = 1, to = 2 } },
}

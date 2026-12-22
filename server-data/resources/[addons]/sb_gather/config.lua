Config = {}

Config.Kinds = {
    tree = { tool = 'hatchet', prop = 'p_axe02x', verb = 'Chop', busy = 'Chopping', reach = 1.15, apart = 1.0,
        done = 'This tree has nothing left to give for now.', hint = 'Walk up to a tree' },
    rock = { tool = 'pickaxe', prop = 'p_pickaxe01x', verb = 'Mine', busy = 'Mining', reach = 1.15, apart = 3.0,
        done = 'This rock has nothing left to give for now.', hint = 'Walk up to a rock' },
}
Config.Strikes = { 4, 6, 8 }        -- strikes for a small, normal and big one. A clean strike counts double
Config.RestMinutes = 30             -- before the same tree or spot of rock can be worked again
Config.ToolLife = 100               -- trees or rocks before the tool breaks
Config.Sound = 0.35                 -- 0 = no sound, 1 = loud

-- floating specks on the trees or rocks that can be worked, while the tool is in hand
Config.Specks = {
    distance = 28.0,                -- how near you must be
    most = 12,                      -- at most this many at once, the nearest ones
    size = 1.6,
    effects = {                     -- the first one the game knows is used
        { 'scr_net_fire_smoke', 'scr_mp_collect_pickup_highlight' },
        { 'scr_net_fire_smoke', 'scr_mp_item_pickup_highlight' },
        { 'core', 'ent_amb_insect_firefly_swarm' },
    },
}

Config.Debug = true                 -- true: writes to the player's own game log what it sees when it recognises nothing

-- What each kind gives. always: from-to for a normal sized one; extra: chance in 100, from-to
Config.SizeFactor = { 0.6, 1.0, 1.4 }
Config.Yields = {
    soft = { always = { { 'wood', 11, 15 } }, extra = { { 'hwood', 35, 2, 4 }, { 'sap', 18, 1, 2 }, { 'fibers', 30, 2, 5 }, { 'pulp', 20, 1, 3 }, { 'honey', 6, 1, 2 } } },
    hard = { always = { { 'hwood', 8, 11 }, { 'wood', 3, 5 } }, extra = { { 'honey', 10, 1, 2 }, { 'fibers', 25, 2, 4 }, { 'rubber', 8, 1, 4 }, { 'pulp', 15, 1, 3 } } },
    palm = { always = { { 'fibers', 6, 10 }, { 'wood', 4, 7 } }, extra = { { 'rubber', 25, 1, 4 }, { 'pulp', 20, 1, 3 } } },
    mountain = { always = { { 'rock', 7, 10 }, { 'iron', 6, 10 } }, extra = { { 'coal', 45, 2, 5 }, { 'copper', 20, 2, 4 }, { 'nitrite', 12, 1, 3 }, { 'gold_nugget', 2, 1, 1 } } },
    lowland = { always = { { 'rock', 9, 13 }, { 'iron', 4, 7 } }, extra = { { 'clay', 40, 2, 5 }, { 'coal', 25, 1, 4 }, { 'copper', 15, 1, 4 }, { 'salt', 15, 1, 3 }, { 'gold_nugget', 1, 1, 1 } } },
    desert = { always = { { 'rock', 8, 12 }, { 'iron', 4, 7 } }, extra = { { 'copper', 45, 2, 6 }, { 'salt', 30, 1, 4 }, { 'clay', 25, 1, 4 }, { 'nitrite', 15, 1, 3 }, { 'gold_nugget', 2, 1, 1 } } },
}
-- finds that are worth real money: chance in 100 on ordinary rock, and in a rich spot
Config.Rare = {
    tree = { { 'treasure_map', 0.4, 3 } },
    rock = { { 'treasure_map', 0.6, 4 }, { 'quartz', 4, 25 }, { 'emerald', 0.1, 2 }, { 'ruby', 0.05, 1 }, { 'diamond', 0.07, 1.5 } },
}
-- rich spots: hidden, all over the map, never marked. Up close the tree or rock itself gives a small hint.
-- The map is cut into squares of `cell` metres; one in `one` of them hides a spot of `radius` metres somewhere inside.
-- After `jobs` trees or rocks it is worked out. Every `Config.RichHours` real hours they all move.
Config.RichHours = 8
Config.Rich = {
    tree = { cell = 120, one = 9, radius = 45, jobs = 15, amount = 1.75, extra = 2.0, hint = 'The grain on this one looks unusually fine.', dry = 'The good timber here is gone.' },
    rock = { cell = 120, one = 6, radius = 45, jobs = 12, amount = 1.25, extra = 1.5, hint = 'Something glints in the stone.', dry = 'This vein is worked out.' },
}
Config.Labels = { treasure_map = 'Treasure Map', quartz = 'Quartz', emerald = 'Emerald', ruby = 'Ruby', diamond = 'Diamond', wood = 'Soft Wood', hwood = 'Hard Wood', sap = 'Sap', fibers = 'Fibers', pulp = 'Pulp', honey = 'Honey', rubber = 'Rubber', rock = 'Rock', iron = 'Iron',
    coal = 'Coal', copper = 'Copper', nitrite = 'Nitrite', clay = 'Clay', salt = 'Salt', gold_nugget = 'Gold Nugget' }

-- no chopping or mining in these towns
Config.Towns = {
    tree = { 'Annesburg', 'Armadillo', 'Blackwater', 'Lagras', 'Rhodes', 'StDenis', 'Strawberry', 'Tumbleweed', 'Valentine', 'Vanhorn' },
    rock = { 'Armadillo', 'Blackwater', 'Lagras', 'Rhodes', 'StDenis', 'Strawberry', 'Tumbleweed', 'Valentine', 'Vanhorn' },
}

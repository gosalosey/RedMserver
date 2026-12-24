-- Farming: lay out a garden plot with a hoe, work the soil square by square, plant, water, feed, weed, harvest.
-- No menus. Use the hoe from the satchel to lay out a plot; G does the work at the plot; hold Left Alt at a plant to see how it is doing.
-- All growing is worked out by the server in real time, also while nobody is there.
Config = {}

-- the plot is made of squares of 1 x 1 m; mounded rows run along its length
Config.Plot = {
    tool = 'hoe',               -- lays out plots and works the soil
    min = 1, max = 8,           -- squares on a side
    maxSquares = 120,           -- squares one character may have in all their plots
    maxPlots = 8,               -- plots one character may have
    tillSecs = 6,               -- working one square with the hoe
    reach = 1.6,                -- how close to a square you work it
    stream = 120.0,             -- plots are shown within this many metres
    steep = 1.0,                -- most height difference across a plot, in metres
    openDays = 7,               -- a plot on open land nobody tends for this long goes back to grass
}

-- water: a full jug waters this many squares (every plant in it). Fill an empty jug standing in a river or lake.
Config.Water = { full = 'wateringcan', empty = 'wateringcan_empty', uses = 8 }
Config.Rain = { rain = true, drizzle = true, shower = true, thunderstorm = true, hurricane = true, sleet = true }

-- fertilizers, used from the satchel standing at a square: food for every plant in it, and extras
Config.Fertilizers = {
    fertilizer        = { food = 50 },
    fertilizersw      = { food = 55 },
    fertilizerpulpsap = { food = 60 },
    fertilizeregg     = { food = 65 },
    fertilizersn      = { food = 65 },
    fertilizersq      = { food = 65 },
    fertilizerpro     = { food = 70 },
    fertilizerwoj     = { food = 70 },
    fertilizersyn     = { food = 80, grow = 10 },       -- grow: the plant jumps this many percent ahead
    fertilizerbless   = { food = 100, health = 30 },    -- health: mends a poorly plant
}

-- how plants live, per real hour
Config.Care = {
    startFood = 35,             -- what freshly worked soil gives a seed
    foodPerHour = 6,
    weedsPerHour = 9,           -- 100 = choked
    healthDry = 8,              -- health lost per hour with no water
    healthWeeds = 4,            -- ... with weeds over 75
    healthHungry = 2,           -- ... with no food
    healthBack = 6,             -- won back per hour with water and few weeds
    thirsty = 25,               -- below this much water a plant grows slower; at 0 it stops
    spoilHours = 10,            -- a ripe crop left this long goes overripe (half the harvest)
    rotHours = 20,              -- ... this long, it dies
    tick = 300,                 -- seconds between the server's rounds
}

-- crops. seed = item planted; item = harvested; hours = real hours seed to ripe with good care; yield = poor..excellent care;
-- per = plants in one square of a row; thirst = hours a full watering lasts; plant = the grown plant model (it rises from the
-- ground as it grows); young = model while half grown; fruit = fruit that swells on the ground beside it;
-- again = it bears again after picking (falls back to this much grown), times = how many pickings
Config.Crops = {
    corn       = { label = 'Corn',        seed = 'cornseed',         item = 'corn',       hours = 4.0, yield = { 2, 5 }, per = 2, thirst = 3.0, plant = 'crp_cornstalks_ab_sim' },
    potato     = { label = 'Potatoes',    seed = 'potatoseed',       item = 'potato',     hours = 3.0, yield = { 3, 7 }, per = 2, thirst = 3.5, plant = 'crp_potato_aa_sim', young = 'crp_potato_sap_aa_sim' },
    carrots    = { label = 'Carrots',     seed = 'Wild_Carrot_Seed', item = 'carrots',    hours = 2.5, yield = { 2, 5 }, per = 3, thirst = 3.0, plant = 'crp_carrots_ba_sim', young = 'crp_carrots_sap_ba_sim' },
    tomato     = { label = 'Tomatoes',    seed = 'tomatoseed',       item = 'tomato',     hours = 3.5, yield = { 3, 6 }, per = 2, thirst = 2.5, plant = 'crp_tomatoes_aa_sim', young = 'crp_tomatoes_sap_aa_sim', picked = 'crp_tomatoes_har_aa_sim', again = .55, times = 3 },
    watermelon = { label = 'Watermelons', seed = 'watermelonseed',   item = 'watermelon', hours = 5.0, yield = { 1, 3 }, per = 1, thirst = 2.5, plant = 'crp_potato_aa_sim', fruit = 'p_watermelon01bx' },
    pumpkin    = { label = 'Pumpkins',    seed = 'pumpkinseed',      item = 'pumpkin',    hours = 5.0, yield = { 1, 2 }, per = 1, thirst = 3.0, plant = 'crp_potato_aa_sim', fruit = 'p_pumpkin_01x' },
    squash     = { label = 'Squash',      seed = 'squashseed',       item = 'squash',     hours = 3.5, yield = { 2, 4 }, per = 1, thirst = 3.0, plant = 'crp_potato_aa_sim', fruit = 'p_squash01x', again = .6, times = 2 },
    lettuce    = { label = 'Lettuce',     seed = 'lettuceseed',      item = 'lettuce',    hours = 2.0, yield = { 1, 2 }, per = 3, thirst = 2.5, plant = 'crp_lettuce_aa_sim' },
    broccoli   = { label = 'Broccoli',    seed = 'broccoliseed',     item = 'broccoli',   hours = 3.0, yield = { 1, 3 }, per = 2, thirst = 3.0, plant = 'crp_broccoli_aa_sim' },
    artichoke  = { label = 'Artichokes',  seed = 'artichokeseed',    item = 'artichoke',  hours = 4.0, yield = { 2, 4 }, per = 2, thirst = 3.5, plant = 'crp_artichoke_aa_sim' },
    wheat      = { label = 'Wheat',       seed = 'wheatseed',        item = 'wheat',      hours = 3.0, yield = { 3, 7 }, per = 4, thirst = 4.0, plant = 'crp_wheat_dry_aa_sim', young = 'crp_wheat_sap_long_aa_sim' },
    sugarcane  = { label = 'Sugarcane',   seed = 'sugarcaneseed',    item = 'sugar',      hours = 4.5, yield = { 2, 4 }, per = 2, thirst = 3.0, plant = 'crp_sugarcane_aa_sim' },
    cotton     = { label = 'Cotton',      seed = 'cottonseed',       item = 'cotton',     hours = 4.5, yield = { 2, 5 }, per = 2, thirst = 4.0, plant = 'crp_cotton_ba_sim', again = .6, times = 2 },
    tobacco    = { label = 'Tobacco',     seed = 'tobaccoseed',      item = 'tobacco',    hours = 4.0, yield = { 2, 4 }, per = 2, thirst = 3.0, plant = 'crp_tobaccoplant_aa_sim' },
}
Config.Sprout = 'crp_seedling_aa_sim'      -- every crop while small
Config.Dead = 'crp_tobaccoburnt_bb_sim'    -- a plant that died
Config.Stages = { { .12, 'Seedling' }, { .35, 'Sprouting' }, { .7, 'Growing' }, { 1.0, 'Nearly ripe' } }
Config.Quality = { { .45, 'Poor' }, { .7, 'Fair' }, { .88, 'Good' }, { 9, 'Excellent' } }
Config.Skill = 'farming'

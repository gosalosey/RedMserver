Config = {}

Config.MaxHorses = 5
Config.MaxWagons = 2

Config.Keys = {
    stable  = 0x760A9C6F,   -- [G] at the stable door
    horse   = 0x24978A28,   -- [H] whistle for your horse
    wagon   = 0xF3830D8E,   -- [J] send for your wagon / send it back when you stand next to it
    cargo   = 0xD8F73058,   -- [U] open the wagon
    -- these four while looking at your horse (hold the right mouse button)
    brush   = 0x63A38F2C,   -- [B]
    feed    = 0x0D55A0F0,   -- [R]
    follow  = 0x620A6C5E,   -- [V] follow me / stay
    card    = 0x43CDA5B0,   -- [Z] how it is doing
    flee    = 0x4216AF06,   -- [F] send it home
}
Config.CardCommand = 'myhorse'       -- /myhorse shows how your horse is doing

---------------------------------------------------------------------------
-- money
---------------------------------------------------------------------------
Config.Trade = {
    share    = 0.60,        -- a horse or wagon is worth this much of its price when traded in
    perLevel = 0.02,        -- and this much more for each bond level
    cash     = 0.75,        -- sold for cash it brings this part of the trade-in value
}
Config.RareCoat = 1.35      -- rare coats cost this much more
Config.VetPrice = 5         -- gets a hurt horse back on its feet at once
Config.MaxAsk   = 5000      -- the most one player can ask another for a horse
Config.FirstHorseKit = { { 'horsebrush', 1 }, { 'consumable_haycube', 3 } }     -- comes free when you buy a horse and own none

---------------------------------------------------------------------------
-- the bond: xp comes from distance travelled together (measured by the server), brushing and feeding
---------------------------------------------------------------------------
Config.Bond = {
    metresPerXp = 50,
    brush = { xp = 15, everyMinutes = 10 },
    feed  = { xp = 10, everyMinutes = 5 },
}
-- xp needed, what it is called, what it brings. native = the game's own bonding level (1-4)
-- cargo = more room, health / stamina / speed / accel / handling = extra ranks
Config.Levels = {
    { xp = 0,    name = 'New Acquaintance', native = 1, perk = 'You have only just met' },
    { xp = 100,  name = 'Warming Up',       native = 1, cargo = 15, perk = 'Carries 15 more items' },
    { xp = 300,  name = 'Curious',          native = 2, rear = true, perk = 'Rears up on command' },
    { xp = 600,  name = 'Familiar',         native = 2, health = 1, stamina = 1, perk = 'More health and stamina' },
    { xp = 1000, name = 'Trusting',         native = 2, cargo = 25, perk = 'Carries 25 more items' },
    { xp = 1500, name = 'Steady',           native = 3, calm = true, perk = 'Stays calm around gunfire' },
    { xp = 2200, name = 'Loyal',            native = 3, speed = 1, accel = 1, perk = 'Faster and quicker off the mark' },
    { xp = 3100, name = 'Devoted',          native = 3, tough = true, perk = 'Recovers in half the time' },
    { xp = 4300, name = 'Inseparable',      native = 4, handling = 1, health = 1, stamina = 1, perk = 'Better handling, health and stamina' },
    { xp = 6000, name = 'Kindred Spirits',  native = 4, speed = 1, accel = 1, cargo = 35, perk = 'Faster still, carries 35 more items' },
}

Config.RestSeconds = 120            -- a horse that went down rests this long (half with a Devoted bond). Horses never die for good.
Config.RefreshMinutes = 10          -- back in the stable this long: fully fed and rested
Config.HorseCargo = 125             -- items a horse carries
Config.WhistleRange = 150.0         -- closer than this it comes running, further away it is brought near you

---------------------------------------------------------------------------
-- things for sale, and what feed does for health and stamina
---------------------------------------------------------------------------
Config.BrushItem = 'horsebrush'
Config.Supplies = {
    { item = 'horsebrush',         price = 2.00, label = 'Horse Brush',  note = 'Never wears out. Brushing builds your bond.' },
    { item = 'consumable_haycube', price = 0.25, label = 'Haycube',      note = 'Plain, filling feed.' },
    { item = 'carrots',            price = 0.40, label = 'Carrot',       note = 'A snack that is good for stamina.' },
    { item = 'apple',              price = 0.40, label = 'Apple',        note = 'A snack that is good for health.' },
    { item = 'horsemeal',          price = 0.90, label = 'Horse Ration', note = 'Proper feed for long rides.' },
    { item = 'sugarcube',          price = 0.30, label = 'Sugar Cube',   note = 'A small treat.' },
}
Config.Feed = {             -- the first one found in the satchel is used, in this order
    { item = 'consumable_haycube', health = 20, stamina = 20 },
    { item = 'horsemeal',          health = 45, stamina = 45 },
    { item = 'carrots',            health = 10, stamina = 30 },
    { item = 'Wild_Carrot',        health = 10, stamina = 25 },
    { item = 'apple',              health = 30, stamina = 10 },
    { item = 'sugarcube',          health = 5,  stamina = 15 },
    { item = 'unique_horse_feed',  health = 45, stamina = 45 },
}

---------------------------------------------------------------------------
-- breeds: name, price, kind, a word about them, where they are sold
---------------------------------------------------------------------------
local V, R, W = 'valentine', 'rhodes', 'wapiti'
Config.Breeds = {
    Donkey               = { 'Donkey', 20, 'Work', 'Small, stubborn and cheap to keep.', { V, R, W } },
    Mule                 = { 'Mule', 30, 'Work', 'Not fast, but it will carry on all day.', { V, R, W } },
    Morgan               = { 'Morgan', 55, 'Riding', 'A compact, honest first horse.', { V, R, W } },
    KentuckySaddle       = { 'Kentucky Saddler', 60, 'Riding', 'Smooth to ride and easy to trust.', { V, R } },
    TennesseeWalker      = { 'Tennessee Walker', 70, 'Riding', 'Known for its easy running walk.', { V, R } },
    AmericanStandardbred = { 'American Standardbred', 110, 'Race', 'Quick off the mark, good on roads.', { V } },
    AmericanPaint        = { 'American Paint', 110, 'Work', 'Strong, sensible and easy on the eye.', { W } },
    Appaloosa            = { 'Appaloosa', 130, 'Work', 'Spotted, tireless and sure-footed.', { W } },
    Shire                = { 'Shire', 120, 'Draft', 'Enormous, gentle and very strong.', { V } },
    Belgian              = { 'Belgian Draft', 120, 'Draft', 'Built to pull and hard to tire out.', { R } },
    SuffolkPunch         = { 'Suffolk Punch', 120, 'Draft', 'A solid farm horse with a kind eye.', { R } },
    Nokota               = { 'Nokota', 135, 'Race', 'Light, fast and from the northern plains.', { W } },
    Mustang              = { 'Mustang', 140, 'Multi-class', 'Wild-born, brave and good at everything.', { W } },
    Criollo              = { 'Criollo', 150, 'Multi-class', 'Hardy and nimble on rough ground.', { W } },
    Breton               = { 'Breton', 150, 'War', 'Short, powerful and steady.', { V } },
    DutchWarmblood       = { 'Dutch Warmblood', 160, 'Work', 'Tall and strong, with speed to spare.', { R } },
    HungarianHalfbred    = { 'Hungarian Halfbred', 160, 'War', 'A cavalry horse: tough and unafraid.', { V } },
    Ardennes             = { 'Ardennes', 170, 'War', 'A heavy war horse, very hard to bring down.', { R } },
    NorfolkRoadster      = { 'Norfolk Roadster', 180, 'Race', 'A trotter made for long roads.', { V, R } },
    Kladruber            = { 'Kladruber', 180, 'Riding', 'A carriage horse of kings.', { V, R } },
    Andalusian           = { 'Andalusian', 190, 'War', 'Proud, healthy and brave.', { R } },
    Thoroughbred         = { 'Thoroughbred', 220, 'Race', 'Born to win races.', { R } },
    MissouriFoxTrotter   = { 'Missouri Fox Trotter', 300, 'Multi-class', 'Fast and tireless: one of the best there is.', { V } },
    Turkoman             = { 'Turkoman', 320, 'Multi-class', 'Golden, fast and tough.', { V } },
    Arabian              = { 'Arabian', 400, 'Superior', 'The finest horse money can buy.', { V, R, W } },
}
-- sold only by the curiosity dealers for Rol (sb_rol): taken off every stable's list (lower case model names)
Config.RolOnly = {
    a_c_horse_arabian_white = true, a_c_horse_arabian_warpedbrindle_pc = true, a_c_horse_nokota_whiteroan = true,
    a_c_horse_turkoman_silver = true, a_c_horse_thoroughbred_brindle = true, a_c_horse_mustang_tigerstripedbay = true,
}
Config.RareCoats = {        -- lower case model names
    a_c_horse_andalusian_perlino = true, a_c_horse_appaloosa_blacksnowflake = true, a_c_horse_arabian_white = true, a_c_horse_arabian_warpedbrindle_pc = true,
    a_c_horse_criollo_marblesabino = true, a_c_horse_kladruber_silver = true, a_c_horse_mustang_tigerstripedbay = true, a_c_horse_mustang_goldendun = true,
    a_c_horse_nokota_reversedappleroan = true, a_c_horse_norfolkroadster_dappledbuckskin = true, a_c_horse_thoroughbred_brindle = true,
    a_c_horse_tennesseewalker_goldpalomino_pc = true, a_c_horse_turkoman_gold = true, a_c_horse_missourifoxtrotter_silverdapplepinto = true,
    a_c_horse_americanstandardbred_silvertailbuckskin = true, a_c_horse_americanpaint_greyovero = true, a_c_horse_dutchwarmblood_chocolateroan = true,
}

-- wagons: model, name, price, room for items, where
Config.Wagons = {
    { 'cart02',         'Hand Cart',          23,  150, { V, R, W } },
    { 'cart05',         'Small Cart',         28,  175, { V, R, W } },
    { 'cart01',         'Farm Cart',          30,  200, { V, R, W } },
    { 'cart03',         'Long Cart',          40,  225, { V, R, W } },
    { 'huntercart01',   'Hunting Wagon',      50,  300, { V, R, W } },
    { 'cart06',         'Market Cart',        55,  250, { V, R } },
    { 'wagon03x',       'Work Wagon',         65,  325, { V, R } },
    { 'stagecoach001x', 'Stagecoach',         80,  200, { V } },
    { 'wagon02x',       'Large Wagon',        100, 400, { V, R, W } },
    { 'chuckwagon000x', 'Chuck Wagon',        105, 400, { R } },
    { 'supplywagon',    'Supply Wagon',       105, 450, { V, R } },
    { 'chuckwagon002x', 'Large Chuck Wagon',  110, 450, { V, W } },
    { 'coach2',         'Passenger Coach',    120, 200, { V } },
    { 'stagecoach003x', 'Express Stagecoach', 250, 300, { R } },
}

---------------------------------------------------------------------------
-- the stables (the spots of vorp_stables). horse / wagon: where it stands while you look at it
-- (x, y, z, heading); look / wagonLook: the side you look from. These are only used when there is no open ground near:
-- normally it is shown outside, on a spot the script finds by itself. To choose that spot: show = { x, y, z }
---------------------------------------------------------------------------
Config.NpcModel = 'u_m_m_bwmstablehand_01'
Config.BlipSprite = 1938782895
Config.Stables = {
    { key = V, name = 'Valentine Stable', door = { -365.87, 789.51, 116.17 }, npc = { -365.15, 792.68, 115.18, 178.47 },
        horse = { -366.07, 781.81, 115.14, 5.97 }, look = { -367.93, 783.02 }, wagon = { -370.11, 786.99, 115.16, 274.18 }, wagonLook = { -363.58, 792.11 } },
    { key = R, name = 'Rhodes Stable', door = { 1432.97, -1295.39, 76.82 }, npc = { 1434.64, -1294.89, 76.82, 105.08 },
        horse = { 1431.56, -1288.21, 76.82, 87.28 }, look = { 1431.58, -1292.27 }, wagon = { 1414.53, -1294.22, 77.95, 285.53 }, wagonLook = { 1416.70, -1301.12 } },
    { key = W, name = 'Wapiti Stable', door = { 482.06, 2215.17, 247.16 }, npc = { 480.43, 2213.17, 245.90, -44.71 },
        horse = { 485.49, 2209.00, 245.70, -27.54 }, look = { 483.39, 2211.93 }, wagon = { 489.04, 2212.90, 246.95, -67.0 }, wagonLook = { 483.36, 2219.16 } },
    -- these four were closed at first (open = false closes one again): they sell what the stable in `like` sells
    { key = 'saintdenis', like = R, open = true, name = 'Saint Denis Stable', door = { 2510.58, -1456.83, 46.31 }, npc = { 2512.35, -1456.89, 45.20, 91.68 },
        horse = { 2508.59, -1449.96, 45.50, 90.09 }, look = { 2506.81, -1452.29 }, wagon = { 2503.47, -1441.89, 46.31, 0.24 }, wagonLook = { 2506.43, -1437.70 } },
    { key = 'strawberry', like = W, open = true, name = 'Strawberry Stable', show = { -1794.69, -563.37, 155.98 }, door = { -1816.81, -561.99, 156.07 }, npc = { -1818.45, -564.83, 155.06, 347.22 },
        horse = { -1820.26, -555.84, 155.16, 163.01 }, look = { -1819.51, -558.70 }, wagon = { -1821.46, -561.41, 155.06, 256.24 }, wagonLook = { -1816.37, -560.20 } },
    { key = 'blackwater', like = V, open = true, name = 'Blackwater Stable', door = { -876.57, -1365.10, 43.53 }, npc = { -878.35, -1364.81, 42.53, 266.28 },
        horse = { -864.25, -1361.80, 42.70, 177.48 }, look = { -862.62, -1362.93 }, wagon = { -872.58, -1366.57, 42.53, 270.35 }, wagonLook = { -869.79, -1361.10 } },
    { key = 'tumbleweed', like = W, open = true, name = 'Tumbleweed Stable', door = { -5514.24, -3041.81, -2.39 }, npc = { -5515.07, -3039.51, -3.39, 179.88 },
        horse = { -5519.47, -3039.32, -3.31, 181.62 }, look = { -5517.65, -3041.11 }, wagon = { -5520.65, -3044.30, -3.39, 270.83 }, wagonLook = { -5514.19, -3040.63 } },
}

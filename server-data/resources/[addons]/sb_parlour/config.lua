Config = {}
Config.Debug = true                      -- writes to the player's own game log what it found and how the hand fitted

-- money: the server alone decides about all of it
Config.Tip = { every = { 50, 100 }, from = 0.15, to = 0.75, listener = 0.25, perHour = 10 }   -- seconds between tips; extra per player listening; most per hour
Config.Awake = 75                        -- seconds without touching a key before the tips stop
Config.MaxBet = 10                       -- dollars
Config.WinPerHour = 15                   -- the house pays out this much profit an hour to one player, then only free games

Config.Reach = 28.0                      -- how far from the middle of a saloon still counts
Config.Saloons = {
    smithfield = { label = "Smithfield's Saloon",  at = vector3(-308.4, 803.5, 118.0) },
    keane      = { label = "Keane's Saloon",       at = vector3(-241.6, 769.9, 117.1) },
    rhodes     = { label = 'Rhodes Parlour House', at = vector3(1342.4, -1374.6, 79.5) },
    bastille   = { label = 'La Bastille',          at = vector3(2634.0, -1227.1, 52.4) },
    doyles     = { label = "Doyle's Tavern",       at = vector3(2798.8, -1169.1, 46.9) },
    blackwater = { label = 'Blackwater Saloon',    at = vector3(-818.0, -1318.0, 42.7) },
    vanhorn    = { label = 'Old Light Saloon',     at = vector3(2946.4, 523.4, 44.4) },
    armadillo  = { label = 'Armadillo Saloon',     at = vector3(-3702.7, -2593.3, -14.3) },
    tumbleweed = { label = 'Tumbleweed Saloon',    at = vector3(-5512.3, -2912.5, -2.7) },
}

-- pianos: any of these, anywhere on the map (tips only in the saloons)
Config.Pianos  = { 'p_piano02x', 'p_piano03x', 'p_nbmpiano01x', 'p_nbxpiano01x', 'p_gen_piano01x_tc01', 'sha_man_piano01', 'sha_man_piano02' }
Config.Benches = { 'p_benchpiano02x', 'p_gen_benchpiano01x_tc01', 'p_pianochair01x' }
Config.Seats = {                         -- places known to the inch
    vector4(-312.30, 799.01, 118.46, 102.37),
    vector4(1346.79, -1371.09, 79.95, 351.35),
}
Config.Hear = 28.0                       -- metres a piano carries
Config.Volume = 0.55
Config.Tunes = {                         -- the notes are in html/piano.js, in this order
    { name = 'Oh! Susanna' }, { name = 'Camptown Races' }, { name = 'Clementine' }, { name = 'Red River Valley' }, { name = 'F\195\188r Elise' },
}

-- the knife game: any table in a saloon (furniture.lua); SpareChair is used where no chair stands
Config.SpareChair = 'p_chair02x'
Config.CardTables = {                    -- poker and blackjack keep their chairs
    vector3(-304.54, 801.14, 117.98), vector3(-813.21, -1316.55, 42.68), vector3(2630.74, -1226.25, 52.38), vector3(-5510.39, -2913.76, 0.64),
    vector3(1340.45, -1371.79, 83.29), vector3(-813.39, -1324.18, 47.0), vector3(2937.87, 520.10, 44.35),
}
Config.Knife = 'w_melee_knife01'
Config.Cuts = 3                          -- this many and you are out
Config.CutHealth = 8                     -- health a cut costs; it can never kill you
Config.Levels = {                        -- stabs to win, the beat of the first and of the last one (ms), profit on the bet
    { name = 'Easy',   stabs = 16, from = 1250, to = 850, pays = 0.25 },
    { name = 'Steady', stabs = 24, from = 1050, to = 680, pays = 0.50 },
    { name = 'Crazy',  stabs = 34, from = 850,  to = 520, pays = 1.00 },
}

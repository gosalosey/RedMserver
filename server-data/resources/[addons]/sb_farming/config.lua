-- Farming (from Wasteland Core's farm plots, rewritten for RedM).
-- Buy a garden plot (small, medium, large) and place it: a see-through copy follows where you look.
-- Hold your look on the plot and press G to open it: every spot, what grows there, how far along,
-- the plot's water, and buttons to plant, water, harvest, pull up and pick the plot up.
-- Plants only grow while the plot has water; a full water jug or rain waters it.
Config = {}

Config.TickSeconds = 60          -- how often plants grow and water is used (real seconds)
Config.Stream = 150.0            -- plots are shown this close (metres)
Config.MaxPlots = 8              -- plots one character may have placed
Config.MaxWater = 180            -- a plot holds at most this much water (minutes of growing)
Config.SeedBack = 0.6            -- chance a harvest also gives 1 - 2 seeds back
Config.Reach = 3.0               -- G opens a plot this close
Config.Water = { full = 'wateringcan', empty = 'wateringcan_empty', uses = 8 }   -- a full jug pours 8 times
Config.Rain = { rain = true, drizzle = true, shower = true, thunderstorm = true, hurricane = true, sleet = true }   -- weathersync weather that waters plots

-- size: spots per side (a spot is a 1 m mounded bed); pour: minutes of water one pour of the jug gives the whole plot
Config.Plots = {
    small  = { label = 'Small Garden Plot',  item = 'garden_plot_small',  size = 2, pour = 90 },
    medium = { label = 'Medium Garden Plot', item = 'garden_plot_medium', size = 3, pour = 60 },
    large  = { label = 'Large Garden Plot',  item = 'garden_plot_large',  size = 4, pour = 40 },
}
Config.Row = { dry = 'sbst_farmrow%d', wet = 'sbst_farmrow%d_wet' }   -- one hilled row the length of the plot (darker when the plot has water)
Config.Ground = { dry = 'sbst_gardensoil', wet = 'sbst_gardensoil_wet' }   -- the worked ground inside the fence
Config.Fence = { section = 'sbst_gardenfence', post = 'sbst_gardenpost', gap = 1.0 }   -- knee-high picket fence, this far outside the beds

-- Stages by growth: sprout (to 25%), young (to 60%), grown (to 100%), ripe
Config.Sprout = 'crp_seedling_aa_sim'

-- crops: seed item, produce item, yield { min, max }, minutes of watered growing until ripe,
-- plant = the grown model, young = model while young (else the grown one shows, lower in the bed),
-- fruit = a fruit that swells beside the plant, alts = narrower models used when the plant would not fit inside the fence
Config.Crops = {
    lettuce    = { label = 'Lettuce',     seed = 'lettuceseed',      produce = 'lettuce',    minutes = 25, yield = { 1, 3 }, plant = 'crp_lettuce_aa_sim' },
    carrots    = { label = 'Carrots',     seed = 'Wild_Carrot_Seed', produce = 'carrots',    minutes = 35, yield = { 3, 6 }, plant = 'crp_carrots_ba_sim', young = 'crp_carrots_sap_ba_sim' },
    tomato     = { label = 'Tomatoes',    seed = 'tomatoseed',       produce = 'tomato',     minutes = 40, yield = { 3, 6 }, plant = 'crp_tomatoes_aa_sim', young = 'crp_tomatoes_sap_aa_sim' },
    broccoli   = { label = 'Broccoli',    seed = 'broccoliseed',     produce = 'broccoli',   minutes = 40, yield = { 1, 3 }, plant = 'crp_broccoli_aa_sim' },
    wheat      = { label = 'Wheat',       seed = 'wheatseed',        produce = 'wheat',      minutes = 45, yield = { 3, 7 }, plant = 'crp_wheat_dry_aa_sim', young = 'crp_wheat_sap_long_aa_sim' },
    artichoke  = { label = 'Artichokes',  seed = 'artichokeseed',    produce = 'artichoke',  minutes = 45, yield = { 2, 4 }, plant = 'crp_artichoke_aa_sim' },
    squash     = { label = 'Squash',      seed = 'squashseed',       produce = 'squash',     minutes = 45, yield = { 2, 4 }, plant = 'crp_potato_aa_sim', fruit = 'p_squash01x' },
    corn       = { label = 'Corn',        seed = 'cornseed',         produce = 'corn',       minutes = 50, yield = { 2, 4 }, plant = 'crp_cornstalks_ab_sim', alts = { 'crp_cornstalks_cd', 'crp_cornstalks_aa_sim', 'crp_cornstalks_ba_sim', 'crp_cornstalks_ca_sim' } },
    potato     = { label = 'Potatoes',    seed = 'potatoseed',       produce = 'potato',     minutes = 50, yield = { 3, 6 }, plant = 'crp_potato_aa_sim', young = 'crp_potato_sap_aa_sim' },
    tobacco    = { label = 'Tobacco',     seed = 'tobaccoseed',      produce = 'tobacco',    minutes = 55, yield = { 2, 4 }, plant = 'crp_tobaccoplant_aa_sim', alts = { 'crp_tobaccoplant_cb', 'crp_tobaccoplant_cc', 'crp_tobaccoplant_ab_sim' } },
    sugarcane  = { label = 'Sugarcane',   seed = 'sugarcaneseed',    produce = 'sugar',      minutes = 60, yield = { 2, 4 }, plant = 'crp_sugarcane_aa_sim', alts = { 'crp_sugarcane_ae_p', 'crp_sugarcane_af_p', 'crp_sugarcane_ab_sim' } },
    cotton     = { label = 'Cotton',      seed = 'cottonseed',       produce = 'cotton',     minutes = 60, yield = { 2, 5 }, plant = 'crp_cotton_ba_sim', alts = { 'crp_cotton_plant_af_p', 'crp_cotton_bb_sim' } },
    watermelon = { label = 'Watermelon',  seed = 'watermelonseed',   produce = 'watermelon', minutes = 75, yield = { 1, 2 }, plant = 'crp_potato_aa_sim', fruit = 'p_watermelon01bx' },
    pumpkin    = { label = 'Pumpkin',     seed = 'pumpkinseed',      produce = 'pumpkin',    minutes = 80, yield = { 1, 2 }, plant = 'crp_potato_aa_sim', fruit = 'p_pumpkin_01x' },
}
Config.Skill = 'farming'

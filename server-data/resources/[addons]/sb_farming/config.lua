-- Farming: plant seeds on your claim, keep them watered, harvest. No menus: use a seed from the satchel, G at a plant.
Config = {}
Config.MaxPerClaim = 30
Config.Spacing     = 1.1      -- metres between plants
Config.WetMinutes  = 20       -- one watering keeps a plant growing this long
Config.TendReach   = 1.6
Config.Stream      = 90.0     -- plants are shown within this many metres
Config.RotHours    = 48       -- a ripe crop left this long rots away

-- seed item -> crop. grow = minutes of watered growing. young / ripe = the game's own plant models
Config.Crops = {
    potatoseed       = { label = 'Potatoes',  item = 'potato',  from = 3, to = 5, grow = 30, young = 'crp_potato_sap_aa_sim',  ripe = 'crp_potato_aa_sim' },
    Wild_Carrot_Seed = { label = 'Carrots',   item = 'carrots', from = 3, to = 5, grow = 25, young = 'crp_carrots_sap_ba_sim', ripe = 'crp_carrots_ba_sim' },
    cornseed         = { label = 'Corn',      item = 'corn',    from = 3, to = 6, grow = 35, young = 'crp_carrots_sap_ba_sim', ripe = 'crp_cornstalks_ab_sim' },
    sugarcaneseed    = { label = 'Sugarcane', item = 'sugar',   from = 2, to = 4, grow = 40, young = 'crp_carrots_sap_ba_sim', ripe = 'crp_sugarcane_aa_sim' },
}
Config.FullCan, Config.EmptyCan = 'wateringcan', 'wateringcan_empty'
Config.CanUses = 4            -- a full jug waters this many plants

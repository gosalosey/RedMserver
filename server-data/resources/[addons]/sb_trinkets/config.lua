Config = {}

-- Lost trinkets: a handful hidden around the territory each day (no blips). The first to find one keeps it.
-- They all move every 24 hours. Take them to the travelling peddler, who wanders from town to town.
Config.PerDay   = 15           -- trinkets hidden each day
Config.Reach    = 1.6          -- how close you must be to pick one up
Config.SeeFrom  = 120.0        -- the server tells a player about trinkets this close (no farther: no map cheating)
Config.Glint    = true         -- a faint glint marks a trinket in the grass

-- trinkets: item, label, world prop, rarity weight, trade value at the peddler
Config.Trinkets = {
    { item = 'trinket_card',      label = "Gambler's Lucky Card",  prop = 'p_cards01x',            weight = 20, value = 1 },
    { item = 'trinket_letter',    label = 'Faded Love Letter',     prop = 'p_cs_letterfolded_old', weight = 18, value = 1 },
    { item = 'trinket_arrowhead', label = 'Obsidian Arrowhead',    prop = 'p_ancientarrowhead01x', weight = 16, value = 1 },
    { item = 'trinket_dice',      label = 'Loaded Bone Dice',      prop = 'p_dice01x',             weight = 14, value = 2 },
    { item = 'trinket_toyhorse',  label = 'Carved Wooden Charm',   prop = 'p_cs_toyhorse',         weight = 12, value = 2 },
    { item = 'trinket_compass',   label = 'Brass Trade Token',     prop = 'p_coin02x',             weight = 12, value = 2 },
    { item = 'trinket_medal',     label = 'Tarnished War Medal',   prop = 'p_cs_warmedal01x',      weight = 9,  value = 3 },
    { item = 'trinket_dollar',    label = 'Old Silver Dollar',     prop = 'p_coin01x',             weight = 8,  value = 3 },
    { item = 'trinket_watch',     label = 'Engraved Pocket Watch', prop = 'p_cs_micahswatch',      weight = 6,  value = 4 },
    { item = 'trinket_ring',      label = 'Lost Wedding Ring',     prop = 'p_coin02x',             weight = 4,  value = 5 },
    { item = 'trinket_doubloon',  label = 'Spanish Gold Doubloon', prop = 'p_cs_warcoin01x',       weight = 2,  value = 8 },
}

-- custom pieces the peddler trades for (found nowhere else). cost = trade credit; gold = what he pays to buy one back
Config.Curios = {
    { item = 'curio_horseshoe',   label = "Copper Creek Founder's Coin",       cost = 4,  gold = 2 },
    { item = 'curio_spurs',       label = "Silver Rider's Chain",              cost = 5,  gold = 2 },
    { item = 'curio_musicbox',    label = 'Saint Denis Music Box',             cost = 6,  gold = 3 },
    { item = 'curio_snakebrooch', label = 'Emerald Rattlesnake Pendant',       cost = 7,  gold = 3 },
    { item = 'curio_bolo',        label = 'Amethyst Jewel Case',               cost = 8,  gold = 4 },
    { item = 'curio_signet',      label = "Outlaw King's Ruby Signet",         cost = 9,  gold = 4 },
    { item = 'curio_flask',       label = "Prospector's Diamond Ring",         cost = 10, gold = 5 },
    { item = 'curio_buckle',      label = 'Legend of the West Gold Piece',     cost = 12, gold = 6 },
    { item = 'curio_lanternpin',  label = 'Ghost Train Diamond',               cost = 14, gold = 7 },
    { item = 'curio_sundial',     label = 'Golden Pocket Watch of Copper Creek', cost = 16, gold = 8 },
}

-- the travelling peddler: moves every few hours; word gets around where he is
Config.Peddler = { model = 'mp_u_m_m_tvlfence_01', reach = 2.2, hours = 3 }
Config.PeddlerSpots = {
    { name = 'Valentine',       at = vector4(-269.5, 806.4, 119.2, 270.0) },
    { name = 'Strawberry',      at = vector4(-1799.4, -357.9, 163.0, 90.0) },
    { name = 'Blackwater',      at = vector4(-764.0, -1260.1, 43.4, 90.0) },
    { name = 'Rhodes',          at = vector4(1356.7, -1302.4, 76.7, 90.0) },
    { name = 'Saint Denis',     at = vector4(2517.3, -1318.4, 47.8, 90.0) },
    { name = 'Annesburg',       at = vector4(2916.0, 1304.7, 43.8, 90.0) },
    { name = 'Van Horn',        at = vector4(2986.4, 569.4, 44.5, 90.0) },
    { name = 'Emerald Station', at = vector4(1522.7, 439.7, 90.6, 90.0) },
    { name = 'Wallace Station', at = vector4(-1290.8, 396.0, 93.4, 90.0) },
    { name = 'Riggs Station',   at = vector4(-1089.7, -580.2, 82.2, 90.0) },
    { name = 'Armadillo',       at = vector4(-3620.0, -2600.7, -14.0, 90.0) },
    { name = 'Tumbleweed',      at = vector4(-5522.9, -2928.4, -2.2, 90.0) },
    { name = 'Benedict Point',  at = vector4(-5222.8, -3478.8, -20.6, 90.0) },
}

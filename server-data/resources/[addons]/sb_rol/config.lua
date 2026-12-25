Config = {}

-- Rol: the blue currency. Hard to earn, cannot be traded, spent only at the curiosity dealers.
Config.DailyCap = 3            -- Rol a character can earn in a day from everyday sources (skill milestones, freight chapters and legendary pelts do not count)

-- what pays Rol (the other scripts call exports.sb_rol:Give)
Config.Earn = {
    rarePelt      = 1,         -- a perfect pelt of a bear, cougar, panther, wolf, alligator, moose, bison or elk
    legendary     = 3,         -- any legendary animal (no daily cap)
    wildHorse     = 1,         -- a wild horse broken in and sold
    skill5        = 2,         -- reaching level 5 in a skill (no daily cap)
    skill10       = 5,         -- reaching level 10 in a skill (no daily cap)
    notorious     = 1,         -- a Notorious bounty brought in alive
    treasure      = 1,         -- a treasure chest, now and then
    treasureChance = 0.20,
    freightChapter = 2,        -- finishing a chapter of The Long Haul (no daily cap)
}
Config.RarePelts = { 'bear', 'cougar', 'panther', 'wolf', 'alligator', 'moose', 'bison', 'elk' }   -- words in the animal's name (not small ones)

-- the dealers: one in each big town (admins can move the nearest with /roldealer)
Config.Dealer = { model = 'cs_exoticcollector', reach = 2.2 }
Config.Dealers = {
    valentine  = { label = 'Valentine',   at = vector4(-261.4, 760.9, 117.2, 180.0) },
    saintdenis = { label = 'Saint Denis', at = vector4(2720.6, -1230.9, 49.4, 120.0) },
    blackwater = { label = 'Blackwater',  at = vector4(-906.9, -1346.4, 43.6, 90.0) },
    rhodes     = { label = 'Rhodes',      at = vector4(1289.4, -1233.9, 80.6, 180.0) },
    strawberry = { label = 'Strawberry',  at = vector4(-1811.1, -373.6, 161.9, 180.0) },
    annesburg  = { label = 'Annesburg',   at = vector4(2920.4, 1376.2, 54.2, 180.0) },
    armadillo  = { label = 'Armadillo',   at = vector4(-3609.0, -2641.6, -12.6, 180.0) },
    tumbleweed = { label = 'Tumbleweed',  at = vector4(-5523.9, -2925.4, -2.2, 90.0) },
    vanhorn    = { label = 'Van Horn',    at = vector4(2985.4, 572.3, 44.5, 90.0) },
}

-- what the dealers sell. Nothing here makes anyone stronger: rare looks, not power.
-- horse: given through sb_stables (these coats are taken off every stable's list, see sb_stables Config.RolOnly)
-- kit:   an item that a special building piece costs (sb_settlement, category Curiosities)
Config.Goods = {
    { id = 'horse_arabian_white',   kind = 'horse', price = 40, label = 'Arabian, White',             model = 'A_C_Horse_Arabian_White',            note = 'The rarest horse in the territory.' },
    { id = 'horse_arabian_brindle', kind = 'horse', price = 35, label = 'Arabian, Warped Brindle',    model = 'A_C_Horse_Arabian_WarpedBrindle_PC', note = 'A striking, one-of-a-kind coat.' },
    { id = 'horse_nokota_white',    kind = 'horse', price = 30, label = 'Nokota, White Roan',         model = 'A_C_Horse_Nokota_WhiteRoan',         note = 'Tough and quick, pale as smoke.' },
    { id = 'horse_turkoman_silver', kind = 'horse', price = 30, label = 'Turkoman, Silver',           model = 'A_C_Horse_Turkoman_Silver',          note = 'Shines like a new coin.' },
    { id = 'horse_thoro_brindle',   kind = 'horse', price = 28, label = 'Thoroughbred, Brindle',      model = 'A_C_Horse_Thoroughbred_Brindle',     note = 'Tiger-striped racer.' },
    { id = 'horse_mustang_tiger',   kind = 'horse', price = 25, label = 'Mustang, Tiger Striped Bay', model = 'A_C_Horse_Mustang_TigerStripedBay',  note = 'Wild blood, striped legs.' },
    { id = 'kit_gorilla',    kind = 'kit', price = 20, label = 'Stuffed Gorilla',        item = 'rol_kit_gorilla',    note = 'A circus curiosity for your parlour.' },
    { id = 'kit_stonehead',  kind = 'kit', price = 15, label = 'Ancient Stone Head',     item = 'rol_kit_stonehead',  note = 'Carved by hands long gone.' },
    { id = 'kit_statue',     kind = 'kit', price = 12, label = 'Marble Statue',          item = 'rol_kit_statue',     note = 'Fit for a Saint Denis mansion.' },
    { id = 'kit_eaglechair', kind = 'kit', price = 10, label = 'Eagle Throne',           item = 'rol_kit_eaglechair', note = 'A carved chair you can sit in.' },
    { id = 'kit_cherub',     kind = 'kit', price = 8,  label = 'Cherub Statue',          item = 'rol_kit_cherub',     note = 'For the garden or the hall.' },
    { id = 'kit_chandelier', kind = 'kit', price = 6,  label = 'Crystal Chandelier',     item = 'rol_kit_chandelier', note = 'Hang it from your ceiling.' },
    { id = 'kit_bearrug',    kind = 'kit', price = 6,  label = 'Black Bear Rug',         item = 'rol_kit_bearrug',    note = 'Warm under the feet.' },
    { id = 'kit_clock',      kind = 'kit', price = 5,  label = 'Grand Station Clock',    item = 'rol_kit_clock',      note = 'Keeps the whole house on time.' },
    { id = 'kit_gatorskull', kind = 'kit', price = 4,  label = 'Alligator Skull',        item = 'rol_kit_gatorskull', note = 'A trophy from the bayou.' },
}

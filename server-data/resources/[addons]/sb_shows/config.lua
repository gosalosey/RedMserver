-- Picture shows and the stage: buy a ticket from the man at the door, walk in, and the show plays for you.
-- Screen spots and sizes come from the game's own theatre scripts (show_movie_magic_lantern).
Config = {}

Config.TicketFor = 30 * 60   -- a ticket lasts 30 minutes, or until you walk out after the show started
Config.FilmEvery = 10 * 60   -- the film on the bill changes every 10 minutes (everyone who buys in that time sees the same one)

-- the game's own short films (cartoons and magic-lantern pictures)
Config.Films = {
    { list = 'PL_TOON_DIRECT_CURRENT_DAMNATION',   name = 'Direct Current Damnation' },
    { list = 'PL_MLAN_GHOST_STORY',                name = 'The Ghost Story' },
    { list = 'PL_TOON_FARMERS_DAUGHTER',           name = "The Farmer's Daughter" },
    { list = 'PL_MLAN_SECRET_OF_MANFLIGHT',        name = 'The Secret of Manflight' },
    { list = 'PL_TOON_MODERN_MEDICINE',            name = 'Modern Medicine' },
    { list = 'PL_MLAN_BEAR',                       name = 'The Bear' },
    { list = 'PL_TOON_WORLDS_STRONGEST_MAN',       name = "The World's Strongest Man" },
    { list = 'PL_MLAN_JOSIAH_BLACKWATER',          name = 'Josiah in Blackwater' },
    { list = 'PL_TOON_SKETCHING_FOR_SWEETHEART',   name = 'Sketching for Sweetheart' },
    { list = 'PL_MLAN_SAVIORS_AND_SAVAGES',        name = 'Saviors and Savages' },
}

-- kind 'film': a picture show. kind 'stage': live dancers on the stage.
-- doors: the public doors, unlocked (only those the door-lock script does not already manage).
-- seller: where the ticket man stands (x, y, z, heading); admins can move him with /showseller standing at the new spot.
-- hall: middle of the room and how far it reaches. screen: the game's screen model and where the picture goes on it.
Config.Houses = {
    {
        id = 'valentine', kind = 'film', name = "J.J. Riggins' Magic Lantern Show", town = 'Valentine', price = 0.50,
        seller = vector4(-356.159, 706.614, 116.965, 303.37), sellerModel = 's_m_m_magiclantern_01',
        hall = vector3(-348.45, 697.24, 118.46), reach = 5.5,
        screen = 'script_rt_val_magiclantern', draw = { 0.5, 0.51, 1.0, 0.76 }, shift = { 0.25, -0.7 },   -- shift = { toward the seats, up } in metres
        projector = vector4(-346.89737, 692.44116, 119.3474, 18.68),
        doors = {},
    },
    {
        id = 'blackwater', kind = 'film', name = 'Imperial Theatre', town = 'Blackwater', price = 0.50,
        seller = vector4(-787.6786, -1360.8623, 43.8722, 177.2614), sellerModel = 's_m_m_magiclantern_01',
        hall = vector3(-777.5, -1362.5, 43.5), reach = 9.0,
        screen = 'script_rt_bla_theater', draw = { 0.5, 0.5, 1.0, 0.69 },
        projector = vector4(-772.29, -1362.65, 45.32, 90.0),
        doors = { 1373799284, 1735175816, 1225606581, 3126765654 },
    },
    {
        id = 'saintdenis_fontana', kind = 'film', name = 'Fontana Theater', town = 'Saint Denis', price = 0.50,
        seller = vector4(2691.0, -1359.6, 48.22, 135.0), sellerModel = 's_m_m_magiclantern_01',
        hall = vector3(2697.2, -1353.5, 49.01), reach = 9.0,
        screen = 'script_rt_val_magiclantern', draw = { 0.5, 0.48, 0.56, 0.49 },
        projector = vector4(2702.49, -1348.78, 49.61, 130.1),
        doors = { 235202295, 1609140927, 1920184275, 2155710627, 2260145482, 2776584870, 3112680954, 3508775458, 3571152033,
                  3806743975, 4071615750, 4223025754, 3445627749, 3704875775, 1075296634, 4015061705 },
    },
    {
        id = 'saintdenis_raleur', kind = 'stage', name = 'Théâtre Râleur', town = 'Saint Denis', price = 1.00,
        seller = vector4(2541.0332, -1281.4014, 49.2680, 41.9285), sellerModel = 's_m_m_magiclantern_01',
        hall = vector3(2546.4, -1299.5, 48.5), reach = 11.0,
        stage = vector4(2546.41, -1303.55, 46.9, 40.0),   -- the stage scene's own origin and turn, from the game's cancan show
        curtain = 's_theatercurtain01x',
        doors = { 212326452, 3763212233, 3992890154, 4214076736, 1070252350, 1377134035, 1457151494, 1688533403 },
    },
}

-- the stage acts (the game's own cancan numbers); they take turns
Config.Acts = {
    { dict = 'script_shows@cancandance@p1', cast = {
        { 'cs_cancan_01', 'cancandance_fem0' }, { 'cs_cancan_02', 'cancandance_fem1' },
        { 'cs_cancan_03', 'cancandance_fem2' }, { 'cs_cancan_04', 'cancandance_fem3' },
        { 'cs_cancanman_01', 'cancandance_male' } } },
    { dict = 'script_shows@cancandance@p2', cast = {
        { 'cs_cancan_01', 'cancandance_p2_fem0' }, { 'cs_cancan_02', 'cancandance_p2_fem1' },
        { 'cs_cancan_03', 'cancandance_p2_fem2' }, { 'cs_cancan_04', 'cancandance_p2_fem3' },
        { 'cs_cancanman_01', 'cancandance_p2_male' } } },
}

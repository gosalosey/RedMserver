---------------------------------------------------------------------------
-- Trading companies: a clerk NPC per company. Talk to them (Config.Keys.talk) to open the company menu.
--
--   id            unique id
--   enabled       false = the company does not exist (no NPC, no blip, no contracts)
--   label         company name
--   location      town id from config/locations.lua (contracts start there)
--   npc           { model, coords = vector4, scenario? }  scenario = idle animation (nil = none)
--   hours         { opens, closes } in game hours, nil = always open (e.g. { 6, 21 }; { 20, 4 } works over midnight)
--   distance      interaction distance (metres)
--   blip          { sprite, label? } or false
--   transports    { wagon = true, boat = true }: which contracts it offers
--   kinds         contract templates offered (ids from config/contracts.lua), nil = every template of its transports
--   vehicleSpawn  vector4 where the company wagon appears. nil = nearest road next to the clerk (found in game)
--   boatSpawn     vector4 ON WATER, next to a pier, where the company boat appears (the cargo is loaded on foot
--                 next to it). Required for boat contracts. Boats are also returned here.
--   boatLoad      OPTIONAL vector3 ON THE PIER next to the boatSpawn: the player loads the boat standing here, on
--                 land (Config.Missions.pierRadius). nil = the player loads standing next to the boat
--                 (Config.Missions.workDistance), which only works if the boat is right against the pier.
--   returnPoint   vector3 where wagons are returned (Config.VehicleReturn.mode = 'company'). nil = next to the clerk
--
-- All points were taken in game with /deliveries_coords.
---------------------------------------------------------------------------
Config.NpcSpawnDistance = 60.0   -- clerks appear when a player is this close (and disappear 15 m further)

Config.Companies = {
    {
        id = 'valentine_freight',
        enabled = true,
        label = 'Valentine Freight & Co.',
        location = 'valentine',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(-190.51, 638.21, 113.35, 54.62), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        hours = nil,
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true },
        kinds = nil,
        vehicleSpawn = vector4(-198.04, 636.95, 113.21, 152.84),
        returnPoint = nil,
    },
    {
        id = 'blackwater_trading',
        enabled = true,
        label = 'Blackwater Trading Company',
        location = 'blackwater',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(-743.31, -1229.3, 43.35, 92.35), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true, boat = true },
        vehicleSpawn = vector4(-748.43, -1217.4, 43.16, 5.9),
        boatSpawn = vector4(-683.86, -1255.2, 40.21, 268.62),     -- Flat Iron Lake
        boatLoad = nil,          -- vector3 on the pier (/deliveries_coords)
    },
    {
        id = 'rhodes_supply',
        enabled = true,
        label = 'Rhodes Supply House',
        location = 'rhodes',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(1411.63, -1319.3, 77.66, 7.42), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true },
        vehicleSpawn = vector4(1401.38, -1311.34, 77.65, 112.02),
    },
    {
        id = 'saintdenis_exchange',
        enabled = true,
        label = 'Saint Denis Commercial Exchange',
        location = 'saintdenis',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(2537.09, -1501.95, 45.97, 359.81), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true, boat = true },
        vehicleSpawn = vector4(2531.98, -1479.58, 45.88, 81.92),
        boatSpawn = vector4(2515.25, -1569.39, 40.22, 201.43),
        boatLoad = vector3(2524.66, -1568.21, 45.96),   -- on the pier
    },
    {
        id = 'annesburg_mining',
        enabled = true,
        label = 'Annesburg Mining Supplies',
        location = 'annesburg',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(2981.18, 1399.01, 44.13, 61.4), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true, boat = true },
        vehicleSpawn = vector4(2969.46, 1404.45, 44.06, 147.16),
        boatSpawn = vector4(3043.47, 1363.52, 40.25, 177.87),
        boatLoad = nil,          -- vector3 on the pier (/deliveries_coords)
    },
    {
        id = 'vanhorn_port',
        enabled = true,
        label = 'Van Horn Trading Post',
        location = 'vanhorn',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(2979.34, 470.07, 48.22, 36.37), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true, boat = true },
        vehicleSpawn = nil,       -- nearest road next to the clerk
        boatSpawn = vector4(3015.37, 477.67, 40.2, 276.16),
        boatLoad = nil,          -- vector3 on the pier (/deliveries_coords)
    },
    {
        id = 'strawberry_store',
        enabled = true,
        label = 'Strawberry General Store',
        location = 'strawberry',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(-1780.1, -440.65, 155.08, 54.19), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true },
        vehicleSpawn = vector4(-1788.59, -440.25, 155.2, 95.7),
    },
    {
        id = 'armadillo_depot',
        enabled = true,
        label = 'Armadillo Freight Depot',
        location = 'armadillo',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(-3712.72, -2571.17, -13.7, 88.24), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true },
        vehicleSpawn = vector4(-3719.04, -2573.3, -13.93, 173.26),
    },
    {
        id = 'tumbleweed_post',
        enabled = true,
        label = 'Tumbleweed Trading Post',
        location = 'tumbleweed',
        npc = { model = 'A_M_M_ValTownfolk_01', coords = vector4(-5546.39, -2931.93, -1.71, 196.58), scenario = 'WORLD_HUMAN_WRITE_NOTEBOOK' },
        distance = 2.5,
        blip = { sprite = 1012165077 },
        transports = { wagon = true },
        vehicleSpawn = vector4(-5544.52, -2938.07, -1.56, 265.76),
    },
}

-- Trains: they go round the map by themselves, stop at random stations, and always stop where somebody has a ticket for.
Config = {}
Config.Key      = 0x59      -- Y
Config.Keyname  = 'Y'
Config.Reach    = 2.6       -- metres from the clerk

Config.Trains   = 4         -- how many run at the same time
Config.Speed    = 20.0      -- metres a second between stations (the game allows up to 30)
Config.Accel    = 0.8
Config.Brake    = 0.9
Config.Gap      = 700.0     -- metres a train keeps from the one in front
Config.StopOdds = 0.65      -- chance that a train stops at a station where nobody has a ticket for
Config.Rhodes   = 0.40      -- chance that a round goes through Rhodes and not through Valentine and Emerald
Config.Wait     = 60        -- seconds at a station
Config.Linger   = 60        -- seconds more when a ticket holder is on the way to the train, or has yet to get off

Config.Fare     = 0.75      -- dollars for a ticket
Config.PerKm    = 0.50      -- and this much more for every kilometre
Config.MaxFare  = 4.00

Config.Model    = -577630801                -- the game's own passenger train
Config.Show     = 380.0                     -- metres from the train at which a player's game brings it out
Config.Hide     = 600.0                     -- and puts it away
Config.Clerk    = 's_m_m_sdticketseller_01'

-- stop = where the engine comes to rest; clerk = where the ticket seller stands (without one there is a timetable board to read)
Config.Stations = {
    { key = 'valentine', name = 'Valentine',            stop = vector3(-158.18, 635.39, 113.52),    clerk = vector4(-172.9, 629.79, 114.03, 228.81) },
    { key = 'heartland', name = 'Heartland Oil Fields', stop = vector3(511.73, 654.95, 115.68) },
    { key = 'emerald',   name = 'Emerald Ranch',        stop = vector3(1529.37, 422.22, 90.36),     clerk = vector4(1525.18, 442.51, 90.68, 270.86) },
    { key = 'rhodes',    name = 'Rhodes',               stop = vector3(1226.74, -1310.03, 76.47),   clerk = vector4(1227.89, -1300.21, 76.91, 135.87), past = 30.0 },
    { key = 'stdenis',   name = 'Saint Denis',          stop = vector3(2732.33, -1445.62, 45.77),   clerk = vector4(2740.0, -1405.69, 46.19, 210.56) },
    { key = 'vanhorn',   name = 'Van Horn',             stop = vector3(2895.65, 645.07, 57.12) },
    { key = 'annesburg', name = 'Annesburg',            stop = vector3(2962.68, 1293.74, 43.91),    clerk = vector4(2941.52, 1286.11, 44.64, 242.69) },
    { key = 'bacchus',   name = 'Bacchus Station',      stop = vector3(572.01, 1713.87, 187.76),    clerk = vector4(582.49, 1681.07, 187.79, 315.88) },
    { key = 'wallace',   name = 'Wallace Station',      stop = vector3(-1319.96, 388.26, 95.49),    clerk = vector4(-1307.86, 395.86, 95.38, 61.95) },
    { key = 'riggs',     name = 'Riggs Station',        stop = vector3(-1090.56, -588.42, 81.37),   clerk = vector4(-1098.82, -575.78, 82.39, 168.87) },
    { key = 'flatneck',  name = 'Flatneck Station',     stop = vector3(-318.58, -339.57, 89.84),    clerk = vector4(-330.78, -354.93, 88.01, 32.59) },
}

-- the points on the line: track, number, setting for the Valentine way, setting for the Rhodes way (from redm-trains and BGS_Trains)
Config.Switches = {
    { at = vector3(-281.13, -319.66, 89.02),   track = -705539859,  n = 2,  V = 1, R = 0 },
    { at = vector3(357.96, 596.37, 115.68),    track = 1499637393,  n = 4,  V = 0, R = 0 },
    { at = vector3(1481.54, 648.33, 92.31),    track = 1499637393,  n = 2,  V = 1, R = 1 },
    { at = vector3(2464.55, -1475.74, 46.15),  track = -760570040,  n = 5,  V = 1, R = 1 },
    { at = vector3(2588.54, -1482.19, 46.05),  track = -705539859,  n = 18, V = 1, R = 1 },
    { at = vector3(2654.03, -1477.15, 45.76),  track = -1242669618, n = 2,  V = 1, R = 1 },
    { at = vector3(2659.79, -435.71, 43.39),   track = -705539859,  n = 13, V = 0, R = 0 },
}

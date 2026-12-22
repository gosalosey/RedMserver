-- Wanted record: crimes stay with your character and slowly fade. Type /record to see yours.
Config = {}
Config.Tiers = {                         -- from this many points: name, store price factor, lawmen come looking
    { 0,   'Clean',           1.00, false },
    { 10,  'Petty Criminal',  1.00, false },
    { 30,  'Known Outlaw',    1.10, false },
    { 60,  'Wanted',          1.25, true },
    { 100, 'Most Wanted',     1.50, true },
}
Config.Max        = 150
Config.FadeMinutes = 15                  -- one point fades for every this many minutes you are online
Config.Points = { civilian = 8, lawman = 15 }
Config.FinePerPoint = 1.50               -- pay it all off at a sheriff's office (K)
Config.OfficeReach  = 3.5

-- lawmen come looking for Wanted outlaws in town
Config.Patrol = { every = 300, chance = 35, town = 150.0, deputies = 2, lingerSeconds = 180,
    models = { 's_m_m_valdeputy_01', 's_m_m_ambientlawrural_01', 's_m_m_tumdeputies_01' } }
Config.Lawmen = { 's_m_m_ambientblwpolice_01', 's_m_m_ambientlawrural_01', 's_m_m_ambientsdpolice_01', 's_m_m_dispatchlawrural_01',
    's_m_m_dispatchleaderpolice_01', 's_m_m_dispatchpolice_01', 's_m_m_marshallsrural_01', 's_m_m_pinlaw_01', 's_m_m_tumdeputies_01', 's_m_m_valdeputy_01' }

-- sheriff's offices (same places as vorp_police)
Config.Offices = {
    { name = 'Valentine',   at = vector3(-278.17, 814.88, 119.28) },
    { name = 'Strawberry',  at = vector3(-1805.13, -355.05, 164.14) },
    { name = 'Blackwater',  at = vector3(-752.53, -1266.1, 43.43) },
    { name = 'Rhodes',      at = vector3(1354.9, -1306.85, 76.94) },
    { name = 'Saint Denis', at = vector3(2510.0, -1318.0, 48.53) },
    { name = 'Tumbleweed',  at = vector3(-5531.39, -2935.31, -1.91) },
    { name = 'Annesburg',   at = vector3(2916.59, 1317.09, 44.35) },
    { name = 'Armadillo',   at = vector3(-3610.4, -2599.16, -13.88) },
}

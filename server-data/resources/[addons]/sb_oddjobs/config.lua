-- Odd jobs: shopkeepers and stablehands pay a little for chores done close by.
Config = {}
Config.Debug = false

Config.AskReach = 3.0      -- metres from the giver to ask for work (J)
Config.Area     = 35.0     -- chores must be done within this many metres of the giver
Config.Apart    = 4.0      -- rings are kept at least this far apart
Config.Near     = 6.0      -- chore rings are put between Near and Far metres from the giver
Config.Far      = 22.0
Config.Snap     = 8.0      -- how far the game may move a ring to reach walkable ground
Config.Ring     = 1.2      -- ring size (metres across is twice this)
Config.Spots    = 4        -- chores in one job
Config.WorkSecs = 10       -- seconds of work at each spot
Config.Pay      = { 1.50, 3.00 }   -- dollars for a finished job, chosen by the server
Config.HourCap  = 18.0     -- most a character can earn from odd jobs in one hour
Config.Rest     = 20       -- seconds between finishing a job and asking for the next

Config.Jobs = {
    store = {
        { label = 'Sweep the floors and porch', verb = 'sweeping', scenario = 'WORLD_HUMAN_BROOM_WORKING' },
        { label = 'Wash the windows',            verb = 'washing',  scenario = 'WORLD_HUMAN_CLEAN_WINDOW' },
        { label = 'Nail down loose boards',      verb = 'hammering', scenario = 'WORLD_HUMAN_HAMMER_WALL' },
    },
    stable = {
        { label = 'Pitch the hay',      verb = 'pitching hay', scenario = 'WORLD_HUMAN_PITCH_HAY_SCOOP' },
        { label = 'Rake the yard',      verb = 'raking',       scenario = 'WORLD_HUMAN_FARMER_RAKE' },
        { label = 'Mend the fence',     verb = 'hammering',    scenario = 'WORLD_HUMAN_HAMMER_KNEEL' },
    },
}

-- where work is offered: the shop counters (vorp_stores) and stablehands (sb_stables)
Config.Givers = {
    { kind = 'store',  name = 'Valentine General Store',  at = vector3(-324.628, 803.9818, 116.88) },
    { kind = 'store',  name = 'Rhodes General Store',     at = vector3(1330.227, -1293.41, 76.021) },
    { kind = 'store',  name = 'Strawberry General Store', at = vector3(-1789.66, -387.918, 159.32) },
    { kind = 'store',  name = 'Blackwater General Store', at = vector3(-784.738, -1321.73, 42.884) },
    { kind = 'store',  name = 'Armadillo General Store',  at = vector3(-3687.34, -2623.53, -13.43) },
    { kind = 'store',  name = 'Tumbleweed General Store', at = vector3(-5485.70, -2938.08, -0.299) },
    { kind = 'store',  name = 'Saint Denis General Store',at = vector3(2824.863, -1319.74, 45.755) },
    { kind = 'store',  name = 'Van Horn General Store',   at = vector3(3025.420, 561.7910, 43.722) },
    { kind = 'stable', name = 'Valentine Stable',   at = vector3(-365.15, 792.68, 116.18) },
    { kind = 'stable', name = 'Rhodes Stable',      at = vector3(1434.64, -1294.89, 77.82) },
    { kind = 'stable', name = 'Wapiti Stable',      at = vector3(480.43, 2213.17, 246.90) },
    { kind = 'stable', name = 'Saint Denis Stable', at = vector3(2512.35, -1456.89, 46.20) },
    { kind = 'stable', name = 'Strawberry Stable',  at = vector3(-1818.45, -564.83, 156.06) },
    { kind = 'stable', name = 'Blackwater Stable',  at = vector3(-878.35, -1364.81, 43.53) },
    { kind = 'stable', name = 'Tumbleweed Stable',  at = vector3(-5515.07, -3039.51, -2.39) },
}

---------------------------------------------------------------------------
-- Random events during a delivery. The server rolls them; the player's client only plays them out.
--
--   enabled     on / off
--   chance      % rolled on every check (Config.Events.checkSeconds) while the vehicle is on the road
--   cooldown    minutes before the same player can get this event again
--   level       career level needed
--   transport   'wagon' | 'boat' | nil (both)
--   minProgress share of the route travelled before it can happen (0-1)
---------------------------------------------------------------------------
Config.Events = {
    enabled = true,
    checkSeconds = 45,            -- how often each delivery rolls for an event
    maxPerContract = 2,           -- events per contract at most
    globalCooldown = 4,           -- minutes between two events for the same player (any kind)
    timeout = 240,                -- seconds an event lasts before it resolves on its own

    ambush = {
        enabled = true, chance = 5, cooldown = 20, level = 3, transport = 'wagon', minProgress = 0.2,
        count = { 2, 4 },         -- bandits (more on risky cargo)
        riskExtra = 2,            -- +1 bandit per this much risk (0-1 scale x 10)
        spawnDistance = 70.0,     -- metres ahead of the wagon
        escapeDistance = 220.0,   -- get this far from the ambush to escape it
        lossIntegrity = 30.0,     -- % of the cargo lost if they win (time out / player down)
        clearBonus = 5,          -- $ for killing every bandit
        models = { 'G_M_M_UniBanditos_01', 'G_M_M_UniDuster_01', 'G_M_M_UniBrontegang_01' },
        weapons = { 'WEAPON_REVOLVER_CATTLEMAN', 'WEAPON_REPEATER_CARBINE', 'WEAPON_RIFLE_VARMINT' },
        accuracy = 30,
    },

    breakdown = {
        enabled = true, chance = 6, cooldown = 15, level = 1, transport = 'wagon', minProgress = 0.1,
        damageBoost = 0.08,       -- +% chance per % of vehicle health lost
        repairSeconds = 12,
        breakWheel = true,        -- a wheel comes off when it breaks down (and goes back on with the repair)
    },

    help = {
        enabled = true, chance = 5, cooldown = 20, level = 1, transport = 'wagon', minProgress = 0.15,
        reward = { 1, 4 },       -- $ for helping
        xp = 15,
        seconds = 8,              -- time helping
        models = { 'A_M_M_ValTownfolk_01', 'A_F_M_ValTownfolk_01' },
        scenario = 'WORLD_HUMAN_SIT_GROUND',
        distance = 45.0,          -- metres ahead of the vehicle
    },

    suspicious = {
        enabled = true, chance = 3, cooldown = 45, level = 5, minProgress = 0.05,
        rewardMult = 1.5,         -- the contract pays this much more if accepted...
        ambushChanceMult = 3.0,   -- ...but ambushes are this much more likely
        lawAlert = { enabled = true, jobs = { 'police', 'sheriff', 'marshal' } },
    },

    leak = {                      -- boats: water gets in, cargo spoils until it is fixed
        enabled = true, chance = 7, cooldown = 15, level = 1, transport = 'boat', minProgress = 0.15,
        drainPerMinute = 6.0,     -- % of integrity lost every minute while leaking
        repairSeconds = 10,
    },
}

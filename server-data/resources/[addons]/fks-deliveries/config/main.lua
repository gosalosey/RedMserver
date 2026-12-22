---------------------------------------------------------------------------
-- fks-deliveries · main settings
-- Every config file lives in config/. Change these, never the client/ or server/ files.
---------------------------------------------------------------------------
Config = {}

-- Language: 'en' | 'zh' | 'hi' | 'es' | 'fr' | 'ar' | 'bn' | 'pt'  (files in locales/; missing keys fall back to English)
Config.Locale = 'en'

-- 'auto' (detects rsg-core / vorp_core) | 'vorp' | 'rsg'   (read by the fks-core bridge)
Config.Framework = 'auto'

-- Prints extra information in the F8 / server console (contract generation, events, validations)
Config.Debug = false

Config.VersionCheck = {
    enabled  = true,
    repo     = 'Fonkas/fks-deliveries', -- GitHub "user/repository"
    branch   = 'main',
    interval = 12,                      -- check again every X hours (0 = only on start)
    coreUrl  = 'https://github.com/Fonkas/fks-core',
}

---------------------------------------------------------------------------
-- Keys (RedM control hashes)
---------------------------------------------------------------------------
Config.Keys = {
    talk = 0x760A9C6F,   -- G   talk to a company clerk
    work = 0xCEFD9220,   -- E   (hold) load / unload / repair / help
}

Config.HoldTime = 1000   -- ms to hold the work key before the action starts

---------------------------------------------------------------------------
-- Map markers on delivery / loading points
---------------------------------------------------------------------------
Config.Markers = {
    enabled = false,              -- ground circle on the zone (the blip and GPS route always show)
    drawDistance = 60.0,          -- metres at which the zone marker is drawn (and the load / unload prompt is checked)
    color = { 242, 193, 78, 120 }, -- r, g, b, alpha
    gpsRoute = true,              -- GPS route to the current objective
    destinationSprite = 978474677, -- blip of the current delivery / loading point / event (sprite hash or name)
    blipScale = 0.3,              -- size of the destination blip
    -- the destination blip and GPS route appear once the player gets on the mission vehicle; on arrival the route
    -- is cleared and the blip moves to the spot where to unload
    vehicleSprite = 'blip_player_coach',  -- blip over the mission wagon ('' = none)
    boatSprite = 'blip_canoe',            -- blip over the mission boat ('' = none)
}

---------------------------------------------------------------------------
-- On-screen checkpoint: icon over the place to go and the live distance under it (wagons and boats).
-- Points at the vehicle (to load / to get back on), then the stop, then the spot where to unload.
--   dict / texture  game texture (lists: github.com/femga/rdr3_discoveries, useful_info_from_rpfs/textures)
---------------------------------------------------------------------------
Config.Checkpoint = {
    enabled = true,
    dict = 'overhead',
    texture = 'overhead_objective',
    size = { 0.018, 0.032 },      -- width, height (screen fraction)
    color = { 242, 193, 78, 230 }, -- r, g, b, alpha
    height = 2.0,                 -- metres above the point
    textScale = 0.3,
    hideWithin = 3.0,             -- hidden when the player is this close
}

---------------------------------------------------------------------------
-- HUD during a delivery (both are fks-core components)
--   tracker = small box at the top: destination, time left, integrity bar
--   sheet   = side card: cargo, stops, active event
---------------------------------------------------------------------------
Config.Hud = {
    tracker = true,
    sheet = false,                -- off: nothing covers the screen while driving (objectives come as notifications)
    sheetPosition = 'right',
}

---------------------------------------------------------------------------
-- Missions: limits and timings (seconds unless said otherwise)
---------------------------------------------------------------------------
Config.Missions = {
    loadSeconds = 8,              -- loading the cargo at the origin
    unloadSeconds = 6,            -- unloading at each stop
    spawnSeconds = 60,            -- time for the company vehicle to appear before the contract is cancelled
    loadRadius = 25.0,            -- vehicle must be this close to the loading point
    workDistance = 8.0,           -- player must be this close to the vehicle to load / unload
    pierRadius = 3.0,             -- boats with a pier point (boatLoad / pier): player must stand this close to it...
    pierBoatDistance = 25.0,      -- ...and the boat must be moored this close to it to load
    abandonDistance = 250.0,      -- player further than this from the vehicle...
    abandonSeconds = 120,         -- ...for this long = contract failed (a warning is shown first)
    failOnDeath = false,          -- dying fails the contract
    disconnectCountsAsFail = false, -- leaving the server counts as a failed delivery in the statistics
    blockDuringGangContract = true, -- fks-gangs: no deliveries while the player has an active gang contract
}

---------------------------------------------------------------------------
-- Cargo as virtual load (default) or as real inventory items
--   physical = true: on loading the player receives the cargo item (Config.Cargo[x].item) and on every stop it
--   is removed. Items must exist in your inventory. Cargo without `item` stays virtual.
---------------------------------------------------------------------------
Config.Physical = {
    enabled = false,
}

---------------------------------------------------------------------------
-- Integrity: how cargo is damaged (the server applies every value)
---------------------------------------------------------------------------
Config.Integrity = {
    -- impacts reported by the vehicle (speed lost in one hit, metres per second)
    minImpact = 4.0,              -- smaller hits are ignored (bumps, small fences)
    severeImpact = 9.0,           -- from here it is a serious accident
    impactDamage = 4.0,           -- % lost on a minImpact hit (scales up to severeImpact)
    severeDamage = 12.0,          -- % lost on a severe hit
    rolloverDamage = 35.0,        -- % lost when the wagon rolls over
    hitCooldown = 2.5,            -- seconds between two penalties
    maxPerMinute = 45.0,          -- most % that can be lost in one minute from hits (protection against repeats)
    vehicleHealthDamage = 0.15,   -- % of cargo lost per point of vehicle health lost (read on the server, 0 = off)
    -- final reward multiplier by integrity: first row whose `min` the integrity reaches
    rewardTable = {
        { min = 95, mult = 1.0 },
        { min = 80, mult = 0.85 },
        { min = 50, mult = 0.6 },
        { min = 20, mult = 0.35 },
        { min = 1,  mult = 0.15 },
    },
    failAt = 0,                   -- integrity at or below this fails the contract
}

---------------------------------------------------------------------------
-- Integrations
---------------------------------------------------------------------------
Config.Integrations = {
    fksStables = true,            -- allow player-owned wagons from fks-stables (only when it is running)
    fksGangs = true,              -- read fks-gangs active contracts (Config.Missions.blockDuringGangContract)
}

---------------------------------------------------------------------------
-- Security
---------------------------------------------------------------------------
Config.Security = {
    rateLimit = 600,              -- ms between two requests of the same kind from a player
    maxSpeed = { wagon = 22.0, boat = 26.0 }, -- m/s: faster than this between server checks = teleport / speed hack
    teleportFails = true,         -- a teleport during a delivery fails it (always logged)
    log = true,                   -- print suspicious actions to the server console
    webhook = '',                 -- Discord webhook URL for suspicious actions ('' = off)
}

---------------------------------------------------------------------------
-- Admin
---------------------------------------------------------------------------
Config.AdminGroups = { 'admin', 'superadmin' }
Config.Admin = {
    commands = true,              -- /deliveries_reset, /deliveries_cancel, /deliveries_market, /deliveries_refresh
    -- /deliveries_coords prints your position (x, y, z, heading) and whether you are in water, ready to paste
    -- into config/locations.lua or config/companies.lua. nil = only when Config.Debug is true.
    coordsCommand = true,
}

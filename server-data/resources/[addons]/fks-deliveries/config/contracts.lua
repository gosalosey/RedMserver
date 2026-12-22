---------------------------------------------------------------------------
-- Contracts: templates the server mixes with towns, goods and market demand to build each company board.
---------------------------------------------------------------------------
Config.Contracts = {
    boardSize = 6,                -- contracts on each company board
    refreshMinutes = 20,          -- the whole board changes every X minutes (and taken contracts are replaced)
    maxPerPlayer = 1,             -- active contracts per character (keep 1)

    roadFactor = 1.35,            -- straight line x this = road distance used for pay and time
    seaFactor = 1.2,              -- the same for boats
    minDistance = 500.0,          -- metres: closer towns are never a destination
    maxDistance = 9000.0,         -- metres (straight line) for a single leg

    -- expected average speed (m/s) used for the time limit, and the extra margin given
    speed = { wagon = 7.5, boat = 7.0 },
    timeMargin = 1.7,
    timeBuffer = 120,             -- seconds always added

    -- Templates. weight = how often it appears (relative)
    --   transport   'wagon' | 'boat'
    --   categories  cargo categories it can use
    --   stops       { min, max } number of deliveries
    --   qty         { min, max } units of cargo (lowered to fit the largest vehicle the player could use)
    --   risk        added risk (0-1)
    --   urgency     0-1: more pay, less time (time limit x deadlineFactor)
    --   level       career level needed
    --   label       nil = translated (contract_<id>)
    templates = {
        standard   = { weight = 40, transport = 'wagon', categories = { 'common' },     stops = { 1, 1 }, qty = { 6, 16 },  risk = 0.0,  urgency = 0.0, level = 1 },
        perishable = { weight = 20, transport = 'wagon', categories = { 'perishable' }, stops = { 1, 1 }, qty = { 6, 14 },  risk = 0.0,  urgency = 0.3, level = 2 },
        fragile    = { weight = 15, transport = 'wagon', categories = { 'fragile' },    stops = { 1, 1 }, qty = { 4, 12 },  risk = 0.05, urgency = 0.0, level = 2 },
        multistop  = { weight = 18, transport = 'wagon', categories = { 'common', 'perishable' }, stops = { 2, 3 }, qty = { 10, 24 }, risk = 0.05, urgency = 0.0, level = 5 },
        urgent     = { weight = 10, transport = 'wagon', categories = { 'common', 'fragile' }, stops = { 1, 1 }, qty = { 4, 10 }, risk = 0.05, urgency = 1.0, deadlineFactor = 0.75, level = 5 },
        valuable   = { weight = 6,  transport = 'wagon', categories = { 'valuable' },   stops = { 1, 1 }, qty = { 3, 8 },   risk = 0.25, urgency = 0.2, level = 10 },
        maritime   = { weight = 25, transport = 'boat',  categories = { 'common', 'perishable', 'fragile' }, stops = { 1, 2 }, qty = { 6, 20 }, risk = 0.05, urgency = 0.0, level = 1 },
        maritime_valuable = { weight = 6, transport = 'boat', categories = { 'valuable' }, stops = { 1, 1 }, qty = { 3, 8 }, risk = 0.25, urgency = 0.2, level = 12 },
    },

    -- Reward formula (all on the server):
    --   base  = km x perKm + cargo value x cargoValue + weight x perWeight
    --   gross = base x (1 + risk x risk) x (1 + urgency x urgency) x (1 + (stops - 1) x perStop) x demand x bonuses
    --   final = gross x integrity multiplier (config/main.lua) - limited by maxPerContract and maxPerHour
    reward = {
        perKm = 2.0,
        cargoValue = 0.04,
        perWeight = 0.01,
        risk = 0.6,
        urgency = 0.45,
        perStop = 0.15,
        min = 3,
        maxPerContract = 30,
        maxPerHour = 75,        -- per character; the rest is not paid (and logged)
        partial = true,           -- pay part of the reward on every intermediate stop
        partialShare = 0.6,       -- share of a stop's value paid at that stop (the rest at the end)
    },

    -- Return / chained contracts: after a delivery the player gets an offer that starts where they are
    chain = {
        enabled = true,
        offerSeconds = 45,        -- time to answer the offer
        bonusPerLink = 0.05,      -- +5% per contract in the chain...
        maxBonus = 0.25,          -- ...up to +25%
        maxLinks = 12,            -- after this many in a row the chain resets (no more bonus)
        noBounce = true,          -- the next contract never goes straight back to the previous origin
    },
}

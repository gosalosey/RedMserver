---------------------------------------------------------------------------
-- Career: experience, levels, titles, unlocks and reputation per town. Saved per character.
---------------------------------------------------------------------------
Config.Progression = {
    maxLevel = 30,
    -- XP needed to reach level L = floor(curve.base x (L - 1) ^ curve.power)
    curve = { base = 120, power = 1.55 },

    xp = {
        base = 25,                -- every completed contract
        perKm = 6,                -- per km of road distance
        perStop = 10,             -- per extra stop
        integrity = 20,           -- x integrity (0-1): careful drivers learn faster
        chain = 5,                -- per link of the chain
        maxPerContract = 400,
    },

    -- reward bonus per level above 1 (0.01 = +1% per level), capped
    levelBonus = 0.01,
    maxLevelBonus = 0.3,

    -- titles: the highest `level` reached is shown (label nil = translated title_<id>)
    titles = {
        { id = 'apprentice', level = 1 },
        { id = 'carrier',    level = 5 },
        { id = 'merchant',   level = 10 },
        { id = 'specialist', level = 20 },
        { id = 'tycoon',     level = 30 },
    },

    -- reputation per town: earned on every stop delivered there, gives a pay bonus on deliveries to that town
    cityRep = {
        enabled = true,
        perStop = 10,
        max = 1000,
        bonus = {                 -- first row whose `rep` you reach
            { rep = 750, bonus = 0.12 },
            { rep = 400, bonus = 0.08 },
            { rep = 150, bonus = 0.04 },
        },
    },
}

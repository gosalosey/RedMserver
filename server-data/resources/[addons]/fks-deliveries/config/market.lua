---------------------------------------------------------------------------
-- Dynamic market: every town wants some goods more than others. Demand multiplies the reward of
-- deliveries to that town. Deliveries lower it; with time it recovers towards the base value.
--
--   demand[town][good] = base multiplier (1.0 = normal; goods not listed = 1.0)
---------------------------------------------------------------------------
Config.Market = {
    enabled = true,
    persist = true,               -- keep current demand across restarts (database)
    min = 0.6,                    -- lowest possible multiplier
    max = 1.7,                    -- highest possible multiplier
    tickMinutes = 15,             -- how often demand changes
    recovery = 0.2,               -- share of the gap to the base value recovered every tick
    drift = 0.06,                 -- random change every tick (+/-)
    perUnit = 0.008,              -- each unit delivered lowers that good's demand in that town by this
    highAt = 1.25,                -- from here it shows as "high demand"

    demand = {
        blackwater = { wood = 1.45, tools = 1.35, materials = 1.2, porcelain = 1.15 },
        valentine  = { medicine = 1.5, industrial = 1.35, cloth = 1.15, bottles = 1.2 },
        strawberry = { tools = 1.3, grain = 1.2, medicine = 1.2 },
        rhodes     = { tools = 1.25, cloth = 1.2, glass = 1.2, documents = 1.15 },
        saintdenis = { meat = 1.45, fruit = 1.35, vegetables = 1.35, grain = 1.2, luxury = 1.3, jewelry = 1.2 },
        annesburg  = { tools = 1.45, materials = 1.4, meat = 1.2, wood = 0.8 },
        emerald    = { tools = 1.2, grain = 0.8, materials = 1.2 },
        armadillo  = { water = 1.6, meat = 1.3, grain = 1.35, vegetables = 1.3, medicine = 1.4 },
        tumbleweed = { water = 1.55, fruit = 1.3, tools = 1.25, gold = 1.2 },
    },
}

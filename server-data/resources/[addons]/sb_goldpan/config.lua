Config = {}

Config.Pan = 'goldpan'              -- the item you need to carry
Config.Prop = 'p_copperpan02x'
Config.Seconds = 5                  -- how long one pan of gravel takes
Config.PanLife = 100                -- pans before it wears out
Config.MaxDeep = 0.6                -- how much of you may be under water (0 = dry, 1 = all of you)

Config.Empty = 15                   -- chance in 100 that there is nothing but gravel in it

-- what is in the pan (when it is not empty): chance in 100, from-to. Each line is rolled on its own
Config.Finds = {
    { 'gold_flakes', 100, 1, 3 },
    -- gems: about one pan in 500 has one
    { 'emerald', 0.08, 1, 1 },
    { 'ruby', 0.08, 1, 1 },
    { 'diamond', 0.04, 1, 1 },
    { 'treasure_map', 0.6, 1, 1 },     -- sb_treasure
}
Config.Labels = { gold_flakes = 'Gold Flakes', emerald = 'Emerald', ruby = 'Ruby', diamond = 'Diamond', treasure_map = 'Treasure Map' }

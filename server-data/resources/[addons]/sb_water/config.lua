Config = {}

Config.Thirst   = 200     -- what one drink gives (1000 = not thirsty at all; a sink in a settlement gives 250)
Config.Cooldown = 20      -- seconds before another drink counts (washing has no limit)
Config.DrinkFor = 6       -- seconds the drink takes; walk off before that and it does not count
Config.WashFor  = 7       -- seconds washing up takes

-- rivers, lakes, ponds, creeks: looked for this far ahead of where the camera points (metres)
Config.Ahead    = { 0.8, 1.5, 2.2, 2.9 }
Config.Below    = 2.5     -- the water may lie this far below your feet (a bank)
Config.Above    = 0.4     -- ... or this far above them (you stand in it)

-- water troughs, barrels and pumps of the game world, and how close you must be
Config.Reach    = 1.9
Config.Props    = {
    'p_watertrough01x', 'p_watertrough01x_new', 'p_watertrough02x', 'p_watertrough03x', 'p_watertroughsml01x',
    'p_barrelwater01x', 'p_waterpump01x', 'p_wellpumpnbx01x', 'p_well02x', 'p_well03x',
}
-- wells and pumps: an empty water jug can be filled at these (and the settlement Well piece is one)
Config.Wells = { 'p_waterpump01x', 'p_wellpumpnbx01x', 'p_well02x', 'p_well03x' }

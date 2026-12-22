-- Skills: get better at what you do by doing it. Levels 1-10, saved per character, never reset.
Config = {}
Config.MaxLevel = 10
Config.HourCap  = 400       -- most XP one skill can gain in an hour (stops grinding and abuse)
Config.PerkStep = 0.03      -- each level above 1 gives +3% (level 10 = +27%)

-- xp needed to reach each level (level 1 = 0)
Config.Levels = { 0, 100, 250, 450, 700, 1000, 1400, 1900, 2500, 3200 }

Config.Skills = {
    hunting     = { label = 'Hunting',     perk = 'more money for pelts and carcasses' },
    fishing     = { label = 'Fishing',     perk = 'a chance at an extra fish' },
    mining      = { label = 'Mining',      perk = 'more from every rock' },
    woodcutting = { label = 'Woodcutting', perk = 'more from every tree' },
    panning     = { label = 'Gold Panning',perk = 'more from every pan' },
    crafting    = { label = 'Crafting',    perk = 'a chance to make one extra' },
    farming     = { label = 'Farming',     perk = 'bigger harvests' },
}
Config.Order = { 'hunting', 'fishing', 'mining', 'woodcutting', 'panning', 'crafting', 'farming' }

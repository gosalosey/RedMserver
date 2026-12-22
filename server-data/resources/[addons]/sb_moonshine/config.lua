-- Moonshine: brew at a still on your claim (built from the Ranch & Barn page), sell it quietly to a fence.
Config = {}
Config.Models   = { 'mp006_p_moonshiner_still01x', 'mp001_p_mp_still02x' }
Config.UseReach = 2.5
Config.Recipe   = { corn = 5, sugar = 2 }       -- plus one full water jug, which comes back empty
Config.Minutes  = 6                             -- brewing time
Config.Makes    = 3                             -- jars of moonshine per batch

Config.Fences = {                               -- K here: sell moonshine; the butchers in outlaw towns buy on the side
    { name = "Thieves' Landing", at = vector3(-1435.61, -2330.28, 43.66) },
    { name = 'Van Horn',          at = vector3(2991.844, 572.0218, 43.36182) },
}
Config.FenceReach = 3.5
Config.Price      = 3.00                        -- per jar
Config.MaxSale    = 10                          -- jars per sale
Config.HourCap    = 60.0                        -- most a character can earn from moonshine in an hour
Config.Seen       = 15                          -- chance in 100 that a sale is noticed (goes on your record)
Config.SeenPoints = 6

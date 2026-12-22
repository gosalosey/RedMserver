-- (added) Smelting gold: flakes into nuggets, nuggets into bars. Needs a smelting pot, which is not used up,
-- at a campfire, oven or crafting station. What it sells for is in vorp_stores/shared/economy.lua.
Config.SmeltingPot = "smelting_pot"
local FLAKES, NUGGETS = 12, 10      -- flakes for a nugget, nuggets for a bar

Config.Categories[#Config.Categories + 1] = { ident = "smelting", text = "Smelt Gold", Location = 0, Job = 0 }
local function smelt(text, from, amount, label, result)
    Config.Crafting[#Config.Crafting + 1] = {
        Text = text, SubText = "Makes 1", Desc = "Recipe: " .. amount .. "x " .. label .. ", and a Smelting Pot (you keep it)",
        Items = { { name = from, count = amount, take = true }, { name = Config.SmeltingPot, count = 1, take = false } },
        Reward = { { name = result, count = 1 } }, Type = "item", Job = 0, Location = 0,
        UseCurrencyMode = false, CurrencyType = 0, Category = "smelting", Animation = "craft", NoBonus = true,
    }
end
smelt("Smelt a Gold Nugget", "gold_flakes", FLAKES, "Gold Flakes", "gold_nugget")
smelt("Smelt a Gold Bar", "gold_nugget", NUGGETS, "Gold Nugget", "goldbar")
Config.SmeltingHint = ("Stand at a campfire or oven and open the crafting menu. %d flakes make a nugget, %d nuggets make a bar."):format(FLAKES, NUGGETS)

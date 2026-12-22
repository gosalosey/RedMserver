-- (added) Recipes for everything that can be picked (vorp_herbs). Loaded after config.lua.
-- { name, { ingredient, amount, ... }, result, how many, "food" or "items" }
local Label = {
    beef = "Beef", pork = "Pork", Mutton = "Mutton", venison = "Venison", game = "Game Meat", bird = "Bird", fish = "Fish", fishmeat = "Big Fish",
    crawfish_c = "Crawfish", animal_crawfish = "Crawfish", meat = "Meat", biggame = "Big Game Meat", stringy = "Stringy Meat", Gamey_Meat = "Gamey Meat",
    herptile = "Herptile Meat", aligatormeat = "Gator Meat", seasoning = "Mixed Spices", Oregano = "Oregano", Creeking_Thyme = "Creeping Thyme",
    Basil = "Basil", Crows_Garlic = "Crows Garlic", Desert_Sage = "Desert Sage", Hummingbird_Sage = "Hummingbird Sage", Red_Sage = "Red Sage",
    Oleander_Sage = "Oleander Sage", English_Mace = "English Mace", Agarita = "Agarita", Bitter_Weed = "Bitter Weed", Milk_Weed = "Milk Weed",
    Alaskan_Ginseng = "Alaskan Ginseng", American_Ginseng = "American Ginseng", Wisteria = "Wisteria", Wintergreen_Berry = "Wintergreen Berry",
    Evergreen_Huckleberry = "Huckleberry", Red_Raspberry = "Raspberry", Black_Currant = "Black Currant", Wild_Rhubarb = "Rhubarb", Bulrush = "Bulrush",
    Grain = "Grain", Agave = "Agave", cotton = "Cotton", lemon = "Lemon", orange = "Orange", apple = "Apple", blueberry = "Blueberry",
    water = "Water", sugar = "Sugar", flour = "Flour", egg = "Egg", potato = "Potato", carrots = "Carrot",
}
local function add(text, needs, result, amount, category)
    local items, list = {}, {}
    for i = 1, #needs, 2 do
        items[#items + 1] = { name = needs[i], count = needs[i + 1], take = true }
        list[#list + 1] = needs[i + 1] .. "x " .. (Label[needs[i]] or needs[i])
    end
    Config.Crafting[#Config.Crafting + 1] = {
        Text = text, SubText = "Makes " .. amount, Desc = "Recipe: " .. table.concat(list, ", "),
        Items = items, Reward = { { name = result, count = amount } }, Type = "item", Job = 0, Location = 0,
        UseCurrencyMode = false, CurrencyType = 0, Category = category or "food", Animation = "knifecooking",
    }
end

-- meat with herbs: the raw meat, how many, the name on the menu, the dish
for _, m in ipairs({
    { "beef", 1, "Beef", "prime_beef" }, { "pork", 1, "Pork", "tender_pork" }, { "Mutton", 1, "Mutton", "gristly_mutton" },
    { "venison", 1, "Venison", "mature_venison" }, { "game", 1, "Game Meat", "game_meat" }, { "bird", 1, "Bird", "plump_bird" },
    { "fish", 1, "Fish", "flakey_fish" }, { "fishmeat", 1, "Big Fish", "succulent_fish" },
}) do
    add("Oregano " .. m[3], { m[1], m[2], "Oregano", 1 }, "consumable_" .. m[4] .. "_oregano_cooked", 1)
    add("Thyme " .. m[3], { m[1], m[2], "Creeking_Thyme", 1 }, "consumable_" .. m[4] .. "_thyme_cooked", 1)
    add("Spiced " .. m[3], { m[1], m[2], "seasoning", 1 }, "consumable_" .. m[4] .. "_wild_mint_cooked", 1)
end
for _, raw in ipairs({ "crawfish_c", "animal_crawfish" }) do
    add("Spiced Crawfish", { raw, 2, "seasoning", 1 }, "consumable_crustacean_meat_mint_cooked", 1)
end
for _, raw in ipairs({ "meat", "biggame", "stringy", "Gamey_Meat", "herptile", "aligatormeat" }) do
    add("Spiced " .. Label[raw], { raw, 1, "seasoning", 1 }, "spicedmeat", 1)
end
add("Herb Stew", { "meat", 1, "potato", 1, "seasoning", 1, "water", 1 }, "herbstew", 2)
add("Lemon Fish", { "fish", 1, "lemon", 1 }, "lemonfish", 1)

-- spices: any kitchen herb will do
for _, h in ipairs({ "Oregano", "Creeking_Thyme", "Basil", "Crows_Garlic", "Desert_Sage", "Hummingbird_Sage", "Red_Sage", "Oleander_Sage", "English_Mace", "Agarita" }) do
    add("Mixed Spices (" .. Label[h] .. ")", { h, 2 }, "seasoning", 2)
end

-- tea and medicine
for _, h in ipairs({ "American_Ginseng", "Alaskan_Ginseng" }) do add("Ginseng Tea (" .. Label[h] .. ")", { h, 1, "water", 1 }, "ginsengtea", 1) end
for _, h in ipairs({ "Hummingbird_Sage", "Desert_Sage", "Red_Sage", "Oleander_Sage", "Wintergreen_Berry", "Wisteria", "Basil" }) do
    add("Herbal Tea (" .. Label[h] .. ")", { h, 2, "water", 1 }, "herbtea", 1)
end
add("Herbal Tonic", { "Milk_Weed", 2, "Bitter_Weed", 1, "water", 1 }, "herbal_tonic", 1)
add("Herbal Medicine", { "Alaskan_Ginseng", 2, "Red_Sage", 2, "water", 1 }, "herbal_medicine", 1)

-- fruit, berries and sweets
add("Rhubarb Pie", { "Wild_Rhubarb", 2, "sugar", 1, "flour", 1, "egg", 1 }, "rhubarbpie", 1)
add("Huckleberry Pie", { "Evergreen_Huckleberry", 3, "sugar", 1, "flour", 1, "egg", 1 }, "huckleberrypie", 1)
add("Raspberry Jelly", { "Red_Raspberry", 3, "sugar", 1 }, "consumable_raspberryjelly", 2)
add("Currant Jelly", { "Black_Currant", 3, "sugar", 1 }, "currantjelly", 2)
add("Raspberry Water", { "Red_Raspberry", 3, "water", 1 }, "consumable_raspberrywater", 1)
add("Lemonade", { "lemon", 2, "sugar", 1, "water", 1 }, "lemonade", 1)
add("Lemon Cake", { "lemon", 2, "sugar", 1, "flour", 1, "egg", 1 }, "consumable_lemoncake", 1)
add("Lemon Drops", { "lemon", 1, "sugar", 1 }, "consumable_lemondrops", 3)
add("Fruit Salad", { "orange", 1, "apple", 1, "blueberry", 1 }, "consumable_fruitsalad", 1)
add("Roasted Bulrush", { "Bulrush", 2 }, "roastbulrush", 1)
add("Flour from Grain", { "Grain", 3 }, "flour", 1)
add("Tequila", { "Agave", 6, "sugar", 1, "water", 1 }, "tequila", 1)

-- things to make
add("Cloth from Cotton", { "cotton", 5 }, "cloth", 1, "items")
add("Fibers from Bulrush", { "Bulrush", 1 }, "fibers", 2, "items")

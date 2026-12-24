-- Food and drink that players can find, buy or be given but that did nothing when used.
-- Same rules as Config.ItemsToUse: hunger and thirst run from 0 to 1000.
local function add(name, anim, prop, hunger, thirst, health, opt)
    for _, v in ipairs(Config.ItemsToUse) do if v.Name == name then return end end
    local item = {
        Name = name, Animation = anim, PropName = prop,
        Hunger = hunger, Thirst = thirst, Metabolism = 100, Stamina = 20,
        InnerCoreHealth = health, OuterCoreHealth = health,
        GiveBackItem = "", GiveBackItemLabel = "", GiveBackItemAmount = 1,
    }
    for k, v in pairs(opt or {}) do item[k] = v end
    Config.ItemsToUse[#Config.ItemsToUse + 1] = item
end
local drunk = { Effect = "PlayerDrunkSaloon1", EffectDuration = 1 }

-- picked, grown, or bought as horse treats
add("apple",                 "eat", "p_apple01x",            120, 60, 5)
add("carrots",               "eat", "p_carrot01x",           120, 30, 5)
add("Wild_Carrot",           "eat", "p_carrot01x",           100, 30, 5)
add("banana",                "eat", "p_banana01x",           120, 40, 5)
add("corn",                  "eat", "p_corn01x",             120, 20, 5)
-- garden produce (sb_farming)
add("tomato",                "eat", "p_apple01x",             90, 60, 5)
add("watermelon",            "eat", "p_watermelon01bx",      150, 220, 8)
add("lettuce",               "eat", "p_lettuce01x",           70, 40, 4)
add("broccoli",              "eat", "p_lettuce01x",           90, 20, 6)
add("artichoke",             "eat", "p_lettuce01x",          100, 20, 6)
add("squash",                "eat", "p_squash01x",           110, 30, 5)
add("blueberry",             "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Red_Raspberry",         "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Black_Berry",           "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Black_Currant",         "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Golden_Currant",        "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Evergreen_Huckleberry", "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("Wintergreen_Berry",     "eat", "s_inv_raspberry01bx",    50, 40, 3)
add("grapes",                "eat", "s_inv_raspberry01bx",    60, 60, 3)
add("raisin",                "eat", "s_inv_raspberry01bx",    60,  0, 3)
add("sugarcube",             "eat", "s_candybag01x_red",      20,  0, 2)
add("honey",                 "eat", "s_candybag01x_red",     100,  0, 10)
-- cooked food
add("bacon",                 "eat", "p_cs_jerky01x",         250,  0, 10)
add("beefjerky",             "eat", "p_cs_jerky01x",         200,  0, 10)
add("boiledegg",             "eat", "p_egg01x",              150,  0, 5)
add("chococake",             "eat", "p_bread03x",            300,  0, 10)
add("vanillacake",           "eat", "p_bread03x",            300,  0, 10)
add("crablegs",              "eat", "p_cs_jerky01x",         250,  0, 10)
add("fishchips",             "eat", "p_cs_fishlargemouthbass01x", 400, 0, 15)
add("friedtater",            "eat", "p_bread03x",            250,  0, 10)
add("mexitillas",            "eat", "p_bread03x",            200,  0, 10)
add("mexitillastaco",        "eat", "p_hamsandwich01x",      350,  0, 15)
add("consumable_meat_greavy","stew","p_bowl04x_stew",        400, 50, 20)
-- drinks
add("water",                 "drink", "p_water01x",            0, 400, 0)
add("ginsengtea",            "coffee", "p_mugcoffee01x",       0, 350, 15)
add("sarsaparilla",          "drink", "p_bottlebeer01a",       0, 400, 5)
add("absinthe",              "drink", "p_bottlechampagne01x",  0, 300, 10, drunk)
add("moonshine",             "drink", "p_masonjarmoonshine01x",0, 400, 15, drunk)
add("blackberryale",         "drink", "p_bottlebeer01a",       0, 400, 10, drunk)
add("appleCrumbMoonshine",   "drink", "p_masonjarmoonshine01x",0, 400, 15, drunk)
-- bottled medicine
add("consumable_medicine",   "drink", "p_bottlemedicine01x",   0,  50, 40)
add("herbal_medicine",       "drink", "p_bottlemedicine01x",   0,  50, 40)
add("herbal_tonic",          "drink", "p_bottlemedicine01x",   0,  50, 30)

-- (added) wild plants as they are picked: a small bite, a little health. Ginseng gives more strength.
local LEAF, BERRY = "s_inv_rhubarb01x", "s_inv_raspberry01bx"
for _, n in ipairs({ "Oregano", "Basil", "Creeking_Thyme", "Crows_Garlic", "English_Mace", "Hummingbird_Sage", "Oleander_Sage", "Desert_Sage", "Red_Sage",
    "Milk_Weed", "Bitter_Weed", "Wisteria" }) do add(n, "eat", LEAF, 25, 10, 4) end
add("Agarita",               "eat", BERRY,                    50, 40, 3)
add("Alaskan_Ginseng",       "eat", LEAF,                     40, 10, 12, { Stamina = 60 })
add("American_Ginseng",      "eat", LEAF,                     40, 10, 10, { Stamina = 60 })
add("Wild_Rhubarb",          "eat", LEAF,                     60, 40, 3)
add("Bulrush",               "eat", LEAF,                     50, 10, 2)
add("Grain",                 "eat", LEAF,                     40,  0, 2)
add("Agave",                 "eat", LEAF,                     50, 60, 3)
add("lemon",                 "eat", "s_peach01x",             40, 90, 4)
add("orange",                "eat", "s_peach01x",            100, 100, 5)
-- cooked with herbs (vorp_crafting/herb_recipes.lua): fills more than the plain dish and gives more strength
for dish, food in pairs({ prime_beef = 500, tender_pork = 500, gristly_mutton = 500, mature_venison = 550, game_meat = 450, plump_bird = 450 }) do
    for _, herb in ipairs({ "oregano", "thyme", "wild_mint" }) do
        add("consumable_" .. dish .. "_" .. herb .. "_cooked", "eat", "p_cs_jerky01x", food + (herb == "wild_mint" and 50 or 0), 0, 25, { Stamina = 50 })
    end
end
for dish, food in pairs({ flakey_fish = 450, succulent_fish = 550 }) do
    for _, herb in ipairs({ "oregano", "thyme", "wild_mint" }) do
        add("consumable_" .. dish .. "_" .. herb .. "_cooked", "eat", "p_cs_fishlargemouthbass01x", food + (herb == "wild_mint" and 50 or 0), 0, 25, { Stamina = 50 })
    end
end
add("consumable_crustacean_meat_mint_cooked", "eat", "p_cs_jerky01x", 400, 50, 25, { Stamina = 50 })
add("spicedmeat",            "eat", "p_cs_jerky01x",         500,  0, 25, { Stamina = 50 })
add("herbstew",              "stew", "p_bowl04x_stew",       650, 250, 35, { Stamina = 50 })
add("lemonfish",             "eat", "p_cs_fishlargemouthbass01x", 450, 50, 25, { Stamina = 50 })
add("herbtea",               "coffee", "p_mugcoffee01x",       0, 400, 20)
add("lemonade",              "drink", "p_water01x",           20, 500, 10)
add("rhubarbpie",            "eat", "p_pie01x",              450,  0, 20)
add("huckleberrypie",        "eat", "p_pie01x",              450,  0, 20)
add("currantjelly",          "eat", "p_bread01x",            150,  0, 10)
add("roastbulrush",          "eat", "p_bread01x",            200,  0, 10)

Config = {}

Config.defaultlang = "en_lang"

Config.DevMode = false -- enable this if you want to make testes, dont leave true in live servers

--Webhook move to server.lua line 26 

Config.CampFireItem = "campfire"

-- Crafting Key
Config.Keys = {
    G = 0x760A9C6F
}

-- Options: s, m, l
Config.Styles = {
    fontSize = 'm',
    descriptionsidebar = true
}

Config.Commands = {
    campfire = true,
    extinguish = true
}

-- distance to interact with Locations and campfires
Config.Distances = {
    campfire = 1.5,
    locations = 2.5
}

-- Craftable Locations
Config.Locations = {
    {
        name = 'Blackwater Crafting Station',
        id = 'blackwater',
        Job = 0, -- set to 0 to allow any jobs, or like { "butcher" } to job restriction
        x = -872.222,
        y = -1390.924,
        z = 43.573,
        Blip = {
            enable = true,
            Hash = 1754365229
        },
        Categories = 0, -- set to 0 to allow all categories or like {"food"} to restrict
    }
}

Config.PlaceableCampfire = "p_campfire05x"

-- Restrict campfire usage to specific roles or set to 0 to allow any role
-- Example: { "butcher" }
-- set to 0 to allow any jobs, or like { "butcher" } to job restriction
Config.CampfireJobLock = 0

-- Disables/Enables the kneeling animation when crafting
Config.KneelingAnimation = true

-- Crafting Prop Location is resource intensive, turn this to false if you want to use less resources.
-- Disables/Enables Crafting Props
Config.CraftingPropsEnabled = true

-- Props for the player to craft at
-- List of porps you can use for crafting
-- "P_CAMPFIRECOMBINED01X","p_campfirefresh01x","p_fireplacelogs01x","p_woodstove01x","p_stove04x","p_campfire04x","p_campfire05x","p_campfire02x","p_campfirecombined02x","p_campfirecombined03x","p_kettle03x","p_campfirecombined04x", "P_CAMPFIRECOOK02X","P_CAMPFIRE_WIN2_01X","P_CRAFTINGPOT01X"
-- true: the menu lists only recipes the player has everything for
Config.OnlyShowCraftable = true

Config.CraftingProps = {
    {
        title = "Campfire",
        prop = { "p_campfire01x", "p_campfire05x" } -- Can be a table or a string
    },
    {
        title = "Fireplace",
        prop = "p_fireplacelogs01x", -- the lit logs in a Settlement Builder fireplace: cooks and crafts like a campfire
        distance = 2.4
    },
    {
        title = "Stove",
        prop = { "p_stove01x", "p_stove04x", "p_woodstove01x" }, -- p_stove01x is the Settlement Builder's
        Categories = { "food" }, -- food only: other crafting needs a campfire
        header = "Cooking", -- title of the menu
        prompt = "Cook",
        standing = true, -- just stand there: no crouching, no animation
        distance = 2.2 -- a stove is too wide for the campfire distance
    },
    {
        title = "Oven",
        prop = "p_furnace01x"
    }
}
-- How long the progressbar will show when crafting
Config.CraftTime = 15000

-- Craftable item categories. ident and Config.crafting.Category must equal eachother.
Config.Categories = {
    {
        ident = 'food',
        text = 'Craft Food',
        Location = 0, -- set to 0 to allow any locations from Config.Locations
        Job = 0       -- set to 0 to allow any jobs, or like { "butcher" } to job restriction
    },
    {
        ident = 'items',
        text = 'Craft Item',
        Location = 0,
        Job = 0
    },
    {
        ident = 'weapons',
        text = 'Weapons',
        Location = 0,
        Job = 0
    },
    {
        ident = 'meleeweapons',
        text = 'Melee weapons',
        Location = 0,
        Job = 0
    },
}

-- Craftable Items/Rewards And their Recipes
--EXAMPLE:
-- {
--     Text = "Meat Bfast ",
--     SubText = "InvMax = 10",
--     Desc = "Recipe: 1x Meat, 1x Salt",
--     Items = {
--         {
--             name = "meat",
--             count = 1,
--             take = true, -- remove this item ? could be a tool
--             canUseDecay = 10 -- can this item be accpet if it has decay and  what minimum percentage? if item has more or equals to 10 percentage decay it will accept to be crafted, remove if not
--         },
--         {
--             name = "salt",
--             count = 1,
--             take = false, -- remove this item?
--             canUseDecay = 10 -- can this item be accpet if it has decay and  what minimum percentage? if item has more or equals to 10 percentage decay it will accept to be crafted, remove if not
--         }
--     },
--     Reward = {
--         {
--             name = "consumable_breakfast", -- if you use the currency mode, you don't need a name section inside the reward section
--             count = 1
--         }
--     },
--     Job = { 'butcher' }, -- set to 0 to allow any jobs, or like { "butcher" } to job restriction
--     Location = { 'blackwater' }, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
--     UseCurrencyMode = false, -- true if you want to use the currency mode otherwise set this to false
--     CurrencyType = 0, -- 0 => money, 1 => gold
--     Category = "food",
--     Animation = 'knifecooking' -- set what animation should play when crafting (if this is not set it has a default animation). Animations can be found below in Config.Animations
-- }
Config.Crafting = {
    {
        Text = "Steak",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Meat",
        Items = {
            { name = "meat", count = 1, take = true }
        },
        Reward = { { name = "steak", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Seasoned Steak",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Meat, 1x Salt",
        Items = {
            { name = "meat", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "seasoned_steak", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Steak with Veggies",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Meat, 1x Carrot, 1x Potato",
        Items = {
            { name = "meat", count = 1, take = true },
            { name = "carrots", count = 1, take = true },
            { name = "potato", count = 1, take = true }
        },
        Reward = { { name = "steakveg", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Steak and Eggs",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Meat, 2x Egg, 1x Potato",
        Items = {
            { name = "meat", count = 1, take = true },
            { name = "egg", count = 2, take = true },
            { name = "potato", count = 1, take = true }
        },
        Reward = { { name = "steakeggs", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Meat Stew",
        SubText = "Makes 2",
        Desc = "Recipe: 2x Meat, 1x Potato, 1x Carrot, 1x Water",
        Items = {
            { name = "meat", count = 2, take = true },
            { name = "potato", count = 1, take = true },
            { name = "carrots", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "consumable_meat_greavy", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Grilled Beef",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Beef",
        Items = {
            { name = "beef", count = 1, take = true }
        },
        Reward = { { name = "cooked_beef", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Beef Jerky",
        SubText = "Makes 2",
        Desc = "Recipe: 1x Beef, 1x Salt",
        Items = {
            { name = "beef", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "beefjerky", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Beef Stew",
        SubText = "Makes 2",
        Desc = "Recipe: 2x Beef, 1x Potato, 1x Carrot, 1x Water",
        Items = {
            { name = "beef", count = 2, take = true },
            { name = "potato", count = 1, take = true },
            { name = "carrots", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "beefstew", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Steak Pie",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Beef, 1x Flour, 1x Egg",
        Items = {
            { name = "beef", count = 1, take = true },
            { name = "flour", count = 1, take = true },
            { name = "egg", count = 1, take = true }
        },
        Reward = { { name = "consumable_steakpie", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Pork Chop",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Pork",
        Items = {
            { name = "pork", count = 1, take = true }
        },
        Reward = { { name = "cookedpork", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Seasoned Pork Chop",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Pork, 1x Salt",
        Items = {
            { name = "pork", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "seasoned_pork", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Pork Chop and Applesauce",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Pork, 1x Apple",
        Items = {
            { name = "pork", count = 1, take = true },
            { name = "apple", count = 1, take = true }
        },
        Reward = { { name = "porknapples", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Breakfast",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Pork, 2x Egg",
        Items = {
            { name = "pork", count = 1, take = true },
            { name = "egg", count = 2, take = true }
        },
        Reward = { { name = "consumable_breakfast", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Bacon",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Raw Bacon",
        Items = {
            { name = "raw_bacon", count = 1, take = true }
        },
        Reward = { { name = "bacon", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Roast Mutton",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Mutton",
        Items = {
            { name = "Mutton", count = 1, take = true }
        },
        Reward = { { name = "cookedmutton", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Mutton Stew",
        SubText = "Makes 2",
        Desc = "Recipe: 2x Mutton, 1x Potato, 1x Carrot, 1x Water",
        Items = {
            { name = "Mutton", count = 2, take = true },
            { name = "potato", count = 1, take = true },
            { name = "carrots", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "muttonstew", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Roast Bird",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Bird Meat",
        Items = {
            { name = "bird", count = 1, take = true }
        },
        Reward = { { name = "cookedbird", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Bird Stew",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Bird Meat, 1x Carrot, 1x Corn, 1x Water",
        Items = {
            { name = "bird", count = 1, take = true },
            { name = "carrots", count = 1, take = true },
            { name = "corn", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "birdstew", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Chicken Pie",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Bird Meat, 1x Flour, 1x Egg, 1x Milk",
        Items = {
            { name = "bird", count = 1, take = true },
            { name = "flour", count = 1, take = true },
            { name = "egg", count = 1, take = true },
            { name = "milk", count = 1, take = true }
        },
        Reward = { { name = "consumable_chickenpie", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Cooked Game Meat",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Game Meat",
        Items = {
            { name = "game", count = 1, take = true }
        },
        Reward = { { name = "plainsmallgame", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Jerkied Game Meat",
        SubText = "Makes 2",
        Desc = "Recipe: 1x Game Meat, 1x Salt",
        Items = {
            { name = "game", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "consumable_game", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Cooked Big Game Meat",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Big Game Meat",
        Items = {
            { name = "biggame", count = 1, take = true }
        },
        Reward = { { name = "CookedBigGameMeat", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Seasoned Big Game Meat",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Big Game Meat, 1x Salt",
        Items = {
            { name = "biggame", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "SaltedCookedBigGameMeat", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Venison Steak",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Venison",
        Items = {
            { name = "venison", count = 1, take = true }
        },
        Reward = { { name = "cookedvenison", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Venison Roast",
        SubText = "Makes 2",
        Desc = "Recipe: 2x Venison, 1x Potato, 1x Carrot",
        Items = {
            { name = "venison", count = 2, take = true },
            { name = "potato", count = 1, take = true },
            { name = "carrots", count = 1, take = true }
        },
        Reward = { { name = "venisonroast", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Cooked Stringy Meat",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Stringy Meat",
        Items = {
            { name = "stringy", count = 1, take = true }
        },
        Reward = { { name = "cookedstringy", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Cooked Gamey Meat",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Gamey Meat",
        Items = {
            { name = "Gamey_Meat", count = 1, take = true }
        },
        Reward = { { name = "cookedgamey", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Herptile",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Herptile meat",
        Items = {
            { name = "herptile", count = 1, take = true }
        },
        Reward = { { name = "cookedherptile", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Gator",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Alligator Meat",
        Items = {
            { name = "aligatormeat", count = 1, take = true }
        },
        Reward = { { name = "cookedgator", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Fish",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Fish",
        Items = {
            { name = "fish", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fish and Chips",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Fish, 1x Potato",
        Items = {
            { name = "fish", count = 1, take = true },
            { name = "potato", count = 1, take = true }
        },
        Reward = { { name = "fishchips", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Grilled Big Fish",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Bigfish Meat",
        Items = {
            { name = "fishmeat", count = 1, take = true }
        },
        Reward = { { name = "cookedfishmeat", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Cooked Trout",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Rainbow Trout",
        Items = {
            { name = "a_c_fishrainbowtrout_01_ms", count = 1, take = true }
        },
        Reward = { { name = "consumable_trout", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Dried Salmon",
        SubText = "Makes 2",
        Desc = "Recipe: 1x Sockeye Salmon, 1x Salt",
        Items = {
            { name = "a_c_fishsalmonsockeye_01_ms", count = 1, take = true },
            { name = "salt", count = 1, take = true }
        },
        Reward = { { name = "consumable_salmon", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Bluegil with Veggies",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Bluegil, 1x Carrot",
        Items = {
            { name = "a_c_fishbluegil_01_ms", count = 1, take = true },
            { name = "carrots", count = 1, take = true }
        },
        Reward = { { name = "cookedbluegil", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Grilled Bullhead",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Bullhead",
        Items = {
            { name = "a_c_fishbullheadcat_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Pickerel",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Pickerel",
        Items = {
            { name = "a_c_fishchainpickerel_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Largemouth Bass",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Largemouth Bass",
        Items = {
            { name = "a_c_fishlargemouthbass_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Perch",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Perch",
        Items = {
            { name = "a_c_fishperch_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Redfin Pickerel",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Redfin Pickerel",
        Items = {
            { name = "a_c_fishredfinpickerel_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Rockbass",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Medium Rockbass",
        Items = {
            { name = "a_c_fishrockbass_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Grilled Smallmouth Bass",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Smallmouth Bass",
        Items = {
            { name = "a_c_fishsmallmouthbass_01_ms", count = 1, take = true }
        },
        Reward = { { name = "cookedfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Bluegil",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Bluegil",
        Items = {
            { name = "a_c_fishbluegil_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Bullhead",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Bullhead",
        Items = {
            { name = "a_c_fishbullheadcat_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Pickerel",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Pickerel",
        Items = {
            { name = "a_c_fishchainpickerel_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Perch",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Perch",
        Items = {
            { name = "a_c_fishperch_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Redfin Pickerel",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Redfin Pickerel",
        Items = {
            { name = "a_c_fishredfinpickerel_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Fried Small Rockbass",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Small Rockbass",
        Items = {
            { name = "a_c_fishrockbass_01_sm", count = 1, take = true }
        },
        Reward = { { name = "friedsmallfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Boiled Crawfish",
        SubText = "Makes 1",
        Desc = "Recipe: 2x Crawfish, 1x Water",
        Items = {
            { name = "animal_crawfish", count = 2, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "boiledcrawfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Boiled Crawfish ",
        SubText = "Makes 1",
        Desc = "Recipe: 2x Crawfish, 1x Water",
        Items = {
            { name = "crawfish_c", count = 2, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "boiledcrawfish", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Boiled Egg",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Egg",
        Items = {
            { name = "egg", count = 1, take = true }
        },
        Reward = { { name = "boiledegg", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Scrambled Eggs",
        SubText = "Makes 1",
        Desc = "Recipe: 2x Egg, 1x Milk",
        Items = {
            { name = "egg", count = 2, take = true },
            { name = "milk", count = 1, take = true }
        },
        Reward = { { name = "scrambledeggs", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Baked Potato",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Potato",
        Items = {
            { name = "potato", count = 1, take = true }
        },
        Reward = { { name = "bakedpotato", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Roasted Corn",
        SubText = "Makes 1",
        Desc = "Recipe: 1x Corn",
        Items = {
            { name = "corn", count = 1, take = true }
        },
        Reward = { { name = "roastcorn", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'spindlecook'
    },
    {
        Text = "Vegetable Stew",
        SubText = "Makes 2",
        Desc = "Recipe: 1x Carrot, 1x Corn, 1x Potato, 1x Water",
        Items = {
            { name = "carrots", count = 1, take = true },
            { name = "corn", count = 1, take = true },
            { name = "potato", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "vegstew", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Flour",
        SubText = "Makes 1",
        Desc = "Recipe: 3x Wheat",
        Items = {
            { name = "wheat", count = 3, take = true }
        },
        Reward = { { name = "flour", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Bread",
        SubText = "Makes 2",
        Desc = "Recipe: 1x Flour, 1x Water",
        Items = {
            { name = "flour", count = 1, take = true },
            { name = "water", count = 1, take = true }
        },
        Reward = { { name = "bread", count = 2 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Apple Pie",
        SubText = "Makes 1",
        Desc = "Recipe: 2x Apple, 1x Sugar, 1x Flour, 1x Egg",
        Items = {
            { name = "apple", count = 2, take = true },
            { name = "sugar", count = 1, take = true },
            { name = "flour", count = 1, take = true },
            { name = "egg", count = 1, take = true }
        },
        Reward = { { name = "consumable_applepie", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    {
        Text = "Blueberry Pie",
        SubText = "Makes 1",
        Desc = "Recipe: 2x Blueberry, 1x Sugar, 1x Flour, 1x Egg",
        Items = {
            { name = "blueberry", count = 2, take = true },
            { name = "sugar", count = 1, take = true },
            { name = "flour", count = 1, take = true },
            { name = "egg", count = 1, take = true }
        },
        Reward = { { name = "consumable_blueberrypie", count = 1 } },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "food",
        Animation = 'knifecooking'
    },
    { -- settlement builder (added)
        Text = "Nails (10)",
        SubText = "Building material",
        Desc = "Recipe: 1x Iron",
        Items = {
            {
                name = "iron",
                count = 1
            }
        },
        Reward = {
            {
                name = "nails",
                count = 10
            }
        },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    { -- settlement builder (added)
        Text = "Cloth from Fibers",
        SubText = "Building material",
        Desc = "Recipe: 4x Fibers",
        Items = {
            {
                name = "fibers",
                count = 4
            }
        },
        Reward = {
            {
                name = "cloth",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "PickAxe ",
        SubText = "InvMax = 5",
        Desc = "Recipe: 10x Iron, 2x Wood",
        Items = {
            {
                name = "iron",
                count = 10
            },
            {
                name = "wood",
                count = 2
            }
        },
        Reward = {
            {
                name = "pickaxe",
                count = 1
            }
        },
        Type = "item", -- indicate if it is 'weapon' or 'item'
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Hatchet ",
        SubText = "InvMax = 5",
        Desc = "Recipe: 10x Iron, 2x Wood",
        Items = {
            {
                name = "iron",
                count = 10
            },
            {
                name = "wood",
                count = 2
            }
        },
        Reward = {
            {
                name = "hatchet",
                count = 1
            }
        },
        Type = "item", -- indicate if it is 'weapon' or 'item'
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Campfire ",
        SubText = "InvMax = 5",
        Desc = "Recipe: 10x Rock, 5x Wood, 4x Coal",
        Items = {
            {
                name = "rock",
                count = 10
            },
            {
                name = "wood",
                count = 5
            },
            {
                name = "coal",
                count = 4
            }
        },
        Reward = {
            {
                name = "campfire",
                count = 1
            }
        },
        Type = "item", -- indicate if it is 'weapon' or 'item'
        Job = 0,
        Location = 0,
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Refined Gold",
        SubText = "Makes 1 gold",
        Desc = "Recipe: 14x Gold Nugget",
        Items = {
            {
                name = "gold_nugget",
                count = 14
            }
        },
        Reward = {
            {
                --name = "gold", -- if you use the currency mode, you don't need a name section inside the reward section
                count = 1
            }
        },
        Type = "item", -- indicate if it is 'weapon' or 'item'
        Job = 0,
        Location = 0,  -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = true,
        CurrencyType = 1,
        Category = "items"
    },
    {
        Text = "Rope ",
        SubText = "InvMax = 10",
        Desc = "Recipe: 10x Fibers",
        Items = {
            {
                name = "fibers",
                count = 10
            }
        },
        Reward = {
            {
                name = "rope",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Cloth ",
        SubText = "InvMax = 10",
        Desc = "Recipe: 10x Wool",
        Items = {
            {
                name = "wool",
                count = 10
            }
        },
        Reward = {
            {
                name = "cloth",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Tent ",
        SubText = "InvMax = 5 ",
        Desc = "Recipe: 4x Cloth, 3x Rope, 2x Wood",
        Items = {
            {
                name = "cloth",
                count = 4
            },
            {
                name = "rope",
                count = 3
            },
            {
                name = "wood",
                count = 2
            }
        },
        Reward = {
            {
                name = "tent",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Bedroll ",
        SubText = "InvMax = 5",
        Desc = "Recipe: 2x Deer Skin, 1x Cloth, 2x Wood",
        Items = {
            {
                name = "deerskin",
                count = 2
            },
            {
                name = "cloth",
                count = 1
            },
            {
                name = "wood",
                count = 2
            }
        },
        Reward = {
            {
                name = "bedroll",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Cigar",
        SubText = "InvMax = 20",
        Desc = "Recipe: 1x Indian Tobacco, 1x Fiber",
        Items = {
            {
                name = "Indian_Tobbaco",
                count = 1
            },
            {
                name = "fibers",
                count = 1
            }
        },
        Reward = {
            {
                name = "cigar",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Cigarette ",
        SubText = "InvMax = 20",
        Desc = "Recipe: 1x Indian Tobacco, 1x Fiber",
        Items = {
            {
                name = "Indian_Tobbaco",
                count = 1
            },
            {
                name = "fibers",
                count = 1
            }
        },
        Reward = {
            {
                name = "cigarette",
                count = 1
            }
        },
        Type = "item",
        Job = 0,
        Location = 0, -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        UseCurrencyMode = false,
        CurrencyType = 0,
        Category = "items"
    },
    {
        Text = "Bow ",
        SubText = "InvMax = 1",
        Desc = "Recipe: 2x Hard wood, 4x Fibers",
        Items = {
            {
                name = "hwood",
                count = 2
            },
            {
                name = "fibers",
                count = 4
            },
        },
        Reward = {
            {
                name = "WEAPON_BOW_IMPROVED",
                count = 1
            }
        },
        Type = "weapon", -- indicate if it is 'weapon' or 'item'
        Job = 0,
        Location = 0,
        Category = "weapons",
        Animation =
        'craft' -- set what animation should play when crafting (if this is not set it has a default animation). Animations can be found below in Config.Animations
    },
    {
        Text = "Revolver Navy ",
        SubText = "InvMax = 1",
        Desc = "Recipe 1x Revolver barrel, 1x Revolver cylinder, 1x Revolver handle",
        Items = {
            {
                name = "revolverbarrel",
                count = 1
            },
            {
                name = "revolvercylinder",
                count = 1
            },
            {
                name = "revolverhandle",
                count = 1
            },
        },
        Reward = {
            {
                name = "WEAPON_REVOLVER_NAVY",
                count = 1
            }
        },
        Type = "weapon", -- indicate if it is 'weapon' or 'item'
        Job = 0,         -- set to 0 to allow any jobs, or like { "butcher" } to job restriction
        Location = 0,    -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        Category = "weapons",
        Animation =
        'craft' -- set what animation should play when crafting (if this is not set it has a default animation). Animations can be found below in Config.Animations
    },
    {
        Text = "Knife ",
        SubText = "InvMax = 1",
        Desc = "Recipe 1x Iron, 1x Soft wood",
        Items = {
            {
                name = "iron",
                count = 1
            },
            {
                name = "wood",
                count = 1
            },
        },
        Reward = {
            {
                name = "WEAPON_MELEE_KNIFE",
                count = 1
            }
        },
        Type = "weapon", -- indicate if it is 'weapon' or 'item'
        Job = 0,         -- set to 0 to allow any jobs, or like { "butcher" } to job restriction
        Location = 0,    -- set to 0 to allow any locations from Config.Locations, or like { "butcher" } to job restriction
        Category = "meleeweapons",
        Animation =
        'craft' -- set what animation should play when crafting (if this is not set it has a default animation). Animations can be found below in Config.Animations
    }
}

Config.Animations = {
    ["craft"] = { --Default Animation
        dict = "mech_inventory@crafting@fallbacks",
        name = "full_craft_and_stow",
        flag = 27,
        type = 'standard'
    },
    ["spindlecook"] = {
        dict = "amb_camp@world_camp_fire_cooking@male_d@wip_base",
        name = "wip_base",
        flag = 17,
        type = 'standard',
        prop = {
            model = 'p_stick04x',
            coords = {
                x = 0.2,
                y = 0.04,
                z = 0.12,
                xr = 170.0,
                yr = 50.0,
                zr = 0.0
            },
            bone = 'SKEL_R_Finger13',
            subprop = {
                model = 's_meatbit_chunck_medium01x',
                coords = {
                    x = -0.30,
                    y = -0.08,
                    z = -0.30,
                    xr = 0.0,
                    yr = 0.0,
                    zr = 70.0
                }
            }
        }
    },
    ["knifecooking"] = {
        dict = "amb_camp@world_player_fire_cook_knife@male_a@wip_base",
        name = "wip_base",
        flag = 17,
        type = 'standard',
        prop = {
            model = 'w_melee_knife06',
            coords = {
                x = -0.01,
                y = -0.02,
                z = 0.02,
                xr = 190.0,
                yr = 0.0,
                zr = 0.0
            },
            bone = 'SKEL_R_Finger13',
            subprop = {
                model = 'p_redefleshymeat01xa',
                coords = {
                    x = 0.00,
                    y = 0.02,
                    z = -0.20,
                    xr = 0.0,
                    yr = 0.0,
                    zr = 0.0
                }
            }
        }
    },
    ["campfire"] = {
        dict = "script_campfire@lighting_fire@male_male",
        name = "light_fire_b_p2_male_b",
        flag = 17,
        type = 'standard'
    }
}

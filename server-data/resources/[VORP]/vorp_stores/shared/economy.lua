-- (added) THE ECONOMY IN ONE PLACE. Loaded after the two item lists; what is written here wins over them.
-- Aim: steady work brings roughly $100 to $350 an hour, so a first revolver or horse comes soon and the best guns take evenings.
-- Prices move up or down by SWING at every restart. After a change, restart the server.

local SWING = 0.10

-- what general stores pay for what players dig, chop and pan
local Materials = {
    { "diamond", "Diamond", 120.00 },
    { "ruby",    "Ruby",    80.00 },
    { "emerald", "Emerald", 60.00 },
    { "quartz",  "Quartz",    1.00 },
    { "goldbar", "Gold Bar", 55.00 },          -- 10 nuggets (vorp_crafting/gold_recipes.lua)
    { "gold_nugget", "Gold Nugget", 4.00 },    -- 12 flakes
    { "gold_flakes", "Gold Flakes", 0.25 },
    { "wood",    "Soft Wood", 0.05 },
    { "hwood",   "Hard Wood", 0.08 },
    { "sap",     "Sap",       0.10 },
    { "fibers",  "Fibers",    0.03 },
    { "pulp",    "Pulp",      0.04 },
    { "honey",   "Honey",     0.12 },
    { "rubber",  "Rubber",    0.10 },
    { "rock",    "Rock",      0.04 },
    { "iron",    "Iron",      0.07 },
    { "coal",    "Coal",      0.06 },
    { "copper",  "Copper",    0.10 },
    { "nitrite", "Nitrite",   0.12 },
    { "clay",    "Clay",      0.04 },
    { "salt",    "Salt",      0.05 },
}
local GeneralStores = { "Valentine", "Rhodes", "Strawberry", "Blackwater", "Armadillo", "Tumbleweed", "StDenis", "Vanhorn", "Wapiti" }

-- what butchers pay: price = the items that bring it. Anything not named here brings OtherPart
local OtherPart = 0.35          -- feathers, beaks, teeth, small birds and critters
local Butcher = {
    [0.25] = "stringy herptile bird feathers rat_c bat_c toad_c crawfish_c chipmunk_c",
    [0.50] = "meat game fish pork mutton lizards gleguans muskrats opossums deerheart wolfheart wool",
    [0.75] = "venison beef rabbits wsnakeskin asnakes fsnakes turtleshell armadillos dleguans",
    [1.00] = "biggame biggamemeat goats raccoons pigs pecaris badgers foxskin coyotes goathead sheephead rams aligatormeat",
    [1.50] = "deerskin prongs boaskin beawers buckantler bullhorn oxhorn ramhorn cougarf panthere bearc",
    [2.00] = "bucks cows elkantler mooseantler bisonhorn wolfpelt beart",
    [3.00] = "bulls oxs bisons elks mooses cougars panthers aligators bbears",
    [25.00] = "legelks legendsnakes legaligators legaligators2 legbeavers2 legboars1 legboars2 legcougars2 legcoyotes2 legpanthers2 legwolfs2 legbears2 legrams2 legbucks1 legbisons2 legmooses1",
}

local FishFactor = 0.15         -- fish brought $10 to $60 each
local Bait = {                  -- every cast uses one up, so it has to cost less than a fish brings
    p_baitbread01x = 0.25, p_baitcorn01x = 0.25, p_baitcheese01x = 0.40, p_baitworm01x = 0.50, p_baitcricket01x = 0.60, p_crawdad01x = 0.75,
    p_finishedragonfly01x = 1.00, p_finisdfishlure01x = 1.50, p_finishedragonflylegendary01x = 4.00, p_finisdfishlurelegendary01x = 4.00,
    p_finishdcrawdlegendary01x = 4.00, p_lgoc_spinner_v4 = 6.00, p_lgoc_spinner_v6 = 6.00,
}

local SupplyFactor = 0.5        -- food and drink cost this much of what they did: nobody should work just to eat
local Resale = 0.2              -- and sell back for this much of the new price
local BuyFixed = { bandage = 10, pickaxe = 20, weapon_melee_knife = 5 }
-- made from a few pieces of wood and iron: worth little more than that
local SellFixed = { pickaxe = 1.00, weapon_melee_knife = 0.50, bandage = 2.00 }

---------------------------------------------------------------------------
local function cents(p) return math.max(0.01, math.floor(p * 100 + 0.5) / 100) end
local function swing(p) return cents(p * math.random(100 - SWING * 100 // 1 | 0, 100 + SWING * 100 // 1 | 0) / 100) end
local function set(item, field, price) item[field], item.randomprice = cents(price), swing(price) end
local part = {}
for price, names in pairs(Butcher) do for name in names:gmatch("%S+") do part[name] = price end end

-- (added) the stock lists use names that are not in the items table: put them right, and buy what hunting gives but nobody bought
local Right = { BigGameMeat = "biggame", feathers = "Feather", birdfeather = "Feather", turtleshell = "TurtleShell", ratboobyf_c = "boobyf",
    kcondorf = "condorf", kcondorb = "condorb", boarMusk = "boarmusk" }
local AlsoBuy = { { "aligatormeat", "Alligator Meat" }, { "dleguans", "Desert Iguana Skin" }, { "prairif", "Prairie Chicken Feather" },
    { "prairib", "Prairie Chicken Beak" }, { "rams", "Ram Skin" }, { "robin_c", "Robin" }, { "bparrotf", "Parrot Feather" } }
local fixed = {}
for _, list in pairs(Config.SellItems) do
    if not fixed[list] then
        fixed[list] = true
        local have, butcher = {}, false
        for _, i in ipairs(list) do have[i.itemName] = true; butcher = butcher or i.category == "butcher" end
        for n = #list, 1, -1 do
            local to = Right[list[n].itemName]
            if to and have[to] then table.remove(list, n)
            elseif to then list[n].itemName = to; have[to] = true; if to == "Feather" then list[n].itemLabel = "Feather" end end
        end
        if butcher then
            for _, a in ipairs(AlsoBuy) do
                if not have[a[1]] then
                    list[#list + 1] = { itemLabel = a[2], itemName = a[1], currencyType = "cash", sellprice = 1, randomprice = 1, desc = "Sell", category = "butcher", itemLimit = 0 }
                end
            end
        end
    end
end

local done = {}                 -- some stores share one list
for store, list in pairs(Config.BuyItems) do
    if not done[list] then
        done[list] = true
        for _, item in ipairs(list) do
            local name = item.itemName:lower()
            local fixed = BuyFixed[name] or Bait[name]
            if fixed then set(item, "buyprice", fixed)
            elseif item.category == "food" or item.category == "drinks" then set(item, "buyprice", item.buyprice * SupplyFactor) end
        end
    end
end
for store, list in pairs(Config.SellItems) do
    if not done[list] then
        done[list] = true
        for i = #list, 1, -1 do
            local item = list[i]
            local name = item.itemName:lower()
            if name == "gold_flakes" or name == "gold_nugget" then table.remove(list, i)         -- in Materials
            elseif SellFixed[name] then set(item, "sellprice", SellFixed[name])
            elseif item.category == "butcher" then set(item, "sellprice", part[name] or OtherPart)
            elseif name:find("^a_c_fish") then set(item, "sellprice", item.sellprice * FishFactor)
            elseif item.category == "food" or item.category == "drinks" then
                local buy
                for _, b in ipairs(Config.BuyItems[store] or {}) do if b.itemName == item.itemName then buy = b.buyprice end end
                set(item, "sellprice", buy and buy * Resale or item.sellprice * SupplyFactor * Resale * 2)
            end
        end
    end
end
for _, store in ipairs(GeneralStores) do
    for _, m in ipairs(Materials) do
        local item = { itemLabel = m[2], itemName = m[1], currencyType = "cash", desc = m[2], category = "materials", itemLimit = 0 }
        set(item, "sellprice", m[3])
        table.insert(Config.SellItems[store], item)
    end
    table.insert(Config.Stores[store].category, { label = "Materials", Type = "materials", desc = "Sell wood, stone, metal and gold", img = "butcher_table_production" })
end

-- (added) farm supplies at every general store: seeds and jugs to buy (sb_farming), crops to sell
local FarmBuy = {
    { "garden_plot_small", "Small Garden Plot", 4.00, "Use it to place a 2 x 2 garden plot; G at it to plant and water" },
    { "garden_plot_medium", "Medium Garden Plot", 7.50, "Use it to place a 3 x 3 garden plot; G at it to plant and water" },
    { "garden_plot_large", "Large Garden Plot", 12.00, "Use it to place a 4 x 4 garden plot; G at it to plant and water" },
    { "wateringcan_empty", "Empty Water Jug", 2.00, "Use it standing in a river or lake, or at a well or pump, to fill it" },
        { "potatoseed", "Potato Seed", 0.20, "%spotatoes" },
    { "Wild_Carrot_Seed", "Carrot Seed", 0.20, "%scarrots" },
    { "cornseed", "Corn Seed", 0.25, "%scorn" },
    { "tomatoseed", "Tomato Seed", 0.25, "%stomatoes" },
    { "lettuceseed", "Lettuce Seed", 0.15, "%slettuce" },
    { "broccoliseed", "Broccoli Seed", 0.20, "%sbroccoli" },
    { "artichokeseed", "Artichoke Seed", 0.30, "%sartichokes" },
    { "squashseed", "Squash Seed", 0.25, "%ssquash" },
    { "pumpkinseed", "Pumpkin Seed", 0.35, "%spumpkins" },
    { "watermelonseed", "Watermelon Seed", 0.35, "%swatermelons" },
    { "wheatseed", "Wheat Seed", 0.15, "%swheat" },
    { "sugarcaneseed", "Sugarcane Seed", 0.30, "%ssugarcane" },
    { "cottonseed", "Cotton Seed", 0.30, "%scotton" },
    { "tobaccoseed", "Tobacco Seed", 0.35, "%stobacco" },
}
for _, f in ipairs(FarmBuy) do f[4] = f[4]:gsub("%%s", "Plant it in a garden plot (G at the plot) to grow ") end
local FarmSell = { { "potato", "Potato", 0.12 }, { "carrots", "Carrot", 0.12 }, { "corn", "Corn", 0.14 }, { "sugar", "Sugar", 0.18 },
    { "tomato", "Tomato", 0.12 }, { "lettuce", "Lettuce", 0.10 }, { "broccoli", "Broccoli", 0.12 }, { "artichoke", "Artichoke", 0.18 },
    { "squash", "Squash", 0.16 }, { "pumpkin", "Pumpkin", 0.45 }, { "watermelon", "Watermelon", 0.45 }, { "wheat", "Wheat", 0.08 },
    { "cotton", "Cotton", 0.15 }, { "tobacco", "Tobacco Leaf", 0.20 },
    { "egg", "Egg", 0.15 }, { "milk", "Milk", 0.30 }, { "wool", "Wool", 0.40 } }     -- from sb_livestock
local farmDone = {}
for _, store in ipairs(GeneralStores) do
    local buy = Config.BuyItems[store]
    if buy and not farmDone[buy] then
        farmDone[buy] = true
        for _, f in ipairs(FarmBuy) do
            local item = { itemLabel = f[2], itemName = f[1], currencyType = "cash", desc = f[4], category = "farm", itemLimit = 0 }
            set(item, "buyprice", f[3])
            table.insert(buy, item)
        end
    end
    local sell = Config.SellItems[store]
    if sell and not farmDone[sell] then
        farmDone[sell] = true
        for _, f in ipairs(FarmSell) do
            local item = { itemLabel = f[2], itemName = f[1], currencyType = "cash", desc = f[2], category = "farm", itemLimit = 0 }
            set(item, "sellprice", f[3])
            table.insert(sell, item)
        end
    end
    table.insert(Config.Stores[store].category, { label = "Farm Supplies", Type = "farm", desc = "Seeds, water jugs, and selling your crops", img = "consumable_bread_roll" })
end

-- (added) the pot for smelting gold at a campfire
local potDone = {}
for _, store in ipairs(GeneralStores) do
    local buy = Config.BuyItems[store]
    if buy and not potDone[buy] then
        potDone[buy] = true
        local item = { itemLabel = "Smelting Pot", itemName = "smelting_pot", currencyType = "cash", desc = "Melts gold flakes into nuggets and nuggets into bars at a campfire", category = "tools", itemLimit = 0 }
        set(item, "buyprice", 15)
        table.insert(buy, item)
    end
end

-- (added) smokes and chew at every general store (used through sb_smokes)
local Tobacco = {
    { "cigarette", "Cigarette", 0.15, "Light it up and take a drag" },
    { "cigar", "Cigar", 0.60, "A fine cigar, a dozen good puffs" },
    { "chewingtobacco", "Chewing Tobacco", 0.35, "Put in a dip, chew and spit" },
}
local smokeDone = {}
for _, store in ipairs(GeneralStores) do
    local buy = Config.BuyItems[store]
    if buy and not smokeDone[buy] then
        smokeDone[buy] = true
        for _, s in ipairs(Tobacco) do
            local item = { itemLabel = s[2], itemName = s[1], currencyType = "cash", desc = s[4], category = "tobacco", itemLimit = 0 }
            set(item, "buyprice", s[3])
            table.insert(buy, item)
        end
    end
    table.insert(Config.Stores[store].category, { label = "Tobacco", Type = "tobacco", desc = "Cigarettes, cigars and chewing tobacco", img = "cigar" })
end

-- (added) everything that can be picked in the wild (vorp_herbs), at every general store. One plant gives 1 to 5.
local Herbs = {
    { "Oregano", "Oregano", 0.12 }, { "Basil", "Basil", 0.12 }, { "Creeking_Thyme", "Creeping Thyme", 0.12 }, { "Crows_Garlic", "Crows Garlic", 0.12 },
    { "English_Mace", "English Mace", 0.12 }, { "Milk_Weed", "Milk Weed", 0.12 }, { "Bitter_Weed", "Bitter Weed", 0.12 }, { "Agarita", "Agarita", 0.12 },
    { "Bulrush", "Bulrush", 0.10 }, { "Wisteria", "Wisteria", 0.15 }, { "Desert_Sage", "Desert Sage", 0.20 }, { "Hummingbird_Sage", "Hummingbird Sage", 0.20 },
    { "Oleander_Sage", "Oleander Sage", 0.20 }, { "Red_Sage", "Red Sage", 0.20 }, { "American_Ginseng", "American Ginseng", 0.35 },
    { "Alaskan_Ginseng", "Alaskan Ginseng", 0.35 }, { "Indian_Tobbaco", "Indian Tobacco", 0.15 }, { "Wild_Rhubarb", "Wild Rhubarb", 0.12 },
    { "Red_Raspberry", "Red Raspberry", 0.10 }, { "Black_Currant", "Black Currant", 0.10 }, { "Evergreen_Huckleberry", "Evergreen Huckleberry", 0.10 },
    { "Wintergreen_Berry", "Wintergreen Berry", 0.10 }, { "blueberry", "Blueberry", 0.10 }, { "Blueberry_Seed", "Blueberry Seed", 0.03 },
    { "apple", "Apple", 0.10 }, { "orange", "Orange", 0.12 }, { "lemon", "Lemon", 0.12 }, { "Agave", "Agave", 0.15 }, { "Grain", "Grain", 0.10 },
    { "cotton", "Cotton", 0.10 },
}
local herbDone = {}
for _, store in ipairs(GeneralStores) do
    local sell = Config.SellItems[store]
    if sell and not herbDone[sell] then
        herbDone[sell] = true
        for _, h in ipairs(Herbs) do
            local item = { itemLabel = h[2], itemName = h[1], currencyType = "cash", desc = h[2], category = "herbs", itemLimit = 0 }
            set(item, "sellprice", h[3])
            table.insert(sell, item)
        end
    end
    table.insert(Config.Stores[store].category, { label = "Herbs & Plants", Type = "herbs", desc = "Sell the herbs, berries and fruit you pick", img = "herbs" })
end

-- (added) box offices for the picture shows and the stage (rs_cinema): each hall sells its own film reels,
-- the Theatre Raleur sells stage tickets. Using one starts the show for everyone inside.
local Films = { { "bear", "The Bear" }, { "josiah", "The Legend of Josiah" }, { "flight", "The Secret of Human Flight" }, { "saviors", "Saviors and Savages" },
    { "ghoststory", "A Ghost Story" }, { "damnation", "Damnation by Direct Current" }, { "farmersdaughter", "The Farmer's Daughter" },
    { "modernmedicine", "Modern Medicine" }, { "strongestman", "The World's Strongest Man" }, { "sweetheart", "Sketching for the Sweetheart" },
    { "beartent", "The Bear (Part 2)" }, { "josiahtent", "The Legend of Josiah (Part 2)" }, { "flighttent", "The Secret of Human Flight (Part 2)" },
    { "saviorstent", "Saviors and Savages (Part 2)" }, { "ghoststorytent", "A Ghost Story (Part 2)" } }
local Stage = { { "bigband_a", "Big Band A" }, { "bigband_b", "Big Band B" }, { "bulletcatch", "Bullet Catch" }, { "cancan_a", "Cancan A" }, { "cancan_b", "Cancan B" },
    { "escapeartist", "Escape Artist" }, { "escapenoose", "Noose Escape" }, { "firebreath", "Fire Breather" }, { "firedance_a", "Fire Dance A" },
    { "firedance_b", "Fire Dance B" }, { "flexfight", "Flex Fight" }, { "oddfellows", "Odd Fellows" }, { "snakedance_a", "Snake Dance A" },
    { "snakedance_b", "Snake Dance B" }, { "strongwoman", "Strongwoman" }, { "sworddance", "Sword Dance" } }
local Offices = {
    { key = "BoxOfficeValentine", name = "Valentine Picture Show", npc = vector4(-356.159, 706.614, 116.965, 303.37), town = "valentine", what = "films" },
    { key = "BoxOfficeBlackwater", name = "Blackwater Picture Show", npc = vector4(-787.6786, -1360.8623, 43.8722, 177.2614), town = "blackwater", what = "films" },
    { key = "BoxOfficeSaintDenis", name = "Fontana Picture Show", npc = vector4(2691.0, -1359.6, 48.22, 135.0), town = "saintdenis", what = "films" },
    { key = "BoxOfficeTheatre", name = "Theatre Raleur", npc = vector4(2541.0332, -1281.4014, 49.2680, 41.9285), what = "stage" },
}
for _, o in ipairs(Offices) do
    local buy = {}
    if o.what == "films" then
        for _, f in ipairs(Films) do
            local item = { itemLabel = f[2], itemName = ("movie_disc_%s_%s"):format(f[1], o.town), currencyType = "cash", category = "shows", itemLimit = 0,
                desc = "Use it inside this hall: the picture plays for everyone watching" }
            set(item, "buyprice", 1.50)
            buy[#buy + 1] = item
        end
    else
        for _, s in ipairs(Stage) do
            local item = { itemLabel = s[2], itemName = "show_ticket_" .. s[1], currencyType = "cash", category = "shows", itemLimit = 0,
                desc = "Use it inside the theatre: the show starts on stage for everyone" }
            set(item, "buyprice", 2.00)
            buy[#buy + 1] = item
        end
    end
    Config.BuyItems[o.key] = buy
    Config.SellItems[o.key] = {}
    Config.Stores[o.key] = {
        isDeactivated = false, useRandomLocation = false, possibleLocations = { OpenMenu = {}, Npcs = {} },
        Blip = { Allowed = true, Name = o.name, sprite = joaat("blip_ambient_theatre"), Pos = o.npc.xyz },
        Npc = { Pos = o.npc, distanceRemoveNpc = 25.0, Allowed = true, Model = "s_m_m_magiclantern_01" },
        blipAllowed = true, BlipName = o.name, storeName = o.name, PromptName = "box office", distanceOpenStore = 2.5,
        AllowedJobs = {}, JobGrade = 0,
        category = { { label = o.what == "films" and "Picture Shows" or "Stage Shows", Type = "shows", desc = o.what == "films" and "Film reels for this hall" or "Tickets for the stage", img = "consumable_bread_roll" } },
        storeType = { { label = "Buy", Type = "buy", desc = "Buy a show", img = "consumable_bread_roll" } },
        StoreHoursAllowed = true, RandomPrices = true, StoreOpen = 10, StoreClose = 24,
    }
end

-- Smelting gold through the real vorp_crafting server.   lua tools/test_smelting.lua
local R = 'E:/VORPCore-Fivem/server-data/resources/[VORP]/vorp_crafting/'
local n, bad = 0, 0
local function ok(c, m) n = n + 1; if not c then bad = bad + 1; print('FAIL ' .. m) end end
local bag, H, CB, use, tips, crafted = {}, {}, {}, {}, {}, 0
local E = setmetatable({}, { __index = _G }); E._G = E
E.CreateThread = function(f) f() end; E.Wait = function() end; E.RegisterNetEvent = function(k, f) H[k] = f end; E.AddEventHandler = E.RegisterNetEvent
E.GetCurrentResourceName = function() return 'vorp_crafting' end; E.GetPlayerName = function() return 'x' end; E._U = function(s) return s end
E.GetResourceState = function() return 'started' end
E.TriggerClientEvent = function(k) if k == 'vorp:crafting' then crafted = crafted + 1 end end
local Inv = {}
function Inv:registerUsableItem(k, f) use[k] = f end
function Inv:closeInventory() end
function Inv:getItemDB(k) return { item = k } end
function Inv:canCarryItem() return true end
function Inv:addItem(_, k, c) bag[k] = (bag[k] or 0) + c end
function Inv:subItemById(_, id, _, _, c) assert((bag[id] or 0) >= (c or 1), 'took more than there was'); bag[id] = bag[id] - (c or 1) end
function Inv:getUserInventoryItems() local l = {}; for k, c in pairs(bag) do if c > 0 then l[#l + 1] = { id = k, name = k, count = c } end end return l end
E.exports = { vorp_inventory = Inv, sb_skills = { Add = function() end, Perk = function() return 1 end, Lucky = function() return true end },       -- always lucky: must not give free bars
    vorp_core = { GetCore = function() return { getUser = function() return { getUsedCharacter = { job = 'none' } } end, AddWebhook = function() end, NotifyObjective = function(_, m) tips[#tips + 1] = m end,
        NotifyRightTip = function(_, m) tips[#tips + 1] = m end, Callback = { Register = function(k, f) CB[k] = f end } } end } }
for _, f in ipairs { 'config.lua', 'herb_recipes.lua', 'gold_recipes.lua', 'server/server.lua' } do assert(loadfile(R .. f, 't', E))() end
local at, seen = {}, {}
for i, r in ipairs(E.Config.Crafting) do at[r.Text] = i; seen[r.Text] = (seen[r.Text] or 0) + 1 end
local N, B = 'Smelt a Gold Nugget', 'Smelt a Gold Bar'
ok(seen[N] == 1 and seen[B] == 1, 'names are their own')
local cat; for _, c in ipairs(E.Config.Categories) do cat = cat or c.ident == 'smelting' end; ok(cat, 'its own page in the menu')
local function can(text) local l; CB['vorp_crafting:Craftable'](1, function(v) l = v end); return l[at[text]] end
local function craft(text, c) E.source = 1; H['vorp:startcrafting']({ Text = text }, c) end
bag = { gold_flakes = 130 }; ok(can(N) == 0, 'not without a pot'); craft(N, 1); ok(bag.gold_flakes == 130 and not bag.gold_nugget, 'nor by asking the server')
bag.smelting_pot = 1; ok(can(N) == 10, 'ten at once with one pot: ' .. can(N)); ok(can(B) == 0, 'no bar yet')
craft(N, 10); ok(bag.gold_nugget == 10 and bag.gold_flakes == 10 and bag.smelting_pot == 1, 'ten nuggets, the pot stays')
ok(can(N) == 0 and can(B) == 1, 'now a bar'); craft(N, 1); ok(bag.gold_nugget == 10, 'ten flakes are too few')
craft(B, 2); ok(not bag.goldbar and bag.gold_nugget == 10, 'not two'); for _, q in ipairs { 0, -1, .5, 11, 'x' } do craft(B, q) end; ok(not bag.goldbar, 'nonsense')
craft(B, 1); ok(bag.goldbar == 1 and bag.gold_nugget == 0 and bag.smelting_pot == 1, 'a bar'); ok(crafted == 2, 'shown twice')
use.smelting_pot({ source = 1 }); ok(tips[#tips]:find('12 flakes') and tips[#tips]:find('10 nuggets'), 'the pot tells how')
bag = { meat = 5, seasoning = 5 }; craft('Spiced Meat', 2); ok(bag.spicedmeat == 3 and bag.meat == 3 and bag.seasoning == 3, 'cooking as before, with its lucky extra')
print(bad == 0 and ('all %d checks passed'):format(n) or ('%d of %d FAILED'):format(bad, n)); os.exit(bad == 0)

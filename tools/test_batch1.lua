-- Server checks for sb_farming, sb_moonshine, sb_wanted, sb_treasure. Run: lua test_batch1.lua
local A = 'E:/VORPCore-Fivem/server-data/resources/[addons]/'
local pass, fail = 0, 0
local function ok(c, m) if c then pass = pass + 1 else fail = fail + 1 print('FAIL ' .. m) end end
package.path = 'C:/Users/Jay/AppData/Local/Temp/claude/s/221319756679/scratchpad/?.lua;' .. package.path
json = require('minijson')
local V = {}
V.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, V) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end

local function world()
    local W = { handlers = {}, sent = {}, tips = {}, cash = 0, gold = 0, ostime = 1000000, kvp = {}, bag = {}, meta = {}, pos = vector3(0, 0, 0), timer = 0, db = {}, nextId = 1, usable = {}, claim = 1, piece = 7 }
    _G.RegisterNetEvent = function(n, f) W.handlers[n] = f end
    _G.AddEventHandler = function(n, f) W.handlers[n] = f end
    _G.RegisterCommand = function(n, f) W.handlers['/' .. n] = f end
    _G.TriggerClientEvent = function(n, src, ...) W.sent[#W.sent + 1] = { n, ... } end
    _G.GetPlayerPed = function() return 1 end
    _G.GetEntityCoords = function() return W.pos end
    _G.GetGameTimer = function() return W.timer end
    _G.GetResourceKvpString = function(k) return W.kvp[k] end
    _G.SetResourceKvp = function(k, v) W.kvp[k] = v end
    _G.DeleteResourceKvp = function(k) W.kvp[k] = nil end
    _G.GetResourceState = function(r) return (r == 'sb_settlement' or r == 'sb_wanted') and 'started' or 'missing' end
    _G.GetPlayers = function() return { '1' } end
    _G.CreateThread = function() end
    _G.GetCurrentResourceName = function() return 'test' end
    os.time = function() return W.ostime end
    local char = { charIdentifier = 9, money = 100, addCurrency = function(k, v) if k == 0 then W.cash = W.cash + v else W.gold = W.gold + v end end,
        removeCurrency = function(k, v) W.cash = W.cash - v end }
    W.char = char
    _G.MySQL = { ready = function(f) W.ready = f end, update = function() end,
        query = { await = function() return {} end }, insert = { await = function() local id = W.nextId W.nextId = id + 1 return id end } }
    local wantedAdds = {}
    W.wantedAdds = wantedAdds
    _G.exports = setmetatable({
        vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) W.tips[#W.tips + 1] = m end,
            getUser = function() return { getUsedCharacter = char } end } end },
        vorp_inventory = {
            getItemCount = function(_, _, _, i) return W.bag[i] or 0 end,
            subItem = function(_, _, i, n) if (W.bag[i] or 0) < n then return false end W.bag[i] = W.bag[i] - n return true end,
            addItem = function(_, _, i, n, m) W.bag[i] = (W.bag[i] or 0) + n if m then W.meta[i] = m end return true end,
            canCarryItem = function() return true end,
            getItem = function(_, _, i) if (W.bag[i] or 0) > 0 then return { id = i, metadata = W.meta[i] or {} } end end,
            subItemID = function(_, _, id, _, _, n) W.bag[id] = W.bag[id] - (n or 1) return true end,
            setItemMetadata = function(_, _, id, m) W.meta[id] = m end,
            registerUsableItem = function(_, name, cb) W.usable[name] = cb end,
            closeInventory = function() end,
        },
        sb_settlement = { ClaimAccess = function() return W.claim end, PieceNear = function() return W.piece end },
        sb_wanted = { Add = function(_, src, p, w) wantedAdds[#wantedAdds + 1] = { p, w } end },
    }, { __call = function(_, n, f) _G[n] = f end })
    return W
end
local function fire(W, n, ...) _G.source = 1 W.handlers[n](...) end

-- farming ------------------------------------------------------------------
do
    local W = world()
    dofile(A .. 'sb_farming/config.lua'); dofile(A .. 'sb_farming/server/main.lua'); W.ready()
    ok(W.usable.potatoseed and W.usable.wateringcan_empty, 'usable items')
    W.pos = vector3(10, 10, 101)
    fire(W, 'sb_farming:plant', 'potatoseed'); ok(W.tips[#W.tips]:find('no seeds'), 'needs a seed')
    W.bag.potatoseed = 3
    W.claim = nil; fire(W, 'sb_farming:plant', 'potatoseed'); ok(W.tips[#W.tips]:find('claim'), 'needs claim'); W.claim = 1
    fire(W, 'sb_farming:plant', 'junk'); fire(W, 'sb_farming:plant', 'potatoseed'); ok(W.bag.potatoseed == 2, 'planted')
    fire(W, 'sb_farming:plant', 'potatoseed'); ok(W.tips[#W.tips]:find('Too close'), 'spacing')
    W.pos = vector3(10, 10, 101)
    fire(W, 'sb_farming:tend', 1); ok(W.tips[#W.tips]:find('dry'), 'dry, no jug')
    W.ostime = W.ostime + 3600; fire(W, 'sb_farming:tend', 1); ok(W.tips[#W.tips]:find('0%%'), 'no growth while dry')
    W.bag.wateringcan = 1; fire(W, 'sb_farming:tend', 1); ok(W.meta.wateringcan.uses == 3, 'watered, jug 3 left')
    W.ostime = W.ostime + 10 * 60; fire(W, 'sb_farming:tend', 1); ok(W.tips[#W.tips]:find('33%%'), 'growing while wet: ' .. W.tips[#W.tips])
    W.ostime = W.ostime + 3 * 3600; fire(W, 'sb_farming:tend', 1); ok(W.meta.wateringcan.uses == 2, 'dry again, watered again')
    W.ostime = W.ostime + 5 * 60; fire(W, 'sb_farming:tend', 1); ok(W.tips[#W.tips]:find('83%%'), 'growth stopped while dry: ' .. W.tips[#W.tips])
    W.ostime = W.ostime + 30 * 60
    fire(W, 'sb_farming:tend', 1); ok((W.bag.potato or 0) >= 3 and (W.bag.potato or 0) <= 5, 'harvest ' .. tostring(W.bag.potato))
    fire(W, 'sb_farming:tend', 1); ok(W.bag.potato <= 5, 'gone after harvest')
    W.pos = vector3(50, 50, 101); W.bag.potatoseed = 1; fire(W, 'sb_farming:plant', 'potatoseed')
    W.pos = vector3(90, 90, 101); fire(W, 'sb_farming:tend', 2); ok(W.bag.potatoseed == 0 and not W.tips[#W.tips]:find('watered'), 'tend from far ignored')
    W.pos = vector3(50, 50, 101); W.meta.wateringcan = { uses = 1 }; W.ostime = W.ostime + 3600; fire(W, 'sb_farming:tend', 2)
    ok(W.bag.wateringcan == 0 and W.bag.wateringcan_empty == 1, 'last water empties the jug')
    fire(W, 'sb_farming:fill'); ok(W.bag.wateringcan == 1 and W.bag.wateringcan_empty == 0 and W.meta.wateringcan.uses == 4, 'fill jug')
end

-- moonshine ----------------------------------------------------------------
do
    local W = world()
    dofile(A .. 'sb_moonshine/config.lua'); dofile(A .. 'sb_moonshine/server/main.lua')
    fire(W, 'sb_moonshine:use'); ok(W.tips[#W.tips]:find('still need'), 'missing ingredients')
    W.bag.corn, W.bag.sugar, W.bag.wateringcan = 5, 2, 1
    fire(W, 'sb_moonshine:use'); ok(W.bag.corn == 0 and W.bag.sugar == 0 and W.bag.wateringcan_empty == 1, 'brew started')
    fire(W, 'sb_moonshine:use'); ok(W.tips[#W.tips]:find('bubbling'), 'still brewing')
    W.ostime = W.ostime + 6 * 60; fire(W, 'sb_moonshine:use'); ok(W.bag.moonshine == 3, 'bottled')
    W.piece = nil; W.bag.corn, W.bag.sugar, W.bag.wateringcan = 5, 2, 1; fire(W, 'sb_moonshine:use'); ok(W.bag.corn == 5, 'no still near')
    W.pos = Config.Fences[1].at; W.bag.moonshine = 30
    for _ = 1, 3 do fire(W, 'sb_moonshine:sell') end
    ok(W.cash == 60 and W.bag.moonshine == 10, 'sold up to hour cap: $' .. W.cash)
    W.pos = vector3(0, 0, 0); fire(W, 'sb_moonshine:sell'); ok(W.bag.moonshine == 10, 'no fence near')
    local seen = 0
    for i = 1, 400 do W.ostime = W.ostime + 3600; W.pos = Config.Fences[2].at; W.bag.moonshine = 1; fire(W, 'sb_moonshine:sell') end
    seen = #W.wantedAdds
    ok(seen > 30 and seen < 95, 'seen about 15%: ' .. seen)
end

-- wanted -------------------------------------------------------------------
do
    local W = world()
    dofile(A .. 'sb_wanted/config.lua'); dofile(A .. 'sb_wanted/server/main.lua')
    ok(TierOf(0)[2] == 'Clean' and TierOf(30)[2] == 'Known Outlaw' and TierOf(100)[2] == 'Most Wanted', 'tiers')
    fire(W, 'sb_wanted:kill', false); ok(PriceFactor(1) == 1 and Tier(1) == 'Clean', 'one murder: still clean (8 pts)')
    W.timer = 1000; fire(W, 'sb_wanted:kill', true); ok(Tier(1) == 'Clean', 'too fast ignored')
    W.timer = 5000; fire(W, 'sb_wanted:kill', true); ok(Tier(1) == 'Petty Criminal', 'lawman kill')
    for i = 1, 10 do W.timer = W.timer + 3000; fire(W, 'sb_wanted:kill', true) end
    ok(Tier(1) == 'Most Wanted' and PriceFactor(1) == 1.5, 'most wanted')
    Add(1, 999, 'x'); ok(json.decode(W.kvp['w:9']).points == Config.Max, 'capped')
    Add(1, -5); Add(1, 0/0); ok(json.decode(W.kvp['w:9']).points == Config.Max, 'junk ignored')
    W.pos = vector3(0, 0, 0); fire(W, 'sb_wanted:pay'); ok(json.decode(W.kvp['w:9']).points == Config.Max, 'pay far away')
    W.pos = Config.Offices[1].at; W.char.money = 10; fire(W, 'sb_wanted:pay'); ok(json.decode(W.kvp['w:9']).points == Config.Max, 'cannot afford')
    W.char.money = 1000; W.cash = 1000; fire(W, 'sb_wanted:pay'); ok(json.decode(W.kvp['w:9']).points == 0 and W.cash == 1000 - Config.Max * 1.5, 'fine paid')
end

-- treasure -----------------------------------------------------------------
do
    local W = world()
    dofile(A .. 'sb_treasure/config.lua'); dofile(A .. 'sb_treasure/server/main.lua')
    ok(#Config.Camps >= 40 and #Config.Towns >= 10, 'camps and towns')
    for _ = 1, 50 do GiveMap(1) end
    local m = W.meta.treasure_map
    ok(m and m.x and m.clue and m.clue:find('paces'), 'map has spot and clue: ' .. tostring(m and m.clue))
    exports.vorp_inventory.getItemByMainId = function() return { id = 'treasure_map', metadata = W.meta.treasure_map } end
    W.usable.treasure_map({ source = 1, item = { id = 'treasure_map', metadata = m } })
    W.pos = vector3(m.x + 30, m.y, m.z); fire(W, 'sb_treasure:dig'); ok(W.tips[#W.tips]:find('Nothing'), 'too far to dig')
    W.pos = vector3(m.x + 1, m.y, m.z); fire(W, 'sb_treasure:dig'); W.timer = W.timer + 3000; fire(W, 'sb_treasure:dug'); ok(W.bag.treasure_map == 50, 'too quick')
    fire(W, 'sb_treasure:dig'); W.timer = W.timer + Config.DigSeconds * 1000; fire(W, 'sb_treasure:dug')
    ok(W.bag.treasure_map >= 49 and W.cash >= 15 and W.cash <= 60, 'dug up: $' .. W.cash)
    fire(W, 'sb_treasure:dug'); ok(W.cash <= 60, 'no second chest')
end
print(('%d passed, %d failed'):format(pass, fail))

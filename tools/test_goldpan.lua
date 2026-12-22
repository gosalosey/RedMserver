-- lua test_goldpan.lua "<sb_goldpan folder>" : the real server and client scripts against a made-up river
local ROOT, checks = arg[1], 0
local V = {}; V.__index = V
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
local function ok(v, m) checks = checks + 1; if not v then error('FAILED: ' .. m, 2) end end
local clock, threads = 0, {}
local function step(t)
    local good, w = coroutine.resume(t.co); if not good then error(debug.traceback(t.co, w)) end
    if coroutine.status(t.co) == 'dead' then t.dead = true else t.at = clock + math.max(w or 0, 1) end
end
local function go(f) local t = { co = coroutine.create(f), at = clock }; threads[#threads + 1] = t; step(t) end
local function run(ms) local stop = clock + ms
    while clock < stop do clock = clock + 16
        for _, t in ipairs({ table.unpack(threads) }) do if not t.dead and t.at <= clock then step(t) end end
        for i = #threads, 1, -1 do if threads[i].dead then table.remove(threads, i) end end
    end
end
local me = { at = vector3(0, 0, 1), items = {}, level = .2 }
local H, C, tips, nui, use = {}, {}, {}, {}, nil
local S = setmetatable({}, { __index = _G })
S.GetResourceState = function() return 'missing' end
S.GetGameTimer, S.print, S.GetPlayerPed = function() return clock end, function() end, function() return 1 end
S.GetEntityCoords, S.GetCurrentResourceName = function() return me.at end, function() return 'sb_goldpan' end
local Inv = {}
function Inv:getItem(_, i) return (me.items[i] or 0) > 0 and { id = 1, metadata = me.meta or {} } or nil end
function Inv:canCarryItem(_, _, n) return not me.room or n <= me.room end
function Inv:addItem(_, i, n) me.items[i] = (me.items[i] or 0) + n; return true end
function Inv:subItem(_, i, n) me.items[i] = me.items[i] - n; me.meta = nil end
function Inv:setItemMetadata(_, _, m) me.meta = m end
function Inv:registerUsableItem(_, f) use = f end
function Inv:closeInventory() end
S.exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) tips[#tips + 1] = m end } end }, vorp_inventory = Inv }
S.RegisterNetEvent = function(k, f) H[k] = f end; S.AddEventHandler = S.RegisterNetEvent
S.TriggerClientEvent = function(k, _, ...) local a = table.pack(...); go(function() coroutine.yield(30); C[k](table.unpack(a, 1, a.n)) end) end
local function server(k, ...) S.source = 1; H[k](...) end
local key, move, anim, prop = false, false, nil, nil
local E = setmetatable({}, { __index = function(_, k) local v = rawget(_G, k); if v ~= nil then return v end; if type(k) == 'string' and k:match('^%u%l%a+$') then return function() end end end })
E.joaat, E.GetGameTimer, E.Wait, E.CreateThread, E.PlayerPedId = function(s) return s end, S.GetGameTimer, function(m) coroutine.yield(m or 0) end, go, function() return 1 end
E.GetEntityCoords = S.GetEntityCoords
E.IsPedOnFoot = function() return not me.horse and 1 or false end; E.IsEntityInWater = function() return me.wet and 1 or false end
E.IsPedSwimming = function() return me.swim == true end; E.IsNuiFocused = function() return me.menu == true end
E.GetInteriorFromEntity = function() return 0 end; E.GetEntitySubmergedLevel = function() return me.level end
E.HasModelLoaded = function() return true end; E.HasAnimDictLoaded = E.HasModelLoaded
E.CreateObject = function() prop = 9; return 9 end; E.DeleteObject = function() prop = nil end; E.DoesEntityExist = function(e) return e == prop end
E.TaskPlayAnim = function(_, _, c) anim = c end; E.ClearPedTasks = function() anim = nil end
E.IsRawKeyPressed = function(k) assert(k == 0x47); local v = key; key = false; return v end
E.IsControlJustPressed = function(_, k) if k == 0x8FD015D8 then local v = move; move = false; return v end return false end
local state
E.SendNUIMessage = function(m) if m.action == 'aim' then state = m.state end; nui[#nui + 1] = m end
E.TriggerEvent = function(k, m) if k == 'vorp:TipRight' then tips[#tips + 1] = m end end
E.TriggerServerEvent = function(k, ...) local a = table.pack(...); go(function() coroutine.yield(30); server(k, table.unpack(a, 1, a.n)) end) end
E.RegisterNetEvent = function(k, f) C[k] = f end; E.AddEventHandler = function() end
local offering; E.exports = setmetatable({}, { __call = function(_, k, f) if k == 'offering' then offering = f end end })
for _, w in ipairs({ S, E }) do for _, f in ipairs({ 'config.lua', w == S and 'server/main.lua' or 'client/main.lua' }) do go(assert(loadfile(ROOT .. '/' .. f, 't', w))) end end
local function flakes() return me.items.gold_flakes or 0 end

local EMPTY = S.Config.Empty; S.Config.Empty = 0           -- luck out of the way until the end
run(2000); ok(not state, 'dry land: nothing')
me.wet = true; run(2000); ok(state ~= 'ready', 'no pan: nothing')
key = true; run(500); ok(not anim, 'no pan: G does nothing'); key = false
me.items.goldpan = 1; run(3500); ok(state == 'ready', 'a pan in the satchel: message')
me.level = .8; run(500); ok(state == 'deep', 'too deep'); key = true; run(500); ok(not anim, 'too deep: no panning'); key = false; me.level = .2; run(500)
me.menu = true; run(500); ok(state == 'off', 'menu open'); me.menu = false; run(500)
me.horse = true; run(600); ok(state == 'off', 'on a horse'); me.horse = false; run(800); ok(state == 'ready', 'back')
key = true; run(500); ok(anim == 'panning_idle' and prop and state == 'off', 'panning'); run(4000); ok(flakes() == 0 and anim, 'not yet paid')
run(1200); ok(flakes() >= 1 and flakes() <= 3 and not anim and not prop, 'paid'); ok(me.meta.durability == 99, 'worn by one'); run(300); ok(state == 'ready', 'again at once')
local f = flakes(); key = true; run(2000); move = true; run(300); ok(not anim and not prop, 'walking stops it'); run(6000); ok(flakes() == f and me.meta.durability == 99, 'stopped: no pay, no wear')
-- cheating
server('sb_goldpan:finish'); ok(flakes() == f, 'finish without start')
server('sb_goldpan:start'); server('sb_goldpan:finish'); ok(flakes() == f, 'at once')
run(600); server('sb_goldpan:start'); run(5200); server('sb_goldpan:finish'); local g = flakes(); ok(g > f, 'in time'); server('sb_goldpan:finish'); ok(flakes() == g, 'twice')
run(600); server('sb_goldpan:start'); run(5200); me.at = vector3(50, 0, 1); server('sb_goldpan:finish'); ok(flakes() == g, 'somewhere else'); me.at = vector3(0, 0, 1)
run(600); me.room = 1; server('sb_goldpan:start'); run(5200); server('sb_goldpan:finish'); ok(flakes() == g, 'full satchel'); me.room = nil
-- wears out: only one of two pans goes
me.items.goldpan, me.meta = 2, { durability = 1 }; run(600); use({ source = 1 }); run(6000); ok(me.items.goldpan == 1, 'one pan broke, the other is still there')
me.items.goldpan, me.meta = 1, { durability = 1 }; run(600); key = true; run(6500); ok(me.items.goldpan == 0 and state == 'off', 'last pan gone, message gone')
me.wet = false; run(500); use({ source = 1 }); run(100); ok(tips[#tips] == 'Walk into some water first.', 'on land')
-- pay
me.items = { goldpan = 1 }; me.meta = nil; for _ = 1, 3000 do me.meta = nil; run(5600 - 5584); clock = clock + 600; server('sb_goldpan:start'); clock = clock + 5000; server('sb_goldpan:finish') end
ok(flakes() > 5700 and flakes() < 6300, 'two flakes a pan')
S.Config.Empty = EMPTY; me.items = { goldpan = 1 }; nui = {}; local none, N = 0, 20000
for _ = 1, N do me.meta = nil; clock = clock + 600; server('sb_goldpan:start'); clock = clock + 5000; local b = flakes(); server('sb_goldpan:finish'); if flakes() == b then none = none + 1 end; if _ % 50 == 0 then run(64) end end
run(200); ok(none / N > .13 and none / N < .17, 'empty pans: ' .. none / N)
local said; for _, m in ipairs(nui) do if m.empty then said = true; ok(#m.got == 0, 'empty is empty') end end; ok(said, 'says there was nothing')
ok(not me.items.gold_nugget and not me.items.goldbar, 'flakes are the only gold')
local gems = (me.items.ruby or 0) + (me.items.emerald or 0) + (me.items.diamond or 0); ok(gems > 14 and gems < 70, 'gems in 20000 pans: ' .. gems); print('one gem in ' .. N // gems .. ' pans')
local cash = (flakes() * .25 + (me.items.ruby or 0) * 80 + (me.items.emerald or 0) * 60 + (me.items.diamond or 0) * 120) / N
print(checks .. ' checks passed; $' .. cash .. ' a pan')

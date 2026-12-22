-- lua test_gather.lua "<sb_gather folder>" : the real server and client scripts in a small made-up world
local ROOT = arg[1]
local V = {}; V.__index = V; V.__name = 'vector3'
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
V.__sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end
V.__add = function(a, b) return vector3(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__mul = function(a, k) return vector3(a.x * k, a.y * k, a.z * k) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local checks = 0
local function ok(v, m) checks = checks + 1; if not v then error('FAILED: ' .. m, 2) end end
local clock, threads = 0, {}
local function step(t)
    local good, w = coroutine.resume(t.co)
    if not good then error(debug.traceback(t.co, w)) end
    if coroutine.status(t.co) == 'dead' then t.dead = true else t.at = clock + math.max(w or 0, 1) end
end
local function go(f) local t = { co = coroutine.create(f), at = clock }; threads[#threads + 1] = t; step(t) end
local function run(ms)
    local stop = clock + ms
    while clock < stop do
        clock = clock + 16
        for _, t in ipairs({ table.unpack(threads) }) do if not t.dead and t.at <= clock then step(t) end end
        for i = #threads, 1, -1 do if threads[i].dead then table.remove(threads, i) end end
    end
end
local function hash(s) local h = 5381; for i = 1, #s do h = (h * 33 + s:lower():byte(i)) & 0xFFFFFFFF end return h end

local me = { at = vector3(0, 0, 1), head = 0.0, items = {}, meta = nil }
local H, C, tips, nui, usable = {}, {}, {}, {}, {}
local S = setmetatable({ _G = false }, { __index = _G })
S.GetResourceState = function() return 'missing' end
S.joaat, S.GetGameTimer, S.print = hash, function() return clock end, function() end
S.os = { time = function() return 1000 + clock // 1000 end }
S.GetPlayerPed = function() return 1 end; S.GetEntityCoords = function() return me.at end
local kv = {}; S.GetResourceKvpString = function(k) return kv[k] end; S.SetResourceKvp = function(k, v) kv[k] = v end
S.GetCurrentResourceName = function() return 'sb_gather' end
local Inv = {}
function Inv:getItem(_, i) return (me.items[i] or 0) > 0 and { id = 1, metadata = me.meta or {} } or nil end
function Inv:canCarryItem(_, _, n) return not me.room or n <= me.room end
function Inv:addItem(_, i, n) assert(math.type(n) == 'integer' and n > 0); me.items[i] = (me.items[i] or 0) + n; return true end
function Inv:subItem(_, i, n) me.items[i] = me.items[i] - n end
function Inv:setItemMetadata(_, _, m) me.meta = m end
function Inv:registerUsableItem(i, f) usable[i] = f end
function Inv:closeInventory() end
S.exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) tips[#tips + 1] = m end } end }, vorp_inventory = Inv }
S.RegisterNetEvent = function(k, f) H[k] = f end; S.AddEventHandler = function(k, f) H['on:' .. k] = f end
S.TriggerClientEvent = function(k, _, ...) local a = table.pack(...); go(function() coroutine.yield(30); C[k](table.unpack(a, 1, a.n)) end) end
local function server(k, ...) local a = table.pack(...); go(function() S.source = 1; H[k](table.unpack(a, 1, a.n)) end) end

-- the world: an oak with a thick trunk, a sapling no ray can hit, a rock 10 m wide, a lamp post
local things = {
    [10] = { model = 'p_tree_engoak_01_lg', at = vector3(0, 10, 0), r = 1.3 }, [11] = { model = 'p_tree_birch_01_sapling', at = vector3(20, 0, 0), r = 0 },
    [12] = { model = 'alp_rock_03', at = vector3(50, 0, 0), r = 5 }, [13] = { model = 'p_lampstreet01x', at = vector3(-20, 0, 0), r = .2 },
    [14] = { model = 'p_tree_lodgepole_03', at = vector3(0, 100, 0), r = .4 },
}
local keys, down, swingAt, anim, prop, quiet, silentHits = {}, {}, nil, nil, nil, false, false
local E = setmetatable({}, { __index = function(_, k)
    local v = rawget(_G, k); if v ~= nil then return v end
    if type(k) == 'string' and k:match('^%u%l%a+$') then return function() return nil end end
end })
E.joaat, E.GetGameTimer, E.Wait, E.CreateThread = hash, S.GetGameTimer, function(ms) coroutine.yield(ms or 0) end, go
E.Citizen = { ResultAsInteger = function() end, InvokeNative = function(h, a, b)
    if h == 0x59B57C4B06531E1E then E.set = {}; for e, t in pairs(things) do if #(t.at - a) < b + .01 then table.insert(E.set, e) end end return #E.set end
    if h == 0x43AD8FC02B429D33 then return me.town and hash(me.town) or false end
end }
E.CreateItemset = function() return 1 end; E.GetIndexedItemInItemset = function(i) return E.set[i + 1] end
E.PlayerPedId = function() return 1 end
E.GetEntityCoords = function(e) return e == 1 and me.at or things[e] and things[e].at or me.at end
E.GetEntityHeading = function() return me.head end; E.SetEntityHeading = function(_, h) me.head = h end
E.GetEntityModel = function(e) return things[e] and hash(things[e].model) or 0 end
E.DoesEntityExist = function(e) return things[e] ~= nil or e == prop end
for _, n in ipairs({ 'IsPedOnMount', 'IsPedInAnyVehicle', 'IsEntityDead', 'IsPedSwimming', 'IsPedClimbing', 'IsPedFalling', 'IsPedRagdoll', 'IsNuiFocused', 'IsPauseMenuActive', 'UiPromptHasStandardModeCompleted' }) do E[n] = function() return me[n] == true end end
E.HasModelLoaded = function() return true end; E.HasAnimDictLoaded = E.HasModelLoaded; E.HasNamedPtfxAssetLoaded = E.HasModelLoaded
E.CreateObject = function() prop = 99; return 99 end; E.DeleteObject = function() prop = nil end
E.GetModelDimensions = function(h) if h == hash('p_axe02x') then return vector3(-.1, -.1, -.1), vector3(.1, .1, .8) end return vector3(-5, -5, -2), vector3(5, 5, 3) end
E.GetOffsetFromEntityGivenWorldCoords = function(e, x, y, z) return vector3(x, y, z) - things[e].at end
E.GetAnimDuration = function() return 1.2 end
local ck = {}; E.GetResourceKvpString = function(k) return ck[k] end; E.SetResourceKvp = function(k, v) ck[k] = v end
E.GetEntityAnimCurrentTime = function() local t = swingAt and clock - swingAt - 96 or 0; return t > 0 and t < 1200 and t / 1200 or 0.0 end        -- starts 96 ms after it was asked
E.TaskPlayAnim = function(_, _, clip) anim = clip; swingAt = clock end
E.ClearPedTasks = function() anim = nil end
E.TaskGoStraightToCoord = function(_, x, y) me.at = vector3(x, y, me.at.z) end
-- the head of the axe: quicker and quicker until 800 ms, then it sticks in the wood
E.GetOffsetFromEntityInWorldCoords = function()     -- up quickly, a stop at the top, then down and into the wood at 800 ms
    if quiet or not swingAt then return vector3(0, 0, 0) end
    local t = math.max(0, math.min(clock - swingAt - 96, 800))
    if t < 250 then return vector3(0, 1.4 * t / 250, 0) elseif t < 400 then return vector3(0, 1.4, 0) end
    return vector3(0, 1.4 - 2.2 * ((t - 400) / 400) ^ 2, 0)
end
E.StartExpensiveSynchronousShapeTestLosProbe = function(...) E.r = { ... }; return 1 end
E.GetShapeTestResult = function()
    local q = E.r
    for i = 0, 60 do
        local x, y, z = q[1] + (q[4] - q[1]) * i / 60, q[2] + (q[5] - q[2]) * i / 60, q[3] + (q[6] - q[3]) * i / 60
        for e, t in pairs(things) do if t.r > 0 and math.sqrt((x - t.at.x) ^ 2 + (y - t.at.y) ^ 2) < t.r then return 2, 1, vector3(x, y, z), vector3(0, 0, 0), silentHits and 0 or e end end
    end
    return 2, 0, vector3(0, 0, 0), vector3(0, 0, 0), 0
end
E.IsDisabledControlJustPressed = function(_, k) local v = keys[k]; keys[k] = nil; return v == true end
E.IsControlPressed = function(_, k) return down[k] == true end
E.VarString = function(_, _, s) return s end; E.GetRandomIntInRange = function() return 1 end
local shown
E.print = function(s) assert(type(s) == 'string'); E.said = s end
E.SendNUIMessage = function(m) if m.action == 'hit' then E.hitAt = clock - swingAt elseif m.action == 'aim' then E.glint = m.glint end if m.action == 'aim' then E.aimOn = m.text ~= nil elseif m.action == 'work' then ok(not E.aimOn, 'walk-up message hidden while working') end if m.action == 'aim' then E.text = m.text or E.text; shown = m.name or shown end; nui[#nui + 1] = m end
E.TriggerEvent = function(_, m) tips[#tips + 1] = m end
E.TriggerServerEvent = server
local lights, started = {}, 0                           -- the specks: handle -> place
E.StartParticleFxLoopedAtCoord = function(_, x, y, z) started = started + 1; lights[started] = vector3(x, y, z); return started end
E.StopParticleFxLooped = function(h) assert(lights[h]); lights[h] = nil end
E.GetGroundZFor_3dCoord = function() return 1, 0.0 end
local function glow(p, reach) local n = 0; for _, l in pairs(lights) do if math.sqrt((l.x - p.x) ^ 2 + (l.y - p.y) ^ 2) < reach then n = n + 1 end end return n end
E.RegisterNetEvent = function(k, f) C[k] = f end; E.AddEventHandler = function() end; E.GetCurrentResourceName = S.GetCurrentResourceName
for _, w in ipairs({ S, E }) do for _, f in ipairs({ 'shared/catalog.lua', 'config.lua', w == S and 'server/main.lua' or 'client/main.lua' }) do local c = assert(loadfile(ROOT .. '/' .. f, 't', w)); go(c) end end
E.Config.Debug = true
local LMB = 0x07B8BEAF
local function count(a) local n = 0; for _, m in ipairs(nui) do if m.action == a then n = n + 1 end end return n end
local function lastMsg(a) for i = #nui, 1, -1 do if nui[i].action == a then return nui[i] end end end
local function total() local n = 0; for k, v in pairs(me.items) do if k ~= 'hatchet' and k ~= 'pickaxe' then n = n + v end end return n end

-- the catalog
local n = { tree = 0, rock = 0 }
for kind, l in pairs(S.Catalog) do for _, e in pairs(l) do n[kind] = n[kind] + 1; ok(S.Config.Yields[e.class] and S.Config.Strikes[e.size] and S.Config.SizeFactor[e.size], e.name) end end
ok(n.tree == 354 and n.rock == 512, 'all of them: ' .. n.tree .. ' ' .. n.rock)
for _, y in pairs(S.Config.Yields) do for _, l in pairs(y) do for _, v in ipairs(l) do ok(S.Config.Labels[v[1]], v[1]) end end end

-- an oak with a trunk of 2.6 m: the old script never saw it
me.items.hatchet = 1
me.at = vector3(0, 7.2, 1); run(1500); ok(not shown, 'nothing without the axe in hand')
usable.hatchet({ source = 1 }); run(1500); ok(prop and shown == 'Oak' and E.text == 'Chop', 'sees the oak: ' .. tostring(shown))
keys[LMB] = true; run(1500); ok(lastMsg('work') and lastMsg('work').need == 8 and anim, 'at work with one click')
ok(math.abs(math.sqrt(me.at.x ^ 2 + (me.at.y - 8.7) ^ 2) - 1.15) < .3 and (me.head < 1 or me.head > 359), 'stands right and faces it: ' .. me.head)
local t0 = clock; run(40000)
ok(count('hit') == 8 and count('done') == 1, 'eight strikes without clicking: ' .. count('hit')); ok(me.items.hwood >= 11 and me.items.wood >= 4, 'a big oak gives hard wood: ' .. me.items.hwood)
ok(me.meta.durability == 99, 'the axe wears'); ok(E.text == 'Nothing left here', 'and says it is empty')
local had = total(); keys[LMB] = true; run(3000); keys[LMB] = nil; ok(total() == had and count('work') == 1, 'not again')
server('sb_gather:start', 'tree', vector3(0, 10, 0), hash('p_tree_engoak_01_lg')); run(300); server('sb_gather:strike', true); run(300); ok(total() == had, 'nor by asking the server')

-- clean strikes: half the swings
me.at = vector3(0, 98.4, 1); me.head = 0.0; shown = nil; nui = {}; run(500); ok(shown == 'Lodgepole Pine' and E.text == 'Chop', 'a pine')
silentHits = true; run(400); ok(shown == 'Lodgepole Pine', 'also when the ray does not say what it hit'); silentHits = false
keys[LMB] = true
for _ = 1, 900 do run(16); keys[LMB] = nil; if swingAt and anim == 'pre_swing_trans_after_swing' and clock - swingAt > 872 and clock - swingAt < 889 then keys[LMB] = true end; if count('done') > 0 then break end end
ok(count('clean') == 3 and count('hit') == 3, 'three clean strikes instead of six: ' .. count('clean') .. ' of ' .. count('hit'))
ok(me.items.wood >= 15, 'soft wood')

-- walking away, and coming back to a half done one
run(4000); me.at = vector3(19.2, 0, 1); me.head = 270.0; nui = {}; keys = {}; run(500); ok(shown == 'Birch', 'a sapling no ray hits: ' .. tostring(shown))
keys[LMB] = true; run(3800); local hits = count('hit'); ok(hits >= 1 and hits < 4, 'some strikes: ' .. hits)
down[0x8FD015D8] = true; run(300); down[0x8FD015D8] = nil; run(200); ok(not anim and lastMsg('rest') and count('done') == 0, 'walked off')
keys[LMB] = true; run(1500); ok(lastMsg('work').left < 4, 'it remembers: ' .. lastMsg('work').left); run(15000); ok(count('done') == 1, 'finished later')

-- a rock ten metres wide, in two places
usable.pickaxe({ source = 1 }); me.items.pickaxe = 1; run(600)
me.at = vector3(43.8, 0, 1); me.head = 270.0; nui = {}; run(500); ok(shown == 'Mountain Rock' and E.text == 'Mine', 'rock: ' .. tostring(shown))
keys[LMB] = true; run(25000); ok(count('done') == 1 and me.items.rock >= 7 and me.items.iron >= 6, 'rock and iron'); ok(E.text == 'Nothing left here', 'this spot is done')
me.at = vector3(50, -6.2, 1); me.head = 0.0; run(500); ok(E.text == 'Mine', 'the other side is not')
quiet = true; nui = {}; keys[LMB] = true; run(25000); ok(count('done') == 1, 'also when the blow cannot be measured'); quiet = false

-- the specks
local gone = E.said; me.at = vector3(50, 15, 1); run(1500); ok(glow(things[12].at, 6) == 1 and glow(things[11].at, 3) == 0, 'the rock glows for a pickaxe, the birch does not')
local s0 = started; run(5000); ok(started == s0, 'and is not lit again and again')
me.at = vector3(43.8, 0, 1); run(1500); ok(glow(vector3(44.7, 0, 0), 1) == 0, 'not where it was just mined')
C['sb_gather:tool']('rock'); run(1500); ok(next(lights) == nil, 'dark without a tool')
C['sb_gather:tool']('tree'); me.at = vector3(0, 80, 1); run(1500); ok(glow(things[14].at, 2) == 0, 'not a tree that was just chopped')
clock = clock + 31 * 60000; run(1500); ok(glow(things[14].at, 2) == 1, 'again when it has grown back')
for _, l in pairs(lights) do ok(l.y < 100 and l.z > .5 and l.z < 2.5, 'on the side you see, at a height you see') end
me.at = vector3(0, 120, 1); run(1500); ok(glow(things[14].at, 2) == 1, 'one speck, not two'); for _, l in pairs(lights) do ok(l.y > 100, 'moves round with you') end
me.town = 'Valentine'; run(1500); ok(next(lights) == nil, 'not in town'); me.town = nil
me.at = vector3(500, 0, 1); run(1500); ok(next(lights) == nil, 'nothing left burning'); ok(not (E.said or ''):find('specks: .*:%d'), 'no error: ' .. tostring(E.said))
C['sb_gather:tool']('tree'); me.at = vector3(50, -6.2, 1); run(700)

-- cheating
had = total()
for i = 1, 40 do server('sb_gather:strike', true); run(50) end; ok(total() == had, 'no job, no strikes')
server('sb_gather:start', 'tree', vector3(500, 0, 0), hash('p_tree_oak_01')); run(500); server('sb_gather:strike', true); run(300); ok(total() == had, 'not from afar')
for _, a in ipairs({ { 'x' }, { 'tree' }, { 'tree', 5, 5 }, { 'tree', vector3(0 / 0, 0, 0), 1 }, { 'tree', {}, {} }, { 'tree', me.at, hash('p_lampstreet01x') } }) do run(500); server('sb_gather:start', table.unpack(a)); server('sb_gather:strike', true) end; run(300); ok(total() == had, 'nothing odd')
run(500); server('sb_gather:start', 'rock', me.at, hash('alp_rock_02')); run(50); for _ = 1, 10 do server('sb_gather:strike', true); run(40) end; ok(total() == had, 'not faster than a man can swing')
H['on:playerDropped'] = H['on:playerDropped']; server('sb_gather:stop')
-- full, broken, town
me.at = vector3(0, 8.0, 1); run(31 * 60000); me.room = 0; server('sb_gather:start', 'tree', vector3(0, 10, 0), hash('p_tree_engoak_01_lg')); run(300); ok(tips[#tips]:find('too full'), 'full'); me.room = nil
C['sb_gather:tool']('tree'); run(600); me.meta = { durability = 1 }; me.head = 0.0; nui = {}; keys[LMB] = true; run(30000)
ok(count('done') == 1 and me.items.hatchet == 0 and not prop, 'grown back after half an hour; the worn axe breaks after paying out')
me.items.hatchet = 1; me.town = 'Valentine'; me.at = vector3(0, 98.4, 1); C['sb_gather:tool']('tree'); run(1000); nui = {}; keys[LMB] = true; run(3000); ok(E.text == 'Not in town' and count('work') == 0, 'not in town')
me.at = vector3(-20, -1.2, 1); E.said = nil; run(3000); ok(E.said:find('nothing at'), 'writes down what it sees'); me.IsPedOnMount = true; run(400); ok(not prop, 'put away on a horse')
ok(math.abs(E.hitAt - 896) < 40 or quiet, 'the sound comes with the blow: ' .. E.hitAt)
-- rich spots
me.IsPedOnMount = nil; me.town = nil; me.meta = nil; me.items = { hatchet = 1, pickaxe = 1 }
local function look(kind)                               -- walks the map as a player would, asking at every step
    local found, n = nil, 0
    for x = -3000, 3000, 30 do for y = -3000, 3000, 30 do
        n = n + 1; clock = clock + 300; me.at = vector3(x, y, 1); local got
        local was = S.TriggerClientEvent; S.TriggerClientEvent = function(k) if k == 'sb_gather:rich' then got = true end end
        S.source = 1; H['sb_gather:feel'](kind, vector3(x, y, 0)); S.TriggerClientEvent = was
        if got then found = found or {}; found[#found + 1] = vector3(x, y, 0) end
    end end
    return found, #found / n
end
local trees, a = look('tree'); local rocks, b = look('rock')
ok(a > .03 and a < .07 and b > .05 and b < .1, ('share of the map: %.3f %.3f'):format(a, b))
S.TriggerClientEvent = (function(old) return function(k, src, ...) if k == 'sb_gather:rich' then E.leak = true end return old(k, src, ...) end end)(S.TriggerClientEvent)
me.at = vector3(5000, 5000, 1); clock = clock + 300; server('sb_gather:feel', 'rock', rocks[1]); ok(not E.leak, 'not told from afar')
local function mine(kind, model, p)
    me.at = vector3(p.x, p.y, 1); clock = clock + 60 * 60000 % 1000 + 1000; server('sb_gather:start', kind, p, hash(model))
    for _ = 1, 9 do clock = clock + 800; server('sb_gather:strike', false) end
end
local function gems(p, times, reset) me.items = { pickaxe = 1 }; me.meta = nil
    for i = 1, times do me.meta = nil; if reset then clock = clock + 31 * 60000 end; mine('rock', 'alp_rock_03', vector3(p.x, p.y, 0)) end
    return (me.items.diamond or 0), (me.items.emerald or 0) end
local poor; for x = 0, 3000, 30 do local near = false; for _, r in ipairs(rocks) do if (r.x - x) ^ 2 + r.y ^ 2 < 100 ^ 2 then near = true end end; if not near then poor = vector3(x, 0, 0) break end end
S.Config.RichHours = 1e6; look('rock'); S.Config.Rich.rock.jobs = 1e9; rocks = look('rock')
local d, e = gems(rocks[1], 2000, true); ok(d > 14 and d < 50 and e > 22 and e < 62, 'rich rock: ' .. d .. ' diamonds, ' .. e .. ' emeralds in 2000')
S.Config.Rich.rock.one = 1e9; local d2, e2 = gems(rocks[1], 2000, true); ok(d2 < 15 and e2 < 30, 'ordinary rock: ' .. d2 .. ' ' .. e2)
S.Config.Rich.rock.one, S.Config.Rich.rock.jobs = 6, 12; tips = {}; gems(rocks[#rocks], 12, true)
local dry = false; for _, m in ipairs(tips) do if m == S.Config.Rich.rock.dry then dry = true end end; ok(dry, 'worked out after 12')
E.leak = nil; clock = clock + 400; me.at = rocks[#rocks]; server('sb_gather:feel', 'rock', rocks[#rocks]); ok(not E.leak, 'and then nothing special any more')
print(('all %d checks passed; a pine takes %d strikes, or 3 clean ones'):format(checks, S.Config.Strikes[2]))

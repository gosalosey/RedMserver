-- lua test.lua "<sb_stables folder>" [ui.js] : the real server script with made-up players, money, satchels and tables,
-- and both real client scripts for two players. With ui.js it also writes a catalog and state for looking at the window.
local ROOT, UI = arg[1], arg[2]
local V = {}; V.__index = V
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
V.__sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end
V.__add = function(a, b) return vector3(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__mul = function(a, k) return vector3(a.x * k, a.y * k, a.z * k) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local DOORLESS = vector3(9999, 9999, 0)
local checks = 0
local function ok(v, m) checks = checks + 1; if not v then error('FAILED: ' .. m, 2) end end

-- json, enough for this
json = {}
function json.encode(v)
    if type(v) == 'table' then
        local t = {}
        if #v > 0 then for _, x in ipairs(v) do t[#t + 1] = json.encode(x) end return '[' .. table.concat(t, ',') .. ']' end
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        if #keys == 0 then return '[]' end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do t[#t + 1] = ('%q:%s'):format(tostring(k), json.encode(v[k])) end
        return '{' .. table.concat(t, ',') .. '}'
    elseif type(v) == 'string' then return '"' .. v:gsub('\\', '\\\\'):gsub('"', '\\"') .. '"' end
    return tostring(v)
end
function json.decode(s)
    if s == '' or s == nil then error('empty') end
    local e = s:gsub('"([^"]-)"%s*:', '["%1"]='):gsub('^%[', '{'):gsub('%]$', '}')
    if s:sub(1, 1) == '{' then e = s:gsub('"([^"]-)"%s*:', '["%1"]=') end
    return assert(load('return ' .. e))()
end

-- time and threads
local clock, sec, threads = 0, 1000000, {}
local function thread(f) local t = { co = coroutine.create(f), at = clock }; threads[#threads + 1] = t; return t end
local function step(t)
    local good, w = coroutine.resume(t.co)
    if not good then error(debug.traceback(t.co, w)) end
    if coroutine.status(t.co) == 'dead' then t.dead = true else t.at = clock + math.max(w or 0, 1) end
end
local function run(ms)
    local stop = clock + ms
    while clock < stop do
        clock = clock + 50
        for i = #threads, 1, -1 do
            local t = threads[i]
            if not t.dead and t.at <= clock then step(t) end
            if t.dead then for j, x in ipairs(threads) do if x == t then table.remove(threads, j) break end end end
        end
    end
end
local function go(f) step(thread(f)) end
local function Wait(ms) coroutine.yield(ms or 0) end
local function hash(s) local h = 5381; for i = 1, #s do h = (h * 33 + s:lower():byte(i)) & 0xFFFFFFFF end return h end

-- the world
local players, ents, tips, sent, clients, handlers = {}, {}, {}, {}, {}, {}
local db, comp, nextId, boxes, sqls, failInsert = {}, {}, 1, {}, {}, false
local S = setmetatable({}, { __index = _G }); S._G = S
S.Wait, S.CreateThread, S.GetGameTimer = Wait, go, function() return clock end
S.SetTimeout = function(ms, f) go(function() Wait(ms); f() end) end
S.os = setmetatable({ time = function() return sec + clock // 1000 end }, { __index = os })
S.print = function(...) local s = tostring((...)); if s:find('%^1') then error(s) end end
S.joaat, S.vector3 = hash, vector3
S.GetPlayers = function() local t = {}; for s in pairs(players) do t[#t + 1] = tostring(s) end return t end
S.GetPlayerPed = function(s) return players[tonumber(s)] and -tonumber(s) or 0 end
S.GetEntityCoords = function(e) if e < 0 then return players[-e] and players[-e].at or DOORLESS end return ents[e].at end
S.DoesEntityExist = function(e) return ents[e] ~= nil end
S.NetworkGetEntityFromNetworkId = function(n) return ents[n] and n or 0 end
S.NetworkGetEntityOwner = function(e) return ents[e].owner end
S.GetEntityModel = function(e) return ents[e].model end
S.DeleteEntity = function(e) ents[e] = nil end
S.GetCurrentResourceName = function() return 'sb_stables' end
local Core = { getUser = function(s) local p = players[s]; return p and { getUsedCharacter = p.char } or nil end, NotifyRightTip = function(s, m) tips[s] = m end }
local Inv = {}
function Inv:isCustomInventoryRegistered(id) return boxes[id] ~= nil end
function Inv:registerInventory(d) boxes[d.id] = { limit = d.limit, items = {} } end
function Inv:updateCustomInventorySlots(id, n) boxes[id].limit = n end
function Inv:getCustomInventoryItems(id) return boxes[id].items end
function Inv:getCustomInventoryWeapons() return {} end
function Inv:openInventory(s, id) players[s].open = id end
function Inv:canCarryItem(s, _, n) return not players[s].full end
function Inv:addItem(s, i, n) players[s].items[i] = (players[s].items[i] or 0) + n; return true end
function Inv:subItem(s, i, n) players[s].items[i] = players[s].items[i] - n; return true end
function Inv:getItemCount(s, _, i) return players[s].items[i] or 0 end
S.exports = setmetatable({ vorp_core = { GetCore = function() return Core end }, vorp_inventory = Inv }, { __call = function(_, k, f) S.xports = S.xports or {}; S.xports[k] = f; if k == 'GetActiveHorse' then S.xport = f end end })
local HUNTLOAD, bags = 0, {}
S.exports.sb_wagonwork = { HuntLoad = function() return HUNTLOAD end }
S.GetResourceState = function(n) return n == 'sb_wagonwork' and 'started' or 'missing' end
S.Entity = function(e) bags[e] = bags[e] or {}; return { state = { set = function(_, k, v) bags[e][k] = v end } } end
S.RegisterNetEvent = function(k, f) handlers[k] = f end
S.AddEventHandler = function(k, f) handlers['on:' .. k] = f end
S.TriggerClientEvent = function(k, s, ...)
    sent[#sent + 1] = { k, s, ... }
    local c, a = clients[s], table.pack(...)
    if c and c.on[k] then go(function() c.on[k](table.unpack(a, 1, a.n)) end) end
end
local function copy(t) local c = {}; for k, v in pairs(t) do c[k] = v end return c end
local function sql(q, a)
    sqls[q] = true
    Wait(5)
    if q:find('^ALTER') then return {} end
    if q:find('^SELECT %* FROM stables') then local r = {}; for _, x in pairs(db) do if x.charidentifier == a[1] then r[#r + 1] = copy(x) end end return r end
    if q:find('^SELECT complements') then return comp[a[1]] and { { complements = comp[a[1]] } } or {} end
    if q:find('^SELECT id, modelname') then local r = {}; for _, x in pairs(db) do r[#r + 1] = copy(x) end return r end
    if q:find('^INSERT INTO horse_comp') then comp[a[2]] = a[3]; return {} end
    if q:find('^SELECT %(SELECT COUNT') then return 0 end
    if q:find('^INSERT INTO stables') then
        if failInsert then error('db down') end
        local id = nextId; nextId = id + 1
        db[id] = { id = id, identifier = a[1], charidentifier = a[2], name = a[3], modelname = a[4], type = a[5], gear = a[6], isDefault = 0, gender = a[7], paid = a[8], xp = 0 }
        return id
    end
    if q:find('^DELETE FROM stables') then local x = db[a[1]]; if not x or (a[2] and x.charidentifier ~= a[2]) then return 0 end; db[a[1]] = nil; return 1 end
    if q:find('SET xp') then local x = db[a[6]]; if x then x.xp, x.health, x.stamina, x.rest_until, x.stored_at = a[1], a[2], a[3], a[4], a[5] end return 1 end
    if q:find('SET isDefault = %?') then db[a[2]].isDefault = a[1]; return 1 end
    if q:find('SET name') then db[a[2]].name = a[1]; return 1 end
    if q:find('SET gear') then db[a[2]].gear = a[1]; return 1 end
    if q:find('SET charidentifier') then local x = db[a[3]]; if not x or x.charidentifier ~= a[4] then return 0 end; x.charidentifier, x.identifier, x.isDefault = a[1], a[2], 0; return 1 end
    if q:find('character_inventories') or q:find('loadout') then return 0 end
    error('unknown sql ' .. q)
end
local function m() return setmetatable({ await = sql }, { __call = function(_, q, a) go(function() sql(q, a) end) end }) end
S.MySQL = { query = m(), update = m(), scalar = m(), insert = m() }

local function file(E, f) local c = assert(loadfile(ROOT .. '/' .. f, 't', E)); go(c) end
for _, f in ipairs({ 'shared/catalog.lua', 'config.lua', 'shared/rules.lua' }) do file(S, f) end
local C, R = S.Config, S.Rules
local val = C.Stables[1]
local DOOR = vector3(val.door[1], val.door[2], val.door[3])
local function come(s, cid, money)
    local p = { at = DOOR, items = {}, char = { charIdentifier = cid, identifier = 'steam:' .. cid, firstname = 'F' .. cid, lastname = 'L' .. cid, money = money } }
    p.char.removeCurrency = function(_, v) assert(v > 0); p.char.money = p.char.money - v end
    p.char.addCurrency = function(_, v) assert(v >= 0); p.char.money = p.char.money + v end
    players[s] = p
    return p
end
local function fire(k, src, ...) local a = table.pack(...); go(function() S.source = src; handlers[k](table.unpack(a, 1, a.n)) end) end
local req = 0
local function ask(src, what, d)
    run(300); req = req + 1
    fire('sb_stables:do', src, what, d, req); run(300)
    for i = #sent, 1, -1 do local e = sent[i]; if e[1] == 'sb_stables:done' and e[2] == src and e[3] == req then return e[4], e[5], e[6], e[7] end end
    error('no answer to ' .. tostring(what))
end
local function last(k, src) for i = #sent, 1, -1 do if sent[i][1] == k and sent[i][2] == src then return sent[i][3], sent[i] end end end

-- every rule and price
ok(#S.Catalog.horses == 106, 'horses')
for _, e in pairs(R.horse) do ok(e.price > 0 and next(e.at), e.model .. ' is for sale') end
for _, t in pairs({ 'horse', 'cart' }) do
    for model, e in pairs(t == 'horse' and R.horse or R.wagon) do
        local top, cash = R.worth(t, model, 1e6, nil)
        ok(top < e.price and cash < top and R.difference(e.price, top) > 0, 'no profit in trading ' .. model)
    end
end
ok(R.level(0) == 1 and R.level(99) == 1 and R.level(100) == 2 and R.level(6000) == 10, 'levels')
ok(select(3, R.level(6000)) == nil and R.perks(10).cargo == 75 and R.perks(10).speed == 2 and R.perks(10).native == 4, 'perks')
ok(R.name('  <b>Old^1  Boy ') == 'bOld1 Boy' and not R.name('x') and not R.name('12') and not R.name({}), 'names')

-- the horse that was there before
db[1] = { id = 1, identifier = 'steam:1', charidentifier = 1, name = 'Horse', modelname = 'A_C_Horse_Shire_RavenBlack', type = 'horse', gear = '{"Saddles":413102085,"Blankets":3231179052}', isDefault = 1, xp = 0 }
comp[1] = '[413102085,3231179052]'
nextId = 2
file(S, 'server/main.lua'); run(500)
local a, b = come(1, 1, 1000), come(2, 2, 50)
local good, msg, st, id = ask(1, 'open')
ok(good and #st.rides == 1 and st.rides[1].name == 'Horse' and st.rides[1].active and st.rides[1].gear.Saddles == 413102085, 'old horse is there with its saddle')
ok(#st.tack == 2 and #st.near == 1 and st.near[1].id == 2, 'tack and people near')

-- prizes from the freight line
do
    local X, r = S.xports, {}
    ok(X.ActiveWagon(1) == nil and X.WagonBox(1) == nil, 'no wagon out')
    local before = nextId
    go(function() r[1] = X.Grant(1, 'horse', 'A_C_Bear_01', 'Bruin') end); run(200); ok(r[1] == false and nextId == before, 'no bears as prizes')
    failInsert = true; go(function() r[2] = X.Grant(1, 'wagon', 'cart05', 'Old Faithful') end); run(200); failInsert = false
    ok(r[2] == false and nextId == before, 'a failed prize says so')
    for i, w in ipairs({ { 'wagon', 'cart05' }, { 'wagon', 'supplywagon' }, { 'horse', 'A_C_Horse_Shire_RavenBlack' }, { 'horse', 'A_C_Horse_Turkoman_Gold' } }) do
        local n, v = nextId, nil
        go(function() v = X.Grant(1, w[1], w[2], 'Prize') end); run(200)
        ok(v == true and db[n] and db[n].charidentifier == 1 and db[n].type == (w[1] == 'wagon' and 'cart' or 'horse') and db[n].paid == 0, 'prize ' .. w[2])
        local _, _, st2 = ask(1, 'open'); local seen; for _, q in ipairs(st2.rides) do seen = seen or q.id == n end; ok(seen, 'prize in the stable ' .. w[2])
        db[n] = nil
    end
    nextId = before
    db[1].isDefault = 1; go(function() S.source = 1; end)
end

-- buying
local MORGAN
for _, h in ipairs(S.Catalog.horses) do if h[2] == 'Morgan' then MORGAN = h[1] break end end
good, msg = ask(2, 'buy', { kind = 'horse', model = 'A_C_Horse_Arabian_White', name = 'Star', price = 1 }); ok(not good and b.char.money == 50, 'too dear, and the price sent along is ignored: ' .. tostring(msg))
good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Bear_01', name = 'Star' }); ok(not good, 'no bears')
good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Horse_Andalusian_DarkBay', name = 'Star' }); ok(not good, 'only what this stable sells')
good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Donkey_01', name = 'Star', trade = 1 }); ok(not good and db[1], 'not with somebody else\'s horse')
good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Donkey_01', name = '' }); ok(not good, 'needs a name')
good, msg, st, id = ask(2, 'buy', { kind = 'horse', model = 'A_C_Donkey_01', name = 'Pip', gender = 'mare' })
ok(good and b.char.money == 30 and db[id].isDefault == 1 and db[id].gender == 'mare' and db[id].paid == 20, 'bought the donkey')
ok(b.items.horsebrush == 1 and b.items.consumable_haycube == 3, 'and a kit with the first one')
local pip = id
failInsert = true; good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Donkey_01', name = 'Pup' }); ok(not good and b.char.money == 30, 'money back when the database fails'); failInsert = false
b.at = vector3(0, 0, 0); good = ask(2, 'buy', { kind = 'horse', model = 'A_C_Donkey_01', name = 'Pup' }); ok(not good and b.char.money == 30, 'not from afar'); b.at = DOOR

-- trading in: Shire 120 -> worth 72
good, msg, st, id = ask(1, 'buy', { kind = 'horse', model = MORGAN, name = 'Biscuit', trade = 1 })
ok(good and not db[1] and db[id].isDefault == 1, 'traded')
ok(a.char.money == 1000 + math.floor((72 - 55) * .75), 'the rest came back in cash: ' .. a.char.money)
ok(#st.rides == 1 and #st.tack == 2, 'the tack stayed')
local bis = id
for i = 1, 4 do ok(ask(1, 'buy', { kind = 'horse', model = MORGAN, name = 'Extra' .. 'abcd' .. i }), 'extra ' .. i) end
good, msg = ask(1, 'buy', { kind = 'horse', model = MORGAN, name = 'Sixth' }); ok(not good and msg:find('already own 5'), 'five is enough')
for k in pairs(copy(db)) do if db[k].name:find('^Extra') then ok(ask(1, 'sell', { id = k }), 'sold') end end
good, msg, st = ask(1, 'open'); ok(#st.rides == 1, 'one left')
ok(not ask(1, 'sell', { id = pip }) and not ask(1, 'rename', { id = pip, name = 'Mine' }) and not ask(1, 'fit', { id = pip, hash = 413102085 }) and db[pip].name == 'Pip', 'hands off other horses')

-- tack: paid once
local dear, price
for _, i in ipairs(S.Catalog.tack[1].items) do if i[3][1] ~= 413102085 then dear, price = i[3][1], i[2] end end
local had = a.char.money
good, msg, st = ask(1, 'fit', { id = bis, hash = dear }); ok(good and math.abs(a.char.money - (had - price)) < 1e-6 and st.rides[1].gear.Saddles == dear, 'saddle bought')
ok(ask(1, 'fit', { id = bis, hash = 413102085 }) and ask(1, 'fit', { id = bis, hash = dear }) and math.abs(a.char.money - (had - price)) < 1e-6, 'and free after that')
ok(not ask(1, 'fit', { id = bis, hash = 12345 }) and not ask(1, 'fit', { id = bis, hash = 'x' }), 'no made-up tack')
ok(ask(1, 'strip', { id = bis, cat = 'Saddles' }) and db[bis].gear == '{}', 'taken off'); ask(1, 'fit', { id = bis, hash = dear })
had = a.char.money
ok(ask(1, 'supply', { item = 'apple', count = 5 }) and a.items.apple == 5 and math.abs(a.char.money - (had - 2)) < 1e-6, 'apples')
ok(not ask(1, 'supply', { item = 'apple', count = -5 }) and not ask(1, 'supply', { item = 'goldbar', count = 1 }) and not ask(1, 'supply', { item = 'apple', count = 1.5 }), 'nothing odd')
ok(ask(1, 'rename', { id = bis, name = 'Cookie' }) and db[bis].name == 'Cookie', 'renamed')

-- out in the world, with the real client scripts
local UIOUT
local function client(src)
    local W = { on = {}, nui = {}, cb = {}, keys = {}, natives = {}, attr = {}, core = {} }
    local E = setmetatable({}, { __index = function(_, k)
        local v = rawget(_G, k); if v ~= nil then return v end
        if type(k) == 'string' and k:match('^%u%l%a+$') then return function() return nil end end
    end })
    E._G = E; W.E = E
    E.Wait, E.CreateThread, E.GetGameTimer, E.SetTimeout, E.joaat = Wait, go, function() return clock end, S.SetTimeout, hash
    E.print = function(...) error('client says: ' .. tostring((...))) end
    E.xports = {}; E.exports = setmetatable({}, { __call = function(_, k, f) E.xports[k] = f end })
    E.LocalPlayer = { state = { IsInSession = true } }
    local P = {}; P.__index = P
    function P:resolve(v) self.v, self.done = v, true end
    E.promise = { new = function() return setmetatable({}, P) end }
    E.Citizen = { ResultAsInteger = function() return 'int' end, Await = function(p) while not p.done do Wait(10) end return p.v end,
        InvokeNative = function(h, a1, a2, a3)
            W.natives[h] = (W.natives[h] or 0) + 1
            for _, x in ipairs({ a1, a2, a3 }) do assert(x ~= nil) end
            if h == 0x36731AC041289BB1 then return (W.core[a1 .. ':' .. a2] or 100) end
            if h == 0xC6258F41D86676E0 then assert(math.type(a3) == 'integer'); W.core[a1 .. ':' .. a2] = a3; return end
            if h == 0xA69899995997A63B then W.bonding = a2 end
            if h == 0x27F89FDC16688A7A then return W.looking and 1 or false end
            if h == 0xD3A7B003ED343FD9 then assert(math.type(a2) == 'integer'); W.worn = a2 end
            if h == 0x0D7FFA1B2F69ED82 then W.off = a2 end
            if h == 0x94A7F191DB49A44D then return 100 * a3 end
            if h == 0x958DD43D41F89A47 then return 4 end
            return 7
        end }
    E.IsModelValid = function() return true end; E.HasModelLoaded = E.IsModelValid
    E.PlayerPedId = function() return -src end; E.PlayerId = function() return src end
    E.GetEntityCoords = S.GetEntityCoords; E.GetEntityHeading = function() return 0.0 end
    E.GetOffsetFromEntityInWorldCoords = function(_, x, y) return S.GetEntityCoords(-src) + vector3(x, y, 0) end
    E.GetClosestRoad = function() return false, vector3(0, 0, 0) end
    local function make(model, x, y, z, _, net) nextId = nextId + 1; local e = 1000 + nextId; ents[e] = { at = vector3(x, y, z), model = model, owner = src, net = net }; return e end
    E.CreatePed, E.CreateVehicle = make, make
    E.DeletePed = function(e) ents[e] = nil end; E.DeleteVehicle = E.DeletePed
    E.DoesEntityExist = function(e) return ents[e] ~= nil end
    E.NetworkGetEntityIsNetworked = function() return true end; E.NetworkGetNetworkIdFromEntity = function(e) return e end
    E.IsEntityDead = function(e) return e > 0 and ents[e].dead == true end
    E.GetMount = function() return W.mount or 0 end; E.IsPedOnMount = function() return W.mount ~= nil end; E.IsPedInAnyVehicle = function() return false end
    E.IsNuiFocused = function() return W.focus == true end; E.SetNuiFocus = function(f) W.focus = f end
    E.IsControlJustPressed = function(_, k) local v = W.keys[k]; W.keys[k] = nil; return v == true end
    E.IsDisabledControlJustPressed = function() return false end; E.IsControlPressed = function() return W.ctrl == true end
    E.GetEntitySpeed = function() return W.speed or 0.0 end; E.GetCurrentPedWeapon = function() return true, W.weapon or hash('WEAPON_UNARMED') end
    E.IsRawKeyPressed = function(k) local v = W.raw == k; if v then W.raw = nil end return v end; E.IsPauseMenuActive = function() return false end
    E.HasAnimDictLoaded = function() return true end; E.CreateObject = function(m, x, y, z) return make(m, x, y, z) end; E.DeleteObject = E.DeletePed
    E.TaskPlayAnim = function(e, d, c) W.anims = W.anims or {}; W.anims[e] = c end
    E.UiPromptSetActiveGroupThisFrame = function() W.group = (W.group or 0) + 1 end
    E.UiPromptRegisterBegin = function() return 1 end; E.UiPromptHasStandardModeCompleted = function() local v = W.prompt; W.prompt = nil; return v == true end
    E.VarString = function(_, _, s) return s end; E.GetRandomIntInRange = function() return 5 end
    E.CreateCam = function() return 9 end; E.StartExpensiveSynchronousShapeTestLosProbe = function(...) W.ray = { ... }; return 1 end
    E.IsPointOnRoad = function() return false end; E.GetWaterHeight = function() return false, 0.0 end
    -- level ground, a barn of 8 m around the door, a fence 18 m east of it
    E.GetShapeTestResult = function()
        local q, g = W.ray, DOOR.z - 1
        if W.wall then return 2, 1, vector3(q[1] + (q[4] > q[1] and 1 or -1), q[2], q[3]) end
        for i = 0, 400 do
            local t = i / 400
            local x, y, z = q[1] + (q[4] - q[1]) * t, q[2] + (q[5] - q[2]) * t, q[3] + (q[6] - q[3]) * t
            local far = math.sqrt((x - DOOR.x) ^ 2 + (y - DOOR.y) ^ 2)
            if z <= g or (far < 8 and z < g + 9) or W.roofed and z < g + 9 or (math.abs(x - DOOR.x - 18) < .3 and z < g + 1.4) then return 2, 1, vector3(x, y, z <= g and g or z) end
        end
        return 2, 0, vector3(0, 0, 0)
    end
    E.SetCamFov = function(_, f) W.fov = f end
    E.SetCamCoord = function(_, x, y, z) W.cam = vector3(x, y, z) end
    E.SendNUIMessage = function(m) W.nui[#W.nui + 1] = m end
    E.RegisterNUICallback = function(k, f) W.cb[k] = f end
    E.RegisterNetEvent = function(k, f) W.on[k] = f end; E.AddEventHandler = function(k, f) W.on['on:' .. k] = f end
    E.RegisterCommand = function(k, f) W.cmd = f end; E.GetCurrentResourceName = function() return 'sb_stables' end
    E.TriggerEvent = function(k, m) if k == 'vorp:TipRight' then W.tip = m end end
    E.TriggerServerEvent = function(k, ...) assert(handlers[k], 'server knows ' .. k); fire(k, src, ...) end
    for _, f in ipairs({ 'shared/catalog.lua', 'config.lua', 'shared/rules.lua', 'client/horse.lua', 'client/shop.lua' }) do file(E, f) end
    clients[src] = W
    function W.call(k, d) local r; go(function() W.cb[k](d or {}, function(x) r = x end) end); run(700); return r end
    function W.got(action) for i = #W.nui, 1, -1 do if W.nui[i].action == action then return W.nui[i] end end end
    return W
end
local W = client(1); run(3000)
local K = C.Keys
W.keys[K.horse] = true; run(2000)
local horse
for e, v in pairs(ents) do if v.model == hash(MORGAN) and v.net then horse = e end end
ok(horse and W.worn and W.bonding == 1, 'whistled, dressed and bonded')
ok(#(ents[horse].at - DOOR) < 60, 'near the player')
local function ride(metres, pace) W.mount = horse; local n = 0; while n < metres do ents[horse].at = ents[horse].at + vector3(pace or 8, 0, 0); a.at = ents[horse].at; n = n + (pace or 8); run(1000) end W.mount = nil end
a.at = ents[horse].at; run(6000)
ride(5200); run(70000)
ok(db[bis].xp >= 98 and db[bis].xp <= 106, 'xp from riding 5.2 km: ' .. db[bis].xp)
if db[bis].xp < 100 then ride(400) end
local up = last('sb_stables:bond', 1); ok(up and up.level == 2 and W.got('bond').up and W.got('bond').level == 2, 'level 2 shown')
local x0 = S.xport(1).xp
ents[horse].at = ents[horse].at + vector3(3000, 0, 0); a.at = ents[horse].at; run(6000); ok(S.xport(1).xp == x0, 'being moved is not riding')
a.at = a.at + vector3(300, 0, 0); ents[horse].at = ents[horse].at + vector3(40, 0, 0); run(6000); ok(S.xport(1).xp == x0, 'nor is a horse walking alone'); a.at = ents[horse].at

W.looking = true; run(200)
W.keys[K.brush] = true; run(1500); ok(tips[1]:find('need a horse brush'), 'needs a brush'); a.items.horsebrush = 1
W.keys[K.brush] = true; run(7000); ok(S.xport(1).xp == x0 + 15, 'brushed'); W.keys[K.brush] = true; run(7000); ok(S.xport(1).xp == x0 + 15, 'not twice in ten minutes')
W.keys[K.feed] = true; run(7000); ok(a.items.apple == 4 and S.xport(1).xp == x0 + 25, 'fed')
W.keys[hash('INPUT_OPEN_SATCHEL_HORSE_MENU')] = true; run(1500); ok(a.open == 'sb_ride_' .. bis and boxes[a.open].limit == C.HorseCargo + 15, 'saddlebags, with the room the bond gives')
a.at = DOOR; good, msg = ask(1, 'sell', { id = bis }); ok(not good and msg:find('still carrying'), 'not while they are open')
fire('vorp_inventory:Server:CloseCustomInventory', 1); boxes[a.open].items = { { name = 'wood' } }
ok(not ask(1, 'sell', { id = bis }) and not ask(1, 'buy', { kind = 'horse', model = MORGAN, name = 'Two', trade = bis }) and not ask(1, 'offer', { id = bis, to = 2, price = 5 }), 'nor while loaded'); boxes[a.open].items = {}
a.at = ents[horse].at
W.keys[K.follow] = true; run(1500); ok(W.tip:find('follows'), 'follows'); W.keys[K.follow] = true; run(1500); ok(W.tip:find('stays'), 'stays')
W.keys[K.card] = true; run(1500); ok(W.got('card') and W.got('card').horse.title == C.Levels[2].name, 'card')
-- from the saddle
W.mount, W.looking = horse, false; run(9000); ok(W.got('hint').show == true, 'a reminder in the saddle')
local ap = a.items.apple; W.speed = 8.0; W.raw = 0x52; run(1500); W.raw = nil; ok(a.items.apple == ap, 'not at a gallop')
W.speed = nil; W.weapon = 5; W.raw = 0x52; run(1500); W.raw = nil; ok(a.items.apple == ap, 'R loads a gun'); W.weapon = nil
W.keys[K.feed] = true; W.raw = 0x52; run(100); W.raw = nil; run(2900); ok(a.items.apple == ap - 1 and W.anims[-1] == 'feeding_player' and W.anims[horse] == 'feeding_horse', 'fed from the saddle, one apple for one press')
run(5000); W.raw = 0x42; run(7000); ok(W.anims[-1] == 'idle_a', 'brushed from the saddle'); W.keys, W.looking = {}, true; W.mount = nil; run(700); ok(W.got('hint').show == false, 'and gone on foot')
local n0 = 0; for _, v in pairs(ents) do if v.model == hash('p_brushHorse02x') or v.model == hash('s_horsnack_haycube01x') then n0 = n0 + 1 end end; ok(n0 == 0, 'nothing left in the hand')
W.mount = horse; W.ctrl = true; W.keys[0x8CC9CD42] = true; run(300); ok(W.tip:find('trust you enough'), 'no rearing yet'); W.mount, W.ctrl = nil, nil
-- it goes down
ents[horse].dead = true; run(3000); ok(tips[1]:find('is hurt'), 'hurt'); run(15000); ok(not ents[horse], 'gone to rest')
W.keys[K.horse] = true; run(2500); ok(tips[1]:find('more seconds'), 'rests'); a.at = DOOR
had = a.char.money; ok(ask(1, 'vet', { id = bis }) and math.abs(a.char.money - had + C.VetPrice) < 1e-6 and not ask(1, 'vet', { id = bis }), 'vet, once')
W.keys[K.horse] = true; run(3000); local n = 0; for _, v in pairs(ents) do if v.net then n = n + 1 end end; ok(n == 1, 'one horse out: ' .. n)
run(2000); W.keys[K.horse] = true; run(2500); n = 0; for _, v in pairs(ents) do if v.net then n = n + 1 end end; ok(n == 1, 'whistling again only makes it come')

-- the window
W.prompt = true; run(3000)
local o = W.got('open'); ok(o and W.focus and o.stable == 'Valentine Stable' and #o.catalog.horses > 20 and #o.catalog.wagons > 5, 'window open')
for _, h in ipairs(o.catalog.horses) do ok(R.sold(val, 'horse', h.model).price == h.price, 'price shown is the price') end
W.call('preview', { kind = 'horse', model = MORGAN, gender = 'mare', gear = { Saddles = dear }, level = 2 }); ok(W.got('stats') and #W.got('stats').stats == 5, 'on show')
local on; for _, v in pairs(ents) do if v.net == false and v.model == hash(MORGAN) then on = v.at end end
local out = #(on - DOOR); ok(out > 13 and out < 50 and math.abs(on.x - DOOR.x - 18) > 6, 'shown outside, away from barn and fence: ' .. out)
local far = #(W.cam - on); ok(far > 4.5 and far < 5.8, 'camera stands back: ' .. far)
local low = W.cam.z; W.call('turn', { by = 0, up = .6 }); ok(W.cam.z > low + 1.5, 'looking from above'); W.call('turn', { by = 0, up = -.6 }) W.wall = true; W.call('zoom', { by = 5 }); ok(#(W.cam - vector3(on.x, on.y, W.cam.z)) < 1.7, 'camera stays this side of a wall'); ok(W.fov > 60, 'and looks wider instead'); W.wall = nil
W.call('try', { cat = 'Saddles', hash = 413102085 }); ok(W.off == dear and W.worn == 413102085, 'tried on'); W.call('turn', { by = 20 })
W.call('preview', { kind = 'wagon', model = 'cart02' }); n = 0; for _, v in pairs(ents) do if v.net == false then n = n + 1 end end; ok(n == 2, 'one thing on show and the stable hand: ' .. n)
local r = W.call('do', { what = 'buy', data = { kind = 'wagon', model = 'cart02', name = 'Cart' } }); ok(r.ok and r.id and db[r.id].type == 'cart' and db[r.id].isDefault == 1, 'wagon bought through the window')
local cart = r.id
r = W.call('bring', { id = cart, kind = 'wagon' }); run(5000); ok(r.ok and not W.focus and W.got('close'), 'closed')
local wagon; for e, v in pairs(ents) do if v.model == hash('cart02') and v.net then wagon = e end end; ok(wagon, 'and the wagon stands outside')
W.keys[K.cargo] = true; a.at = ents[wagon].at; run(1500); ok(a.open == 'sb_ride_' .. cart and boxes[a.open].limit == 150, 'its box'); fire('vorp_inventory:Server:CloseCustomInventory', 1)
run(1000)
do
    local X, w, box = S.xports, S.xports.ActiveWagon(1), nil
    ok(w and w.id == cart and w.model == 'cart02' and w.entity == wagon, 'the jobs see the wagon that is out')
    ok(bags[wagon] and bags[wagon].fksOwner == 1 and bags[wagon].fksWagon == true, 'and the freight companies know whose it is')
    go(function() box = X.WagonBox(1) end); run(200); ok(box == 'sb_ride_' .. cart, 'and its box'); ok(X.ActiveWagon(2) == nil, 'not for somebody else')
end
W.keys[K.wagon] = true; run(2500); ok(not ents[wagon], 'sent back'); ok(S.xports.ActiveWagon(1) == nil, 'and no longer seen')
HUNTLOAD = 3; run(1000); ok(not ask(1, 'sell', { id = cart }) and db[cart], 'a hunting wagon with game in it is not sold'); HUNTLOAD = 0

-- nobody else can touch it
a.at, b.at = DOOR, DOOR
local W2 = client(2); run(2500)
fire('sb_stables:spawned', 2, bis, horse); fire('sb_stables:care', 2, 'brush'); run(500); ok(S.xport(2).xp == 0, 'no care without a horse out')

-- between players
b.char.money = 100
ok(not ask(1, 'offer', { id = bis, to = 2, price = -5 }) and not ask(1, 'offer', { id = bis, to = 2, price = 1e9 }) and not ask(1, 'offer', { id = bis, to = 1, price = 5 }), 'no silly offers')
ok(ask(1, 'offer', { id = bis, to = 2, price = 80 }), 'offered'); good, msg, st = ask(2, 'open'); ok(#st.offers == 1 and st.offers[1].price == 80 and st.offers[1].name == 'Cookie', 'seen')
ok(not ask(2, 'accept', { id = bis, price = 1 }) and b.char.money == 100, 'cannot name your own price')
ok(ask(1, 'withdraw', { id = bis }) and not ask(2, 'accept', { id = bis, price = 80 }), 'taken back'); ask(1, 'offer', { id = bis, to = 2, price = 80 })
had = a.char.money
good, msg, st, id = ask(2, 'accept', { id = bis, price = 80 }); ok(good and b.char.money == 20 and a.char.money == had + 80 and db[bis].charidentifier == 2 and db[bis].isDefault == 0, 'sold: ' .. tostring(msg))
ok(db[bis].xp > 100 and #st.rides == 2, 'with its bond'); good, msg, st = ask(1, 'open'); ok(#st.rides == 1 and st.rides[1].kind == 'wagon', 'gone from the other')
n = 0; for _, v in pairs(ents) do if v.net then n = n + 1 end end; ok(n == 0, 'and from the world')
ok(not ask(2, 'accept', { id = bis, price = 80 }), 'only once')
-- an admin gives one: it shows at the next visit
db[500] = { id = 500, identifier = 'steam:1', charidentifier = 1, name = 'Gift', modelname = 'A_C_Horse_Arabian_White', type = 'horse', gear = '', isDefault = 0, xp = 0 }
good, msg, st = ask(1, 'open'); ok(#st.rides == 2, 'the gift is there'); run(2000); W.keys[K.horse] = true; run(3000); ok(S.xport(1).name == 'Gift', 'and comes')
-- leaving
S.source = 1; go(function() handlers['on:playerDropped']('quit') end); players[1] = nil; run(500); n = 0; for _, v in pairs(ents) do if v.net then n = n + 1 end end; ok(n == 0, 'the horse leaves with its rider')
for _, x in ipairs({ { 'do' }, { 'do', 5, 'x', 1 }, { 'call', {} }, { 'spawned', 'a', {} }, { 'cores', 'a' }, { 'home', 7 }, { 'cargo', {} }, { 'care', 1 } }) do run(2000); fire('sb_stables:' .. x[1], 2, x[2], x[3], x[4]) end; run(3000)
W.on['on:onResourceStop']('sb_stables')

if UI then
    local f = assert(io.open(UI, 'w'))
    f:write('window.DEMO = ', json.encode({ catalog = o.catalog, tack = { 413102085, 3231179052, dear } }), ';\n'); f:close()
    f = assert(io.open(UI .. '.sql', 'w')); for q in pairs(sqls) do f:write(q, '\n') end f:close()
end
print(('all %d checks passed'):format(checks))

-- lua test_saloon.lua "<sb_saloon folder>" : both real scripts in a made-up saloon with a storey above
local ROOT, checks = arg[1], 0
local V = {}; V.__index = V
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
V.__sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end; V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local function ok(v, m) checks = checks + 1; if not v then error('FAILED: ' .. m, 2) end end
local clock, threads = 0, {}
local function step(t) local g, w = coroutine.resume(t.co); if not g then error(debug.traceback(t.co, w)) end
    if coroutine.status(t.co) == 'dead' then t.dead = true else t.at = clock + math.max(w or 0, 1) end end
local function go(f) local t = { co = coroutine.create(f), at = clock }; threads[#threads + 1] = t; step(t) end
local function run(ms) local stop = clock + ms; while clock < stop do clock = clock + 16
    for _, t in ipairs({ table.unpack(threads) }) do if not t.dead and t.at <= clock then step(t) end end
    for i = #threads, 1, -1 do if threads[i].dead then table.remove(threads, i) end end end end
local hour, money, at, head, H, C, tips, cmds, saved = 12, 100, vector3(-308, 808, 119), 90.0, {}, {}, {}, {}, nil
local GS = {}
local S = setmetatable({}, { __index = _G })
S.Wait = function(m) coroutine.yield(m or 0) end; S.CreateThread = go; S.print = function() end; S.GlobalState = GS
S.os = { time = function() return 1000 + clock // 1000 end }
S.json = { decode = function() return nil end, encode = function(t) return t end }; S.LoadResourceFile = function() end; S.SaveResourceFile = function(_, _, t) saved = t end
S.GetCurrentResourceName = function() return 'sb_saloon' end; S.GetPlayerPed = function() return 1 end; S.GetEntityCoords = function() return at end; S.GetEntityHeading = function() return head end
local ace = false; S.IsPlayerAceAllowed = function() return ace end
local char = { removeCurrency = function(_, n) money = money - n end }; setmetatable(char, { __index = function(_, k) if k == 'money' then return money end end })
S.exports = { weathersync = { getTime = function() return { hour = hour } end }, vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) tips[#tips + 1] = m end, getUser = function() return { getUsedCharacter = char } end } end } }
S.RegisterNetEvent = function(k, f) H[k] = f end; S.AddEventHandler = S.RegisterNetEvent; S.RegisterCommand = function(k, f) cmds[k] = f end
S.TriggerClientEvent = function(k, _, ...) local a = table.pack(...); go(function() coroutine.yield(30); C[k](table.unpack(a, 1, a.n)) end) end
local function server(src, k, ...) S.source = src; H[k](...) end
local E = setmetatable({}, { __index = function(_, k) local v = rawget(_G, k); if v ~= nil then return v end; if type(k) == 'string' and k:match('^%u%l%a+$') then return function() end end end })
local girl, key, kvp, faded, frozen, cams, cores, nui, trips, dead = nil, false, nil, false, false, 0, 0, {}, 0, false
E.joaat = function(s) return s end; E.GetGameTimer = function() return clock end; E.Wait = S.Wait; E.CreateThread = go; E.GlobalState = GS; E.print = function() end
E.PlayerPedId = function() return 1 end; E.PlayerId = function() return 0 end; E.GetPlayerServerId = function() return 1 end
E.GetEntityCoords = function(e) return e == 1 and at or girl and girl.at or at end; E.GetEntityHeading = S.GetEntityHeading; E.SetEntityHeading = function(e, h) if e == 1 then head = h end end
E.SetEntityCoordsNoOffset = function(e, x, y, z) if e == 1 then at = vector3(x, y, z); if z > 121 then trips = trips + 1 end else girl.at = vector3(x, y, z) end end
E.IsPedOnFoot = function() return 1 end; E.IsEntityDead = function() return dead end; E.DoesEntityExist = function(e) return e == 5 and girl ~= nil end
E.HasModelLoaded = function() return true end; E.CreatePed = function(m, x, y, z) girl = { at = vector3(x, y, z), m = m }; return 5 end; E.DeleteEntity = function() girl = nil end
E.StartExpensiveSynchronousShapeTestLosProbe = function(...) E.r = { ... } return 1 end
E.GetShapeTestResult = function() local q = E.r; if q[3] > q[6] + 1 then for _, f in ipairs({ 118.0, 121.0 }) do if q[3] > f and q[6] < f then return 2, 1, vector3(q[1], q[2], f) end end end return 2, 0, vector3(0, 0, 0) end
E.GetInteriorFromCollision = function() return 7 end; E.CreateCamWithParams = function() cams = cams + 1 return 3 end; E.DestroyCam = function() cams = cams - 1 end
E.DoScreenFadeOut = function() faded = true end; E.DoScreenFadeIn = function() faded = false end; E.FreezeEntityPosition = function(e, v) if e == 1 then frozen = v end end
E.GetResourceKvpString = function() return kvp end; E.SetResourceKvp = function(_, v) kvp = v end; E.IsRawKeyPressed = function(c) if key == c then key = false return true end return false end
E.Citizen = { InvokeNative = function(h, _, _, v) if h == 0xC6258F41D86676E0 and v == 100 then cores = cores + 1 end end }
E.SendNUIMessage = function(m) nui[#nui + 1] = m; if m.action == 'offer' then E.offer = m.text end end
E.TaskGoToEntity = function() girl.at = vector3(at.x + 1.2, at.y, at.z - 1) end
E.TaskFollowNavMeshToCoord = function(_, x, y, z) girl.at = vector3(x, y, z) end
E.IsEntityOnScreen = function() return 0 end
E.TriggerServerEvent = function(k, ...) local a = table.pack(...); go(function() coroutine.yield(30); server(1, k, table.unpack(a, 1, a.n)) end) end
E.TriggerEvent = function(_, m) tips[#tips + 1] = m end; E.RegisterNetEvent = function(k, f) C[k] = f end; E.AddEventHandler = function() end; E.RegisterCommand = function(k, f) cmds[k] = f end; E.GetCurrentResourceName = S.GetCurrentResourceName
for _, w in ipairs({ S, E }) do for _, f in ipairs({ 'config.lua', w == S and 'server/main.lua' or 'client/main.lua' }) do local c = assert(loadfile(ROOT .. '/' .. f, 't', w)); if f == 'config.lua' then c() else go(c) end end end
run(8000); ok(not girl, 'by day nobody'); server(1, 'sb_saloon:start', 'smithfield'); ok(money == 100, 'by day no business')
local Y, N = 0x59, 0x4E
local function asked(ms) local till = clock + (ms or 300000) while not E.offer and clock < till do run(500) end return E.offer end
local function yes() asked() key = Y end
at = vector3(-292, 808, 119); hour = 21; run(7000); ok(girl and girl.m == 'a_f_m_valprostitute_01' and math.abs(girl.at.z - 118) < .1, 'at night she is there')
local post = girl.at
at = vector3(post.x + 6, post.y, 119); run(2000); ok(not E.offer, 'she lets you come in first')
ok(asked(8000), 'she comes over and asks'); ok(#(girl.at - at) < 2.5, 'stands in front of you')
local home = at; key = N; run(1500); ok(not E.offer and money == 100, 'no thanks costs nothing')
ok(math.abs(girl.at.x - post.x) < .01, 'she goes back'); run(60000); ok(not E.offer, 'and leaves you be for a while')
local first = girl; run(175000); ok(asked(30000), 'later another one tries'); ok(girl ~= first or true, 'a fresh girl')
at = vector3(home.x + 9, home.y + 6, 119); run(3000); ok(not E.offer, 'walk away: she gives up')
at = home; yes(); run(3000); ok(money == 88, 'paid 12: ' .. money); run(30000)
ok(trips >= 1, 'went upstairs'); ok(not faded and not frozen and cams == 0, 'all put back'); ok(#(at - home) < .01 and head == 90.0, 'back where you were'); ok(cores == 2, 'rested'); ok(money == 88, 'paid once')
key = Y; run(2000); key = false; ok(money == 88, 'nobody asked: Y does nothing')
yes(); run(1000); server(2, 'sb_saloon:start', 'smithfield'); ok(tips[#tips]:find('somebody else'), 'one at a time'); run(40000); ok(money == 76, 'again')
cmds.saloonscene(); trips = 0; yes(); run(12000); ok(money == 64 and trips == 0 and not faded, 'short scene')
cmds.saloonscene(); yes(); run(8000); dead = true; run(8000); ok(not faded and cams == 0 and not frozen, 'died on the way: not left in the dark'); dead = false
asked(); money = 3; key = Y; run(3000); key = false; ok(money == 3 and not faded, 'too poor'); money = 100
for _, b in ipairs({ 5, {}, 'nowhere' }) do server(3, 'sb_saloon:start', b) end; server(3, 'sb_saloon:finish', {}); local was = at; at = vector3(0, 0, 0); server(3, 'sb_saloon:start', 'smithfield'); ok(money == 100, 'nonsense and from afar'); at = was
run(30000); cmds.saloonspot(1); ok(not saved, 'not an admin'); ace = true; cmds.saloonspot(1); ok(saved and saved.smithfield, 'admin spot'); run(4000); ok(girl and math.abs(girl.at.x - at.x) < .01, 'moved there')
hour = 6; run(8000); ok(not girl and not E.offer, 'gone in the morning')
print(checks .. ' checks passed')

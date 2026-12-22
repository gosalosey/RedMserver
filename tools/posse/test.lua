-- lua test.lua "<[addons] folder>" : the real server scripts of sb_posse and sb_bounties together, and the real bounty client of two riders
local ROOT = arg[1]
local V = {}; V.__index = V
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, V) end
function vector2(x, y) return vector3(x, y, 0) end
V.__sub = function(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end; V.__add = function(a, b) return vector3(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__mul = function(a, k) return vector3(a.x * k, a.y * k, a.z * k) end; V.__div = function(a, k) return vector3(a.x / k, a.y / k, a.z / k) end; V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local n = 0; local function ok(v, m) n = n + 1; if not v then error('FAILED: ' .. m, 2) end end
local clock, sec = 0, 1000000
local threads, players, ents, db, sent, tips = {}, {}, {}, {}, {}, {}
local clients = {}                                          -- src -> client world
local handlers, commands, xport = {}, {}, {}
local function thread(f) local t = { co = coroutine.create(f), at = clock }; threads[#threads + 1] = t; return t end
local function step(t) local good, w = coroutine.resume(t.co); if not good then error(debug.traceback(t.co, w)) end; if coroutine.status(t.co) == 'dead' then t.dead = true else t.at = clock + math.max(w or 0, 1) end end
local function run(ms) local stop = clock + ms; while clock < stop do clock = clock + 50; for i = #threads, 1, -1 do local t = threads[i]; if not t.dead and t.at <= clock then step(t) end; if threads[i] == t and t.dead then table.remove(threads, i) end end end end
local function go(f) local t = thread(f); step(t); end
local function Wait(ms) coroutine.yield(ms or 0) end
local function isOn(s) return players[s] and players[s].char end
local Core = { getUser = function(s) local p = players[s]; return p and { getUsedCharacter = p.char, getGroup = 'user' } or nil end, NotifyRightTip = function(s, m) tips[#tips + 1] = { s, m } end, Callback = { Register = function(k, f) handlers['cb:' .. k] = f end } }
local fire
local function serverWorld(name)
    local E = setmetatable({}, { __index = _G }); E._G = E
    E.Wait, E.CreateThread, E.GetGameTimer = Wait, function(f) go(f) end, function() return clock end
    E.os = setmetatable({ time = function() return sec + clock // 1000 end }, { __index = os }); E.print = function() end
    E.GetPlayers = function() local t = {}; for s in pairs(players) do t[#t + 1] = tostring(s) end return t end
    E.GetPlayerPed = function(s) return players[tonumber(s)] and -tonumber(s) or 0 end; E.GetPlayerName = function(s) return 'steam' .. s end
    E.GetEntityCoords = function(e) if e < 0 then return players[-e].at end return ents[e].at end
    E.GetEntityHealth = function(e) if e < 0 then return players[-e].dead and 0 or 100 end return ents[e].dead and 0 or 100 end
    E.DoesEntityExist = function(e) return e < 0 and players[-e] ~= nil or ents[e] ~= nil end; E.NetworkGetEntityFromNetworkId = function(k) return ents[k] and k or 0 end; E.DeleteEntity = function(e) ents[e] = nil end
    E.GetResourceState = function() return 'started' end; E.GetCurrentResourceName = function() return name end
    E.exports = setmetatable({ vorp_core = { GetCore = function() return Core end }, sb_posse = setmetatable({}, { __index = function(_, k) return function(_, ...) return xport[k](...) end end }) }, { __call = function(_, k, f) xport[k] = f end })
    E.RegisterNetEvent = function(k, f) handlers[k] = { f, E } end; E.AddEventHandler = function(k, f) handlers['on:' .. k] = handlers['on:' .. k] or {}; table.insert(handlers['on:' .. k], { f, E }) end
    E.TriggerEvent = function(k, ...) for _, h in ipairs(handlers['on:' .. k] or {}) do local a = { ... }; h[1](table.unpack(a)) end end
    E.TriggerClientEvent = function(k, s, ...) sent[#sent + 1] = { k, s, ... }; local c = clients[s]; if c and c.on[k] then local a = { ... }; go(function() c.on[k](table.unpack(a)) end) end end
    E.RegisterCommand = function(k, f) commands[k] = f end
    E.MySQL = { query = { await = function(q, a) if q:find('^CREATE') then return {} end; local r = {}; for _, x in pairs(db) do if x.asker == a[1] or x.asked == a[1] then r[#r + 1] = { asker = x.asker, asked = x.asked, accepted = x.accepted, af = 'F' .. x.asker, al = 'L', bf = 'F' .. x.asked, bl = 'L' } end end return r end },
        insert = function(_, a) db[a[1] .. '>' .. a[2]] = { asker = a[1], asked = a[2], accepted = 0 } end,
        update = function(q, a) if q:find('^UPDATE') then db[a[1] .. '>' .. a[2]].accepted = 1 else db[a[1] .. '>' .. a[2]] = nil; db[a[3] .. '>' .. a[4]] = nil end end }
    return E
end
local function load(E, file) local f = assert(loadfile(ROOT .. '/' .. file, 't', E)); go(function() f() end) end
function fire(k, src, ...) local h, a = handlers[k], { ... }; if not h then return end; go(function() h[2].source = src; h[1](table.unpack(a)) end) end
local function act(src, ...) clock = clock + 300; fire('sb_posse:act', src, ...) end
local function cb(k, src, ...) local r; local a = { ... }; go(function() handlers['cb:' .. k](src, function(x) r = x end, table.unpack(a)) end); return r end
local function tip(s) for i = #tips, 1, -1 do if tips[i][1] == s then return tips[i][2] end end return '' end
local function got(k, s) for i = #sent, 1, -1 do if sent[i][1] == k and sent[i][2] == s then return sent[i][3], sent[i] end end end
local money = {}
local function come(s, cid, at) players[s] = { at = at or vector3(0, 0, 0), char = { charIdentifier = cid, firstname = 'F' .. cid, lastname = 'L' .. cid, addCurrency = function(_, v) money[cid] = (money[cid] or 0) + v end } } end
local function leave(s) for _, h in ipairs(handlers['on:playerDropped']) do h[2].source = s; h[1]('quit') end; players[s] = nil; clients[s] = nil end

local P = serverWorld('sb_posse'); load(P, 'sb_posse/config.lua'); load(P, 'sb_posse/server/main.lua')
for i = 1, 4 do come(i, 10 + i) end; come(5, 0); players[5].char = nil; run(3500)
-- friends
fire('sb_posse:watch', 1, true); local s = got('sb_posse:state', 1); ok(#s.players == 3 and s.me == 11 and not s.posse, 'everyone with a character is listed')
act(1, 'request', 12); ok(db['11>12'] and db['11>12'].accepted == 0 and tip(2):find('wants to be your friend'), 'request'); act(1, 'request', 12); ok(tip(1):find('already asked'), 'once')
act(1, 'accept', 12); ok(db['11>12'].accepted == 0, 'cannot accept for the other'); act(1, 'invite', 12); ok(tip(1):find('only ask friends'), 'friends only')
act(2, 'accept', 11); ok(db['11>12'].accepted == 1, 'accepted'); s = got('sb_posse:state', 1); ok(#s.friends == 1 and s.friends[1].cid == 12 and s.friends[1].online, 'on the list'); ok(xport.AreFriends(1, 2) and not xport.AreFriends(1, 3), 'export')
act(3, 'request', 11); act(1, 'decline', 13); ok(not db['13>11'], 'declined'); act(3, 'request', 11); ok(tip(3):find('little time') and not db['13>11'], 'no pestering')
act(1, 'request', 13); act(3, 'request', 11); ok(db['11>13'].accepted == 1, 'asking back accepts'); act(4, 'request', 11); act(4, 'cancel', 11); ok(not db['14>11'], 'taken back'); act(1, 'request', 14); act(4, 'accept', 11)
act(1, 'request', 11); act(1, 'request', 99); act(1, 'request', 'x'); act(1, 'nonsense', 12); act(1, 'kick', 12); act(5, 'request', 11); act(1, 'request', 1.5)
-- a posse
act(2, 'join', 11); ok(tip(2):find('run out'), 'no invite, no joining'); act(1, 'invite', 12); ok(not xport.GetPosse(1), 'not before they say yes')
commands.posse(2, { 'accept' }); local p = xport.GetPosse(1); ok(p and #p.members == 2 and p.leader == 11 and p.name == 'The L11 Posse' and p.leaderSrc == 1, 'posse'); ok(xport.InSamePosse(1, 2) and not xport.InSamePosse(1, 3) and xport.IsLeader(1) and not xport.IsLeader(2), 'exports'); ok(#xport.GetMembers(2) == 2 and #xport.GetMembers(3) == 1, 'members')
act(2, 'invite', 13); ok(tip(2):find('only ask') or tip(2):find('leader'), 'member cannot ask'); act(1, 'invite', 13); act(3, 'refuse', 11); ok(tip(1):find('will not ride'), 'refused'); clock = clock + 1000; act(1, 'invite', 13); run(125000); act(3, 'join', 11); ok(tip(3):find('run out'), 'invite runs out'); act(1, 'invite', 13); act(3, 'join', 11); ok(#xport.GetMembers(1) == 3, 'three')
act(1, 'rename', nil, ' <b>Dust^1  Devils '); ok(xport.GetPosse(1).name == 'bDust1 Devils', 'name cleaned: ' .. xport.GetPosse(1).name); act(2, 'rename', nil, 'Mine'); ok(xport.GetPosse(1).name ~= 'Mine', 'leader only')
players[3].at = vector3(500, 0, 0); ok(#xport.GetNearbyMembers(1, 100) == 2, 'near'); sent = {}; commands.pc(2, { 'hi', 'all' }); ok(got('chat:addMessage', 1) and got('chat:addMessage', 3) and not got('chat:addMessage', 4), 'posse chat'); sent = {}; run(2500); ok(#got('sb_posse:where', 2) == 3 and not got('sb_posse:where', 4), 'on the map')
-- the leader loses connection: seat kept, lead goes on, back later under another id
leave(1); run(4000); p = xport.GetPosse(2); ok(p.leader == 12 and #p.members == 3 and not p.members[1].online, 'seat kept'); come(9, 11); run(4000); ok(xport.InSamePosse(9, 2) and got('sb_posse:posse', 9), 'back in'); leave(9); run(700000); ok(#xport.GetPosse(2).members == 2, 'seat lost'); come(1, 11); run(4000); ok(not xport.GetPosse(1), 'out')
fire('sb_posse:watch', 1, true); s = got('sb_posse:state', 1); ok(#s.friends == 3, 'friends are still there: ' .. #s.friends); act(2, 'kick', 13); ok(not xport.GetPosse(2) and not xport.GetPosse(3), 'one rider is no posse')
act(1, 'unfriend', 12); ok(not db['11>12'] and not xport.AreFriends(1, 2), 'unfriended'); act(2, 'request', 11); act(1, 'accept', 12); for _, i in ipairs({ 2, 3, 4 }) do act(1, 'invite', 10 + i); act(i, 'join', 11) end; ok(#xport.GetMembers(1) == 4, 'four'); act(1, 'disband'); ok(not xport.GetPosse(1) and not xport.GetPosse(4), 'disbanded')

-- bounties: real clients for riders 1 and 2
local B = serverWorld('sb_bounties'); load(B, 'sb_bounties/config.lua'); load(B, 'sb_bounties/server/main.lua'); run(1000)
local C = B.Config; local board = C.Boards.Valentine; local at = vector3(board.x, board.y, board.z)
local nextEnt = 1000
local function client(src)
    local E = setmetatable({}, { __index = function(_, k) local v = rawget(_G, k); if v ~= nil then return v end if type(k) == 'string' and k:match('^%u%l') then return function() return 0 end end end })
    local W = { on = {}, nui = {}, notes = {}, E = E }
    E.Wait, E.CreateThread, E.GetGameTimer = Wait, function(f) go(f) end, function() return clock end; E.print = function() end
    E.joaat = function(x) return x end; E.Citizen = { InvokeNative = function() return 7 end }
    E.Config = C; E.PlayerPedId = function() return -src end; E.PlayerId = function() return src end; E.GetActivePlayers = function() local t = {}; for q in pairs(players) do t[#t + 1] = q end return t end; E.GetPlayerServerId = function(q) return q end; E.GetPlayerPed = function(q) return -q end
    E.GetEntityCoords = function(e) if e < 0 then return players[-e] and players[-e].at or vector3(0, 0, 0) end return ents[e].at end; E.IsEntityDead = function(e) if e < 0 then return players[-e] ~= nil and players[-e].dead == true end return ents[e].dead == true end
    E.DoesEntityExist = function(e) return e ~= nil and (e < 0 or (ents[e] ~= nil and players[src] and #(ents[e].at - players[src].at) < 400)) end; E.DoesBlipExist = function() return true end
    E.NetworkDoesNetworkIdExist = function(k) return E.DoesEntityExist(k) end; E.NetworkGetEntityFromNetworkId = function(k) return k end; E.NetworkGetNetworkIdFromEntity = function(k) return k end
    E.IsPedDeadOrDying = function(e) return ents[e].dead == true end; E.IsPedHogtied = function(e) return ents[e].tied == true end; E.IsEntityAttached = function(e) return ents[e].tied == true end
    E.IsPedShooting = function() return false end; E.HasEntityBeenDamagedByEntity = function() return false end; E.IsPlayerFreeAimingAtEntity = function() return false end
    E.IsModelInCdimage = function() return true end; E.HasModelLoaded = E.IsModelInCdimage; E.GetGroundZFor_3dCoord = function(_, _, z) return true, z - 60 end; E.UiPromptHasStandardModeCompleted = function() return false end
    E.CreatePed = function(_, x, y, z) nextEnt = nextEnt + 1; ents[nextEnt] = { at = vector3(x, y, z), by = src }; return nextEnt end; E.DeletePed = function(e) ents[e] = nil end
    E.TaskCombatPed = function(p, who) W.fights = W.fights or {}; W.fights[#W.fights + 1] = who end
    E.SetBlipCoords = function(_, x) W.mark = x end
    E.GetResourceState = function() return 'started' end; E.GetCurrentResourceName = function() return 'sb_bounties' end
    E.RegisterNetEvent = function(k, f) W.on[k] = f end; E.AddEventHandler = function() end; E.RegisterNUICallback = function(k, f) W.nui[k] = f end; E.RegisterCommand = function() end
    E.TriggerServerEvent = function(k, ...) fire(k, src, ...) end
    local note = function(...) W.notes[#W.notes + 1] = table.concat({ ... }, ' ') end
    E.exports = { vorp_core = { GetCore = function() return { NotifyObjective = note, NotifyRightTip = note, NotifySimpleTop = note, Callback = { TriggerAwait = function(k, ...) return cb(k, src, ...) end } } end }, sb_posse = { IsMember = function(_, q) return xport.InSamePosse(src, q) end } }
    clients[src] = W; load(E, 'sb_bounties/client/main.lua'); return W
end
local function said(W, t) for _, x in ipairs(W.notes) do if x:find(t, 1, true) then return true end end return false end
local function up(W, name) local f, i = W.nui.accept, 1; while true do local k, v = debug.getupvalue(f, i); if not k then break end; if k == name then return v end; i = i + 1 end end
local function mission(W) local f = W.on['sb_bounties:client:riders']; return select(2, debug.getupvalue(f, 1)) end
local function poster() for _ = 1, 2 do for _, q in pairs(cb('sb_bounties:getBoard', 1, 'Valentine').posters) do return q.id, q end; run(31 * 60000) end end        -- all taken: wait for new ones
local function setBoard(W) local f = W.nui.accept; for i = 1, 20 do local k = debug.getupvalue(f, i); if k == 'currentBoardKey' then debug.setupvalue(f, i, 'Valentine') return end end error('no board') end
local function take(W, src) local id, q = poster(); setBoard(W); go(function() W.nui.accept({ id = id }, function() end) end); return q end
local function reset() for s in pairs(clients) do commands.bountycancel(s) end; run(3000); for k in pairs(ents) do ents[k] = nil end; for i = 1, 4 do players[i].at = at; players[i].dead = nil end; for _, w in pairs(clients) do w.notes, w.fights = {}, nil end; sent = {}; money = {} end
for i = 1, 4 do players[i].at = at end
local c1 = client(1); local c2 = client(2); local c3 = client(3)
-- alone, as it was
local q = take(c1, 1); run(1000); local m = mission(c1); ok(m and m.riders == 1 and not mission(c2), 'alone'); local hide = vector3(m.hideout.x, m.hideout.y, m.hideout.z)
players[1].at = hide + vector3(200, 0, 0); run(9000); ok(m.stage == 'search' and m.host and ents[m.target], 'found'); players[1].at = hide; run(2000); ok(m.stage == 'chase', 'seen'); ents[m.target].tied = true; run(1000); ok(m.stage == 'deliver', 'tied'); local boss = m.target; ents[boss].at = at; players[1].at = at; run(6000)
ok(money[11] == q.reward and not mission(c1) and not ents[boss], 'paid in full alone: ' .. tostring(money[11]) .. ' of ' .. q.reward); reset()
q = take(c1, 1); run(1000); players[1].at = hide; players[1].dead = true; run(1000); ok(not mission(c1) and said(c1, 'You died'), 'alone: death ends it'); reset()
-- together
act(1, 'invite', 12); act(2, 'join', 11); act(1, 'invite', 13); act(3, 'join', 11)
q = take(c1, 1); run(1000); m = mission(c1); local m2, m3 = mission(c2), mission(c3); ok(m and m2 and m3 and m.riders == 3 and m2.riders == 3 and not mission(clients[4] or c1) ~= nil, 'everyone is on it'); ok(m.gangSize == math.max(0, math.min(8, q.gang + 2)), 'more gunmen'); ok(cb('sb_bounties:getBoard', 2, 'Valentine').hasActive, 'one hunt at a time')
hide = vector3(m.hideout.x, m.hideout.y, m.hideout.z); players[2].at = hide + vector3(150, 0, 0); run(9000); ok(m2.host and m2.stage == 'search' and not m.host and m.stage == 'search' and m3.stage == 'search', 'the first one there brings the target in'); local count = 0; for _ in pairs(ents) do count = count + 1 end; ok(count == m2.gangSize + 1, 'only once'); ok(c3.mark ~= nil, 'the far rider sees the marker move')
players[3].at = hide; run(3000); ok(m2.stage == 'chase' and m3.stage == 'chase' and m.stage == 'chase', 'a rider without the host role is seen'); local who = {}; for _, w in ipairs(c2.fights or {}) do who[w] = true end; ok(m2.gangSize < 2 or (who[-2] or who[-3]), 'they fight')
m2.behaviour = 'fight'; players[2].dead = true; run(2500); ok(m3.host and not m3.taking and not m2.host and m3.target == m2.targetNet, 'the host died: another takes over'); ok(mission(c1) and mission(c2), 'the hunt goes on')
ents[m3.target].tied = true; run(2000); ok(m3.stage == 'deliver' and m.stage == 'deliver' and m2.stage == 'deliver', 'tied, all know'); boss = m3.target
players[2].dead = nil; players[2].at = at; players[1].at = at + vector3(2000, 0, 0); players[3].at = at; ents[boss].at = at; run(7000)
local total = q.reward * 1.25; ok(math.abs(money[12] - math.floor(total / 2 * 100) / 100) < .001 and money[12] == money[13] and not money[11], 'two were there, two are paid ' .. tostring(money[12])); ok(not mission(c1) and not mission(c2) and not mission(c3) and said(c1, 'too far'), 'over for all'); local before = money[12]; ok(cb('sb_bounties:handIn', 2).ok == false and money[12] == before, 'never twice'); reset()
-- giving up leaves it to the others; leaving the posse too; the last one ends it
q = take(c2, 2); run(1000); players[1].at = hide; m = mission(c1); hide = vector3(m.hideout.x, m.hideout.y, m.hideout.z); players[1].at = hide + vector3(100, 0, 0); players[3].at = players[1].at; run(9000); ok(m.host or mission(c3).host, 'host'); local h, o = m.host and 1 or 3, m.host and 3 or 1; boss = mission(clients[h]).target
commands.bountycancel(h); run(1500); ok(not mission(clients[h]) and mission(clients[o]).host and ents[boss] and mission(clients[o]).riders == 2, 'cancelled for one only'); act(2, 'leave'); run(500); ok(not mission(c2) and mission(clients[o]).riders == 1, 'left the posse, left the hunt'); commands.bountycancel(o); run(500); ok(not mission(clients[o]) and not ents[boss], 'ended')
reset(); act(1, 'disband'); act(1, 'invite', 12); act(2, 'join', 11); q = take(c1, 1); run(1000); players[1].at = hide; m = mission(c1); hide = vector3(m.hideout.x, m.hideout.y, m.hideout.z); players[1].at = hide + vector3(100, 0, 0); run(9000); ok(m.host, 'host'); players[1].dead = true; run(1500); ok(not mission(c1) and not mission(c2) and said(c2, 'Failed'), 'nobody near the target: lost for all')
reset(); q = take(c1, 1); run(1000); leave(2);  clients[2] = nil; run(4000); ok(mission(c1).riders == 1, 'one lost connection'); come(8, 12, at); local c8 = client(8); run(4000); ok(mission(c8) and mission(c1).riders == 2, 'back on the hunt'); act(1, 'invite', 13); act(3, 'join', 11); run(500); ok(mission(c3) and mission(c1).riders == 3, 'a new rider joins the hunt')
sec = sec + 46 * 60; run(31000); ok(not mission(c1) and not mission(c3) and not mission(c8), 'time runs out for all')
print(n .. ' posse and bounty checks passed')

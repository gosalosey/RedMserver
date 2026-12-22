-- Offline test of the ticket desk (server/main.lua) with a pretend game round it.   lua tools/test_trains_desk.lua
local D = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_trains/'
local mt = {}
local function V(x, y, z, w) return setmetatable({ x = x, y = y, z = z, w = w }, mt) end
vector3, vector4 = V, V
for _, f in ipairs { 'config', 'shared/track', 'shared/rail', 'server/plan' } do dofile(D .. f .. '.lua') end
local n, bad = 0, 0
local function ok(c, m) n = n + 1; if not c then bad = bad + 1; print('FAIL ' .. m) end end

local clock, kvp, ev, sent, tips, pos, money, id = 0, {}, {}, {}, {}, {}, { 10.0, 10.0 }, { 'c1', 'c2' }
function GetGameTimer() return clock end
function GetPlayerPed(s) return s end
function GetEntityCoords(s) return pos[s] end
function GetNumPlayerIndices() return 1 end
function SetResourceKvp(k, v) kvp[k] = v end
function DeleteResourceKvp(k) kvp[k] = nil end
function GetResourceKvpString(k) return kvp[k] end
json = { encode = function(t) return t end, decode = function(t) if t == 'null' then return nil end return t end }
function TriggerClientEvent(e, s, d) sent[e] = d end
function RegisterNetEvent(e, f) ev[e] = f end
AddEventHandler = RegisterNetEvent
local loop
function CreateThread(f) loop = coroutine.create(f) end
function Wait() coroutine.yield() end
local function char(s)
    return { charIdentifier = id[s], money = money[s], addCurrency = function(_, v) money[s] = money[s] + v end, removeCurrency = function(_, v) money[s] = money[s] - v end }
end
exports = { vorp_core = { GetCore = function() return {
    NotifyRightTip = function(s, m) tips[#tips + 1] = m end,
    getUser = function(s) return id[s] and { getUsedCharacter = char(s) } end } end } }
math.randomseed(3); local real = math.randomseed; math.randomseed = function() end
dofile(D .. 'server/main.lua')
math.randomseed = real

local function run(ms) for _ = 1, ms // 250 do clock = clock + 250; local good, e = coroutine.resume(loop); if not good then error(e) end end end
local function send(e, s, ...) run(1000); source = s; ev['sb_trains:' .. e](...) end
local function lasttip() return tips[#tips] or '' end
local S, K, T = Config.Stations, Plan.tickets, Plan.trains
local function idx(k) for i, s in ipairs(S) do if s.key == k then return i end end end
local val, sd = idx 'valentine', idx 'stdenis'
local function near(a, b) return math.abs(a - b) < 0.001 end
run(1000)
local far = V(0, 0, 0)
pos[1], pos[2] = far, far

send('talk', 1, val); ok(not sent['sb_trains:open'], 'no window from afar')
send('buy', 1, val, sd); ok(money[1] == 10 and not K.c1, 'no ticket from afar')
pos[1] = S[val].clerk
send('talk', 1, val)
local o = sent['sb_trains:open']
ok(o and #o.list == #S - 1 and o.name == 'Valentine', 'window')
for _, x in ipairs(o.coming) do ok(#x.to > 0 and x.secs >= 0, 'coming') end
for _, x in ipairs(o.list) do ok(x.fare >= .75 and x.fare <= 4 and x.ride > 0, 'fare ' .. x.name); print(('%-22s $%.2f  train in %4.1f min, ride %4.1f min'):format(x.name, x.fare, x.board / 60, x.ride / 60)) end
for _, x in ipairs { 0, -1, 99, 1.5, 'x', val } do send('buy', 1, val, x) end
send('buy', 1, val); send('buy', 1, 'x', sd); send('buy', 1, 0, sd); send('buy', 1, 99, sd); send('talk', 1, nil); send('refund', 1, nil); send('aboard', 1, 'x')
ok(money[1] == 10 and not K.c1, 'nonsense buys nothing')
money[1] = 0.5; send('buy', 1, val, sd); ok(money[1] == .5 and not K.c1 and lasttip():find('costs'), 'poor')
money[1] = 10
send('buy', 1, val, sd)
local paid = 10 - money[1]
ok(paid > 1 and K.c1 and K.c1.train and kvp['ticket:c1'], 'bought'); print(lasttip())
source = 1; ev['sb_trains:buy'](val, sd); ok(near(money[1], 10 - paid), 'twice at once')
send('buy', 1, val, idx 'rhodes'); ok(near(money[1], 10 - paid) and lasttip():find('already'), 'one ticket each')
send('refund', 1, val); ok(near(money[1], 10) and not K.c1 and not kvp['ticket:c1'], 'money back')
send('refund', 1, val); ok(near(money[1], 10), 'only once')

-- a ride: buy, wait, get on, get off
local function engine(t, back) local x, y, z = Rail.where(t.way, t.s - (back or 0)); return V(x, y, z) end
send('buy', 1, val, sd)
local k, t = K.c1, T[K.c1.train]
send('aboard', 1, t.id); ok(not k.aboard, 'not on a train that is elsewhere')
local w = 0; while t.at ~= val and w < 5000 do run(1000); w = w + 1 end
ok(t.at == val and lasttip():find('at the platform'), 'it came'); print('waited', w)
pos[1] = engine(t, 40)
send('aboard', 1, t.id); ok(k.aboard and k.used, 'on board'); print(lasttip())
send('refund', 1, val); ok(near(money[1], 10 - paid), 'no money back for a used ticket')
w = 0; while not k.arrived and w < 5000 do run(1000); w = w + 1; pos[1] = engine(t, 40) end
ok(t.at == sd, 'there'); print('rode', w, lasttip())
run(70000); ok(t.at == sd, 'waits for them to get off')
pos[1] = S[sd].clerk; send('aboard', 1, false); ok(not K.c1 and not kvp['ticket:c1'], 'ticket used up')
run(1000); ok(t.at == nil or t.wait == 0, 'and goes on')

-- a missed train, a restart, another character
send('buy', 1, sd, val); k = K.c1; t = T[k.train]; pos[1] = far
w = 0; while k.train and w < 5000 do run(1000); w = w + 1 end
ok(not k.train and K.c1 == k and lasttip():find('missed'), 'missed, ticket still good')
source = 1; ev.playerDropped(); ok(not K.c1 and kvp['ticket:c1'], 'kept while away')
pos[1] = S[val].clerk; send('again', 1, val); ok(lasttip():find('right here') or lasttip():find('starts at'), 'wrong station')
pos[1] = S[sd].clerk; send('again', 1, sd); ok(K.c1 and K.c1.train, 'next train for it')
id[1] = 'c3'; run(12000); ok(not K.c1 and kvp['ticket:c1'], 'other character'); send('talk', 1, sd); ok(not sent['sb_trains:open'].ticket, 'has no ticket'); id[1] = 'c1'

-- no ticket: the conductor; and getting off early
t = T[2]; w = 0; while t.v < 15 do run(1000) end
pos[2] = engine(t, 30); send('talk', 2, 0); sent['sb_trains:open'] = nil
pos[2] = engine(t, 30); send('aboard', 2, t.id); ok(lasttip():find('no ticket'), 'free rider told')
pos[2] = engine(t, 30); send('talk', 2, 0); ok(sent['sb_trains:open'] and sent['sb_trains:open'].station == 0, 'conductor')
local to = sent['sb_trains:open'].list[3].i
pos[2] = engine(t, 30); send('buy', 2, 0, to); ok(K.c2 and K.c2.aboard and money[2] < 10, 'bought on board')
pos[2] = far; send('aboard', 2, false); ok(K.c2 and not K.c2.train and K.c2.used, 'off early')
local m = money[2]; pos[2] = S[val].clerk; send('refund', 2, val); ok(money[2] == m and not K.c2, 'no money for that one')
send('note', 1, 'evil', 'x'); send('note', 1, 'made', 'train 1', 'own')
print(bad == 0 and ('ALL %d CHECKS PASSED'):format(n) or ('%d of %d FAILED'):format(bad, n))
os.exit(bad == 0 and 0 or 1)

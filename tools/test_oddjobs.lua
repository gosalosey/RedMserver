-- Server-side checks for sb_oddjobs. Run: lua test_oddjobs.lua
local R = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_oddjobs/'
local pass, fail = 0, 0
local function ok(c, m) if c then pass = pass + 1 else fail = fail + 1 print('FAIL ' .. m) end end

function vector3(x, y, z) return { x = x, y = y, z = z } end
local handlers, sent, tips, cash, clock, ostime = {}, {}, {}, 0, 0, 1000000
local pos = vector3(0, 0, 0)
function RegisterNetEvent(n, f) handlers[n] = f end
function AddEventHandler(n, f) handlers[n] = f end
function TriggerClientEvent(n, src, a) table.insert(sent, { n, a }) end
function GetPlayerPed() return 1 end
function GetEntityCoords() return pos end
function GetGameTimer() return clock end
os.time = function() return ostime end
local char = { charIdentifier = 7, addCurrency = function(_, kind, v) assert(kind == 0) cash = cash + v end }
char.addCurrency = function(kind, v) cash = cash + v end
exports = { vorp_core = { GetCore = function() return {
    NotifyRightTip = function(src, m) table.insert(tips, m) end,
    getUser = function() return { getUsedCharacter = char } end } end } }
dofile(R .. 'config.lua')
dofile(R .. 'server/main.lua')

local function fire(n, ...) source = 1 handlers[n](...) end
local function last() for i = #sent, 1, -1 do if sent[i][1] == 'sb_oddjobs:job' then return sent[i][2] end end end
local g = Config.Givers[1].at

-- asking from far away does nothing
pos = vector3(g.x + 20, g.y, g.z); fire('sb_oddjobs:ask', 1); ok(#sent == 0, 'far ask ignored')
fire('sb_oddjobs:ask', 'x'); fire('sb_oddjobs:ask', 999); ok(#sent == 0, 'bad giver ignored')
pos = g; fire('sb_oddjobs:ask', 1); ok(last() and last().done == 0, 'job given')
-- collecting before done pays nothing
fire('sb_oddjobs:collect'); ok(cash == 0, 'no pay early')
local M = last().marks
ok(#M == 4, 'four rings')
for i = 1, 4 do for k = i + 1, 4 do ok(math.sqrt((M[i].x-M[k].x)^2+(M[i].y-M[k].y)^2) >= Config.Apart, 'rings apart') end
    local d = math.sqrt((M[i].x-g.x)^2+(M[i].y-g.y)^2); ok(d >= Config.Near - .01 and d <= Config.Far + .01, 'ring distance') end
-- placing: small moves kept, big moves and junk refused
fire('sb_oddjobs:place', { { x = M[1].x + 2, y = M[1].y, z = g.z - 1 }, { x = M[2].x + 30, y = M[2].y, z = g.z }, 'junk', { x = 0/0, y = 0, z = 0 } })
M = last().marks
ok(M[1].placed and not M[2].placed and not M[3].placed and not M[4].placed, 'place checks')
fire('sb_oddjobs:place', { { x = M[1].x + 5, y = M[1].y, z = g.z } }); ok(last().marks[1].x == M[1].x, 'placed once')
local function at(m, dx) return vector3(m.x + (dx or 0), m.y, m.z + 1) end
-- outside a ring
pos = vector3(g.x, g.y + 0.1, g.z); fire('sb_oddjobs:begin'); ok(tips[#tips]:find('Stand in'), 'not in ring')
-- quick done is refused
pos = at(M[1]); fire('sb_oddjobs:begin'); clock = clock + 3000; fire('sb_oddjobs:done'); ok(last().done == 0, 'too quick')
-- walking off during work is refused
fire('sb_oddjobs:begin'); clock = clock + 11000; pos = at(M[1], 4); fire('sb_oddjobs:done'); ok(last().done == 0, 'moved off')
clock = clock + 20000; fire('sb_oddjobs:done'); ok(last().done == 0, 'done without begin')
local function spot(k) pos = at(last().marks[k]); fire('sb_oddjobs:begin'); clock = clock + 10000; fire('sb_oddjobs:done') end
spot(1); ok(last().done == 1 and last().marks[1].done, 'ring 1')
spot(1); ok(last().done == 1, 'same ring refused')
spot(2); spot(3); spot(4); ok(last().done == 4, 'four rings done')
pos = vector3(g.x + 10, g.y, g.z); fire('sb_oddjobs:collect'); ok(cash == 0, 'collect away from giver refused')
pos = g; fire('sb_oddjobs:ask', 1); ok(cash >= 1.5 and cash <= 3.0, 'paid ' .. cash); ok(last() == nil, 'job cleared')
fire('sb_oddjobs:collect'); ok(cash <= 3.0, 'no double pay')
fire('sb_oddjobs:ask', 1); ok(tips[#tips]:find('Nothing right now'), 'rest after a job')
ostime = ostime + 30; fire('sb_oddjobs:ask', 1); local before = cash
fire('sb_oddjobs:ask', 1); ok(last() == nil and cash == before, 'quit no pay')
local function whole()
    ostime = ostime + 30; pos = g; fire('sb_oddjobs:ask', 1)
    if last() then spot(1); spot(2); spot(3); spot(4) end; pos = g; fire('sb_oddjobs:ask', 1)
end
ostime = (ostime // 3600 + 1) * 3600; cash = 0
for _ = 1, 15 do whole() end
ok(math.abs(cash - Config.HourCap) < 1e-6, 'capped at ' .. cash)
ok(tips[#tips]:find('enough work'), 'cap message')
ostime = ostime + 3600; whole(); ok(cash > Config.HourCap, 'new hour pays')
for _ = 1, 300 do ostime = ostime + 3600; pos = g; fire('sb_oddjobs:ask', 1); ok(#last().marks == 4, 'always four rings'); fire('sb_oddjobs:ask', 1) end
print(('%d passed, %d failed'):format(pass, fail))

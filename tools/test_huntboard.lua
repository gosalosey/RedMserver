-- Server checks for sb_huntboard. Run: lua test_huntboard.lua
local R = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_huntboard/'
local pass, fail = 0, 0
local function ok(c, m) if c then pass = pass + 1 else fail = fail + 1 print('FAIL ' .. m) end end
package.path = 'C:/Users/Jay/AppData/Local/Temp/claude/s/221319756679/scratchpad/?.lua;' .. package.path
json = require('minijson')
function vector3(x, y, z) return { x = x, y = y, z = z } end
local handlers, sent, tips, cash, ostime, kvp = {}, {}, {}, 0, 1000000, {}
local pos = vector3(0, 0, 0)
function RegisterNetEvent(n, f) handlers[n] = f end
function AddEventHandler(n, f) handlers[n] = f end
function TriggerClientEvent(n, src, a) sent[#sent + 1] = { n, a } end
function GetPlayerPed() return 1 end
function GetEntityCoords() return pos end
function GetResourceKvpString(k) return kvp[k] end
function SetResourceKvp(k, v) kvp[k] = v end
function DeleteResourceKvp(k) kvp[k] = nil end
function GetResourceState() return 'missing' end
os.time = function() return ostime end
local char = { charIdentifier = 3, addCurrency = function(kind, v) assert(kind == 0) cash = cash + v end }
exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) tips[#tips + 1] = m end,
    getUser = function() return { getUsedCharacter = char } end } end } }
dofile(R .. 'config.lua'); dofile(R .. 'server/main.lua')
local function fire(n, ...) source = 1 handlers[n](...) end
local function last() for i = #sent, 1, -1 do if sent[i][1] == 'sb_huntboard:contract' then return sent[i][2] end end end
local B = Config.Butchers[1].at

pos = vector3(B.x + 30, B.y, B.z); fire('sb_huntboard:take'); ok(last() == nil, 'far from butcher')
pos = B; fire('sb_huntboard:take'); local c = last(); ok(c and c.got == 0, 'contract given')
local name = c.name
-- wrong animal, wrong place, skinned don't count
handlers['sb_huntboard:sold'](1, 'Nothing', 3, 'pelt'); ok(json.decode(kvp['h:3']).got == 0, 'wrong animal')
pos = vector3(B.x + 50, B.y, B.z); handlers['sb_huntboard:sold'](1, name, 3, 'pelt'); ok(json.decode(kvp['h:3']).got == 0, 'away from butcher')
pos = Config.Butchers[5].at; handlers['sb_huntboard:sold'](1, name, nil, 'skinned'); ok(json.decode(kvp['h:3']).got == 0, 'skinned no')
if c.good then handlers['sb_huntboard:sold'](1, name, 1, 'pelt'); ok(json.decode(kvp['h:3']).got == 0, 'poor refused') end
handlers['sb_huntboard:sold']('x', name, 3, 'pelt'); ok(json.decode(kvp['h:3']).got == 0, 'bad src')
for i = 1, c.need do handlers['sb_huntboard:sold'](1, name, i % 2 == 0 and 3 or nil, i % 2 == 0 and 'pelt' or 'carcass') end
ok(cash == c.bonus, 'bonus paid ' .. cash); ok(not kvp['h:3'] and last() == nil, 'cleared')
handlers['sb_huntboard:sold'](1, name, 3, 'pelt'); ok(cash == c.bonus, 'no extra')
pos = B; fire('sb_huntboard:take'); ok(last() == nil, 'rest')
ostime = ostime + 121; fire('sb_huntboard:take'); ok(last(), 'new'); fire('sb_huntboard:take'); ok(last() == nil and not kvp['h:3'], 'dropped')
ostime = ostime + 121; fire('sb_huntboard:take'); ostime = ostime + Config.TimeLimit * 60 + 1; fire('sb_huntboard:hello'); ok(last() == nil and tips[#tips]:find('ran out'), 'lapsed')
-- hour cap
ostime = (ostime // 3600 + 1) * 3600; cash = 0
for _ = 1, 15 do ostime = ostime + 121; pos = B; fire('sb_huntboard:take'); local k = json.decode(kvp['h:3'])
    for _ = 1, k.need do handlers['sb_huntboard:sold'](1, k.name, 3, 'pelt') end end
ok(cash <= Config.HourCap and cash > Config.HourCap - 16, 'hour cap ' .. cash)
for _, k in ipairs(Config.Contracts) do ok(k.from <= k.to and k.bonus > 0, 'contract ' .. k.name) end
print(('%d passed, %d failed'):format(pass, fail))

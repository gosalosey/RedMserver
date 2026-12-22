-- Server-side checks for sb_contracts. Run: lua test_contracts.lua
local R = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_contracts/'
local pass, fail = 0, 0
local function ok(c, m) if c then pass = pass + 1 else fail = fail + 1 print('FAIL ' .. m) end end
package.path = 'C:/Users/Jay/AppData/Local/Temp/claude/s/221319756679/scratchpad/?.lua;' .. package.path
json = require('minijson')

function vector3(x, y, z) return { x = x, y = y, z = z } end
local handlers, sent, tips, cash, ostime, kvp, bag = {}, {}, {}, 0, 1000000, {}, {}
local pos = vector3(0, 0, 0)
function RegisterNetEvent(n, f) handlers[n] = f end
function AddEventHandler(n, f) handlers[n] = f end
function TriggerClientEvent(n, src, a) table.insert(sent, { n, a }) end
function GetPlayerPed() return 1 end
function GetEntityCoords() return pos end
function GetResourceKvpString(k) return kvp[k] end
function SetResourceKvp(k, v) kvp[k] = v end
function DeleteResourceKvp(k) kvp[k] = nil end
os.time = function() return ostime end
local char = { charIdentifier = 7, addCurrency = function(kind, v) assert(kind == 0) cash = cash + v end }
exports = {
    vorp_core = { GetCore = function() return { NotifyRightTip = function(_, m) table.insert(tips, m) end,
        getUser = function() return { getUsedCharacter = char } end } end },
    vorp_inventory = {
        getItemCount = function(_, _, _, item) return bag[item] or 0 end,
        subItem = function(_, _, item, n) if (bag[item] or 0) < n then return false end bag[item] = bag[item] - n return true end },
}
setmetatable(exports.vorp_inventory, { __index = function() error('unexpected inventory call') end })
dofile(R .. 'config.lua')
dofile(R .. 'server/main.lua')

local function fire(n, ...) source = 1 handlers[n](...) end
local function last() for i = #sent, 1, -1 do if sent[i][1] == 'sb_contracts:order' then return sent[i][2] end end end
local S = Config.Stores
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- prices
for s = 1, #S do for d = 1, #Config.Drops do
    local p, km = Price(s, d, 1.3)
    ok(p >= 0 and p <= Config.MaxPay, 'price in range')
end end
local near, far = Price(1, 1, 1), Price(1, 9 + 5, 1)    -- Valentine store -> Valentine stable vs Tumbleweed store
ok(far > near, 'farther pays more')

pos = vector3(S[1].at.x + 20, S[1].at.y, S[1].at.z); fire('sb_contracts:take', 1, 'timber'); ok(last() == nil, 'far from counter')
pos = S[1].at
fire('sb_contracts:take', 1, 'junk'); fire('sb_contracts:take', 99, 'timber'); fire('sb_contracts:take', '1', 'timber'); ok(last() == nil, 'bad input')
fire('sb_contracts:take', 1, 'timber'); local o = last()
ok(o and o.count >= 12 and o.count <= 45, 'order given')
ok(dist(Config.Drops[o.drop].at, S[1].at) >= Config.MinTrip, 'drop is far enough')
local item = json.decode(kvp['c:7']).item
ok(item == 'wood' or item == 'hwood' or item == 'fibers', 'timber item')
-- a second order elsewhere refused
pos = S[2].at; fire('sb_contracts:take', 2, 'stone'); ok(tips[#tips]:find('already'), 'one order at a time')
-- delivering in the wrong place
local D = Config.Drops[o.drop].at
pos = S[2].at; fire('sb_contracts:deliver'); ok(cash == 0, 'wrong place')
-- not enough goods
pos = D; bag[item] = o.count - 1; fire('sb_contracts:deliver'); ok(cash == 0 and bag[item] == o.count - 1, 'short refused')
ok(tips[#tips]:find('You have'), 'short message')
-- relog keeps it
fire('sb_contracts:hello'); ok(last() and last().drop == o.drop, 'kept after relog')
bag[item] = o.count + 5; fire('sb_contracts:deliver')
ok(math.abs(cash - o.pay) < 1e-9, 'paid ' .. cash); ok(bag[item] == 5, 'goods taken'); ok(last() == nil and not kvp['c:7'], 'order cleared')
fire('sb_contracts:deliver'); ok(math.abs(cash - o.pay) < 1e-9, 'no double pay')
-- rest
pos = S[1].at; fire('sb_contracts:take', 1, 'stone'); ok(last() == nil, 'rest after delivery')
ostime = ostime + 61; fire('sb_contracts:take', 1, 'stone'); o = last(); ok(o, 'stone order')
local si = json.decode(kvp['c:7']).item
ok(({ rock = 1, iron = 1, coal = 1, copper = 1, clay = 1, salt = 1 })[si], 'stone item')
-- call off at the same counter
fire('sb_contracts:take', 1, 'stone'); ok(last() == nil and not kvp['c:7'], 'called off')
-- time limit
ostime = ostime + 61; fire('sb_contracts:take', 1, 'timber'); ok(last(), 'new order')
ostime = ostime + Config.TimeLimit * 60 + 1; fire('sb_contracts:hello'); ok(last() == nil and tips[#tips]:find('ran out'), 'expired')
-- hour cap
ostime = (ostime // 3600 + 1) * 3600; cash = 0
for _ = 1, 12 do
    ostime = ostime + 61; pos = S[6].at; fire('sb_contracts:take', 6, 'timber')
    local c = json.decode(kvp['c:7'] or 'null')
    if c then bag[c.item] = 100; pos = Config.Drops[c.drop].at; fire('sb_contracts:deliver') end
end
ok(cash <= Config.HourCap + 1e-9 and cash > Config.HourCap - 1, 'hour cap ' .. cash)
print(('%d passed, %d failed'):format(pass, fail))

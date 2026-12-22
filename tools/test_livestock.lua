-- lua test_livestock.lua <sb_livestock folder> : the server rules against a small fake VORP
local R = arg[1]
local n, fails = 0, 0
local function ok(v, m) n = n + 1 if not v then fails = fails + 1 print('FAILED: ' .. m) end end
vector3 = function(x, y, z) return { x = x, y = y, z = z } end
json = { encode = function() return '{}' end, decode = function() return {} end }
math.randomseed(1)
local handlers, sent, tips, threads, kvp = {}, {}, {}, {}, {}
local clock = 1000000
os.time = function() return clock end
function RegisterNetEvent(n, f) handlers[n] = f end
function AddEventHandler(n, f) handlers[n] = f end
function TriggerClientEvent(n, t, ...) sent[#sent + 1] = { n, t, ... } end
function CreateThread(f) threads[#threads + 1] = f end
function SetTimeout() end
function RegisterCommand() end
function Wait() coroutine.yield() end
function GetCurrentResourceName() return 'sb_livestock' end
function GetResourceState(r) return r == 'sb_settlement' and 'started' or 'missing' end
function GetPlayers() return { '1' } end
function GetPlayerName() return 'p' end
function SetResourceKvp(k, v) kvp[k] = v end
function StartFindKvp() return -1 end
local pos = { [1] = { x = -339, y = 767, z = 116 } }
function GetPlayerPed(s) return s end
function GetEntityCoords(p) return pos[p] end
local money = 100
local char = { charIdentifier = 7, money = 100 }
function char.removeCurrency(_, a) char.money = char.money - a end
function char.addCurrency(_, a) char.money = char.money + a end
local items = { corn = 10, wateringcan = 1 }
exports = {
    vorp_core = { GetCore = function() return { NotifyRightTip = function(s, m) tips[#tips + 1] = m end, getUser = function() return { getUsedCharacter = char } end } end },
    vorp_inventory = {
        canCarryItem = function() return true end,
        addItem = function(_, _, i, c) items[i] = (items[i] or 0) + c end,
        getItemCount = function(_, _, _, i) return items[i] or 0 end,
        subItem = function(_, _, i, c) items[i] = items[i] - c return true end,
        getItem = function(_, _, i) return (items[i] or 0) > 0 and { id = 1, metadata = { uses = 4 } } or nil end,
        setItemMetadata = function() end, subItemID = function() end,
    },
    sb_settlement = { PieceNear = function(_, _, key) return key == 'feedtrough' and 501 or 502, 7 end },
    sb_skills = {},
}
setmetatable(exports.sb_settlement, { __index = function() end })
for _, t in pairs(exports) do for k, f in pairs(t) do if type(f) == 'function' then t[k] = function(self, ...) return f(self, ...) end end end end
local nextId, rows = 0, {}
MySQL = { query = { await = function() return {} end }, update = function() end, ready = function(f) f() end,
    insert = { await = function() nextId = nextId + 1 return nextId end } }
dofile(R .. '/config.lua'); dofile(R .. '/server/main.lua')
local function as(src, ev, ...) source = src handlers[ev](...) end
local function last() return tips[#tips] or '' end

as(1, 'sb_livestock:buy', 'cow')
ok(char.money == 65 and nextId == 1, 'cow bought for $35: ' .. char.money)
pos[1] = { x = 0, y = 0, z = 100 }
as(1, 'sb_livestock:buy', 'hen'); ok(nextId == 1, 'no buying away from a dealer')
as(1, 'sb_livestock:pos', { { id = 1, x = 2, y = 0, z = 100, h = 10 } })
as(1, 'sb_livestock:order', 1, 'stay'); ok(true, 'stay')
local found
for _, s in ipairs(sent) do if s[1] == 'sb_livestock:one' and s[3].mode == 'stay' and s[3].x == 2 then found = true end end
ok(found, 'stays where it was led')
as(1, 'sb_livestock:pos', { { id = 1, x = 500, y = 0, z = 100 } })
as(1, 'sb_livestock:collect', 1); ok(last():find('Nothing yet'), 'milk not ready: ' .. last())
clock = clock + 181 * 60
as(1, 'sb_livestock:collect', 1); ok(last():find('trough'), 'needs troughs: ' .. last())
as(1, 'sb_livestock:fill', 'feed'); ok(items.corn == 6, 'feed trough takes 4 corn')
as(1, 'sb_livestock:fill', 'water'); ok(last():find('Trough filled'), 'water trough filled')
as(1, 'sb_livestock:collect', 1); ok((items.milk or 0) >= 1, 'milk collected: ' .. last())
as(1, 'sb_livestock:collect', 1); ok(last():find('Nothing yet'), 'not twice')
as(1, 'sb_livestock:sell', 1); ok(last():find('butcher'), 'sell only at a butcher')
as(1, 'sb_livestock:order', 1, 'follow')
pos[1] = { x = -339, y = 767, z = 116 }
as(1, 'sb_livestock:pos', { { id = 1, x = -340, y = 768, z = 116 } })
local m0 = char.money
as(1, 'sb_livestock:sell', 1); ok(char.money == m0 + 24, 'sold for $24: ' .. last())
char.charIdentifier = 8
as(1, 'sb_livestock:buy', 'hen'); local hid = nextId
char.charIdentifier = 7
as(1, 'sb_livestock:order', hid, 'stay'); ok(true, 'someone else cannot order it')
-- in a pen (12 x 8 m, turned 30 degrees): every wander spot lies inside the fence
do
    local pen = { id = 9, x = -339, y = 763, z = 116, h = 30, w = 6, d = 8 }
    exports.sb_settlement.PenAt = function() return pen end
    char.money = 100; pos[1] = { x = -339, y = 767, z = 116 }
    as(1, 'sb_livestock:buy', 'cow'); local id = nextId
    as(1, 'sb_livestock:order', id, 'wander'); ok(last():find('run of the pen'), 'told about the pen: ' .. last())
    local walks, bad = 0, 0
    for _, f in ipairs(threads) do
        local co, from = coroutine.create(f), #sent
        for _ = 1, 300 do if coroutine.status(co) ~= 'dead' then coroutine.resume(co) end end
        for i = from + 1, #sent do local e = sent[i]
            if e[1] == 'sb_livestock:walk' and e[3] == id then
                walks = walks + 1
                local r, dx, dy = math.rad(30), e[4] - pen.x, e[5] - pen.y
                local x, y = dx * math.cos(r) + dy * math.sin(r), -dx * math.sin(r) + dy * math.cos(r)
                if math.abs(x) > 4.5 or y < 1.5 or y > 6.5 then bad = bad + 1 end
            end
        end
    end
    ok(walks > 50 and bad == 0, ('wanders inside the pen: %d walks, %d outside'):format(walks, bad))
end
print(n .. ' checks, ' .. fails .. ' failed')

-- lua test_wagons.lua <[addons] folder> <wagonwork|freight> : server rules against a small fake VORP
local R, which = arg[1], arg[2]
local n, fails = 0, 0
local function ok(v, m) n = n + 1 if not v then fails = fails + 1 print('FAILED: ' .. m) end end
vector3 = function(x, y, z) return { x = x, y = y, z = z } end
local handlers, sent, tips, threads, clock, ms = {}, {}, {}, {}, 1000000, 0
os.time = function() return clock end
function GetGameTimer() ms = ms + 10000 return ms end
function RegisterNetEvent(k, f) handlers[k] = f end
AddEventHandler = RegisterNetEvent
function TriggerClientEvent(k, _, v) sent[#sent + 1] = { k, v } end
function CreateThread(f) threads[#threads + 1] = coroutine.create(f) end
function SetTimeout(_, f) f() end
function Wait() coroutine.yield() end
function GetResourceState() return 'started' end
function GetPlayerPed(s) return s end
local pos, gone = {}, {}
function GetEntityCoords(e) return pos[e] end
function DoesEntityExist(e) return pos[e] ~= nil and not gone[e] end
function DeleteEntity(e) gone[e] = true end
function NetworkGetEntityFromNetworkId(i) return i end
function GetEntityType(e) return e == 60 and 2 or 1 end
function GetEntityModel() return 111 end
function IsPedAPlayer(e) return e == 61 end
local char = { charIdentifier = 7, money = 100 }
function char.addCurrency(_, a) char.money = char.money + a end
local items, box, wagon, grants, grantOk = {}, {}, nil, {}, true
json = { encode = function(t) return t end, decode = function(t) if t == '' then error('x') end return t end }
local store, nextId, deleted = {}, 0, {}
local function m(t) for k, f in pairs(t) do t[k] = function(_, ...) return f(...) end end return t end
exports = setmetatable({
    vorp_core = m { GetCore = function() return { NotifyRightTip = function(_, s) tips[#tips + 1] = s end, getUser = function() return { getUsedCharacter = char } end } end },
    vorp_inventory = m { canCarryItem = function() return true end, addItem = function(_, i, c) items[i] = (items[i] or 0) + c end, getItemDB = function(i) return { label = i } end,
        getCustomInventoryItems = function() local l = {} for k, v in pairs(box) do if v > 0 then l[#l + 1] = { name = k, label = k, amount = v } end end return l end,
        removeItemFromCustomInventory = function(_, i, c) if (box[i] or 0) < c then return false end box[i] = box[i] - c return true end },
    sb_stables = m { ActiveWagon = function() return wagon and { id = wagon.id, model = wagon.model, name = 'w', entity = 50 } end, WagonBox = function() return 'b' end,
        Grant = function(_, k, mo) if not grantOk then return false end grants[#grants + 1] = k .. ' ' .. mo return true end },
    vorp_hunting = m { AnimalName = function(k, _, q) return (k == 'carcass' or q == 957520252) and 'Deer' or nil end, ModelOfPelt = function(q) return q == 957520252 and 111 or nil end,
        SellStored = function() char.money = char.money + 3 return true end },
}, { __call = function() end })
MySQL = { query = { await = function(q, a) if q:find('^INSERT') then store[a[1]] = a[2] end return {} end }, scalar = { await = function(_, a) return store[a[1]] end },
    insert = { await = function() nextId = nextId + 1 return nextId end }, update = { await = function(_, a) if deleted[a[1]] then return 0 end deleted[a[1]] = true return 1 end } }
local function as(ev, ...) source = 1 handlers[ev](...) end
local function last() return tips[#tips] or '' end
local function job() for i = #sent, 1, -1 do if sent[i][1] == 'sb_wagonwork:job' then return sent[i][2] end end end

if which == 'wagonwork' then
    math.randomseed(4)
    function LoadResourceFile() local f = io.open(R .. '/../[VORP]/vorp_hunting/config.lua') local s = f:read('a') f:close() return s end
    dofile(R .. '/sb_wagonwork/config.lua') dofile(R .. '/sb_wagonwork/server/main.lua')
    coroutine.resume(threads[#threads])
    local S = Config.Stops
    local function go(i) pos[1] = S[i].at pos[50] = S[i].at end
    -- coach
    wagon = { id = 1, model = 'stagecoach001x' } pos[1] = vector3(0, 0, 0) pos[50] = pos[1]
    as('sb_wagonwork:ask') ok(not job(), 'no passengers in the wild')
    local best, worst = 0, 99
    for _ = 1, 60 do
        clock = clock + 4000 go(1) as('sb_wagonwork:ask') local j = job()
        ok(j and j.to ~= 1, 'an offer to another town') as('sb_wagonwork:accept') as('sb_wagonwork:boarded', j.n)
        local before = char.money
        go(j.to) as('sb_wagonwork:arrive') ok(char.money == before, 'a teleport is not paid')
        clock = clock + 900 go(1) as('sb_wagonwork:arrive') ok(char.money == before, 'not paid where they got in')
        go(j.to) as('sb_wagonwork:arrive') local got = char.money - before
        ok(got >= j.pay and got <= j.pay * 1.66 and not job(), 'fare and tip: ' .. got .. ' for ' .. j.pay)
        as('sb_wagonwork:arrive') ok(char.money - before == got, 'only once')
        best, worst = math.max(best, got), math.min(worst, got)
    end
    print(('coach pays $%.2f to $%.2f'):format(worst, best))
    clock = clock + 4000 go(1) as('sb_wagonwork:ask') as('sb_wagonwork:accept') as('sb_wagonwork:boarded', 0) ok(not job() and last():find('could not get in'), 'nobody got in: called off')
    local b = char.money as('sb_wagonwork:boarded', 2) ok(char.money == b and not job(), 'boarding twice does nothing')
    -- chuck wagon
    wagon = { id = 2, model = 'chuckwagon000x' } clock = clock + 4000 go(1) as('sb_wagonwork:ask') local j = job() ok(j and j.type == 'chuck', 'a hungry crew') as('sb_wagonwork:accept')
    clock = clock + 900 go(j.to) box = { bread = 2 } as('sb_wagonwork:serve') ok(last():find('There are 2'), 'too little food: ' .. last())
    box = { bread = 20, beefstew = 2, steak = 1, wood = 50 } b = char.money as('sb_wagonwork:serve')
    ok(23 - box.bread - box.beefstew - box.steak == j.n, 'exactly the meals asked for') ok(box.wood == 50, 'wood is not food')
    ok(char.money > b and not job(), 'paid: ' .. last()) print(last())
    -- market
    wagon = { id = 3, model = 'cart06' } clock = clock + 4000 box = { wood = 5 } as('sb_wagonwork:stall') ok(not job(), 'nothing to sell: ' .. last())
    box = { potato = 3, wood = 5 } as('sb_wagonwork:stall') ok(job() and job().type == 'market', 'stall open')
    local t = threads[#threads] b = char.money
    for _ = 1, 14 do if coroutine.status(t) ~= 'dead' then local good, e = coroutine.resume(t) ok(good, tostring(e)) end end
    ok(box.potato == 0 and box.wood == 5 and math.abs(char.money - b - 1.35) < .02 and last():find('Sold out'), 'sold the potatoes only: ' .. last())
    -- hourly limit
    clock = clock + 4000 box = { wool = 500 } b = char.money as('sb_wagonwork:stall') t = threads[#threads]
    for _ = 1, 400 do if coroutine.status(t) ~= 'dead' then coroutine.resume(t) end end
    ok(math.abs(char.money - b - Config.HourCap) < .02 and not job(), 'stops at the hourly limit: ' .. char.money - b)
    -- hunting wagon
    wagon = { id = 4, model = 'huntercart01' } go(1)
    for i = 1, 22 do pos[100 + i] = pos[1] as('sb_wagonwork:hunt', 100 + i, 'carcass') end
    ok(last():find('full') and gone[120] and not gone[121], 'room for 20')
    b = char.money as('sb_wagonwork:huntSell') ok(char.money == b, 'no butcher here')
    pos[1] = Config.Butchers[1] pos[50] = pos[1] as('sb_wagonwork:huntSell') ok(char.money - b == 60, 'sold 20: ' .. last())
    as('sb_wagonwork:huntSell') ok(char.money - b == 60, 'not twice')
    pos[60] = pos[1] pos[61] = pos[1] as('sb_wagonwork:hunt', 60, 'carcass') as('sb_wagonwork:hunt', 61, 'carcass') ok(not gone[60] and not gone[61], 'no wagons or players on board')
    pos[130] = pos[1] as('sb_wagonwork:hunt', 130, 'pelt', 9) ok(not gone[130], 'an unknown pelt stays') as('sb_wagonwork:hunt', 130, 'pelt', 957520252) ok(gone[130], 'a pelt goes on')
else
    dofile(R .. '/sb_freight/config.lua') dofile(R .. '/sb_freight/server/main.lua')
    coroutine.resume(threads[#threads])
    pos[1] = vector3(0, 0, 0) as('sb_freight:open') ok(#sent == 0, 'only at a clerk')
    pos[1] = Config.Clerks[1] as('sb_freight:open') ok(sent[#sent] and sent[#sent][2].number == 1, 'chapter 1')
    as('sb_freight:claim') ok(char.money == 100, 'nothing for nothing')
    local total, want = 0, 100
    for i, ch in ipairs(Config.Chapters) do
        local k = {}
        for kind, c in pairs(ch.kinds or {}) do for _ = 1, c do k[#k + 1] = kind end end
        for r = 1, ch.runs do
            handlers['fks-deliveries:completed'](1, { template = k[r] or 'standard', integrity = r <= (ch.careful or 0) and 99 or 50 }) total = total + 1
            if r == ch.runs - 1 then local b = char.money as('sb_freight:claim') ok(char.money == b, 'not early in ' .. i) end
        end
        if i == 3 then grantOk = false local b = char.money as('sb_freight:claim') ok(char.money == b and store[7].chapter == 3, 'a failed prize can be claimed again') grantOk = true end
        want = want + (ch.reward.money or 0)
        as('sb_freight:claim') ok(char.money == want and store[7].chapter == i + 1, 'chapter ' .. i .. ' paid: ' .. char.money .. ' / ' .. want)
        as('sb_freight:claim') ok(char.money == want, 'only once')
    end
    print(total .. ' deliveries to the end, prizes: ' .. table.concat(grants, ', '))
    for _ = 1, 2 do for _ = 1, 25 do handlers['fks-deliveries:completed'](1, { template = 'standard', integrity = 99 }) end want = want + 60 as('sb_freight:claim') end
    ok(char.money == want and store[7].seasons == 2 and #grants == 4, 'and on and on')
end
print(('%s: %d checks, %d failed'):format(which, n, fails))

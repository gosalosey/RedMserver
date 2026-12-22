-- lua test_mailcamp.lua <[addons] folder> : the real server scripts of sb_mail and sb_camp with a made-up player
local R, n = arg[1], 0
local function ok(v, m) n = n + 1; if not v then error('FAILED: ' .. m, 2) end end
function vector3(x, y, z) return { x = x, y = y, z = z } end
vector4 = function(x, y, z, w) return { x = x, y = y, z = z, w = w } end
local clock, H, tips, sent, kv, bag, use, me, ents = 1e6, {}, {}, {}, {}, {}, {}, { at = vector3(0, 0, 0) }, {}
local money, full = 0, false
local real = os.time
os.time = function() return 1700000000 + clock // 1000 end
GetGameTimer = function() return clock end
joaat = function(s) local h = 5381; for i = 1, #s do h = (h * 33 + s:lower():byte(i)) & 0xFFFFFFFF end return h end
GetPlayerPed = function() return 1 end
GetEntityCoords = function(e) return e == 1 and me.at or ents[e].at end
NetworkGetEntityFromNetworkId = function(i) return ents[i] and i or 0 end
DoesEntityExist = function(e) return ents[e] ~= nil end
NetworkGetEntityOwner = function(e) return ents[e].owner end
GetEntityModel = function(e) return ents[e].model end
GetEntityType = function(e) return ents[e].type end
DeleteEntity = function(e) ents[e] = nil end
GetCurrentResourceName = function() return 'x' end
GetResourceKvpString = function(k) return kv[k] end; SetResourceKvp = function(k, v) kv[k] = v end; DeleteResourceKvp = function(k) kv[k] = nil end
RegisterNetEvent = function(k, f) H[k] = f end; AddEventHandler = RegisterNetEvent
TriggerClientEvent = function(k, s, ...) sent[k] = { ... } end
local char = { charIdentifier = 7, addCurrency = function(t, v) assert(t == 0 and v > 0); money = money + v end }
local Core = { getUser = function() return { getUsedCharacter = char } end, NotifyRightTip = function(_, m) tips[#tips + 1] = m end }
local Inv = { registerUsableItem = function(_, i, f) use[i] = f end, closeInventory = function() end, getItemCount = function(_, _, _, i) return bag[i] or 0 end,
    subItem = function(_, _, i, c) bag[i] = (bag[i] or 0) - c return true end, addItem = function(_, _, i, c) if full then return false end bag[i] = (bag[i] or 0) + c return true end }
exports = { vorp_core = { GetCore = function() return Core end }, vorp_inventory = Inv }
local function fire(k, ...) source = 5; H[k](...) end
local function run(f) dofile(R .. '/' .. f) end

run('sb_mail/config.lua'); run('sb_mail/server/main.lua')
ok(#Config.Offices == 7, 'seven offices')
for _, o in ipairs(Config.Offices) do ok(#o.stops >= Config.Parcels, o.name); for _, s in ipairs(o.stops) do ok(not s.name:find('[\128-\255]') and s.name ~= '', s.name) end end
fire('sb_mail:start', 1); ok(not sent['sb_mail:round'], 'not from afar')
for _, bad in ipairs({ 'x', 99, -1, 1.5 }) do clock = clock + 1000; fire('sb_mail:start', bad) end; fire('sb_mail:deliver'); ok(money == 0, 'nothing for nonsense')
local lo, hi, hour = 1e9, 0, 0
for round = 1, 30 do
    local i = (round - 1) % 7 + 1
    local o = Config.Offices[i]
    clock = clock + 3600000; me.at = o.at; fire('sb_mail:start', i)
    local v, start = sent['sb_mail:round'][1], money
    ok(v and v.n == 1 and v.of == 5, 'a round of five')
    local seen = {}
    for k = 1, 5 do
        v = sent['sb_mail:round'][1]; ok(v.n == k and not seen[v.stop], 'new address'); seen[v.stop] = true
        local was = money; clock = clock + 1000
        me.at = vector3(0, 0, 0); fire('sb_mail:deliver'); ok(money == was and sent['sb_mail:round'][1].n == k, 'only at the door')
        clock = clock + 200000; me.at = o.stops[v.stop].at; fire('sb_mail:deliver')
        local p = money - was; ok(p >= .749 and p <= 2.501, 'pay ' .. p); lo, hi = math.min(lo, p), math.max(hi, p)
        was = money; fire('sb_mail:deliver'); ok(money == was, 'not twice')
    end
    ok(not sent['sb_mail:round'][1].stop, 'all delivered'); clock = clock + 1000; me.at = o.at
    ents[50] = { at = o.cart, owner = round % 2 == 0 and 5 or 6, model = joaat('cart06') }
    local was = money; fire('sb_mail:finish', 50); ok(math.abs(money - was - (round % 2 == 0 and 1.5 or 0)) < 1e-6, 'cart money only for your own cart'); ok(sent['sb_mail:round'][1] == nil, 'finished')
    clock = clock + 1000; fire('sb_mail:finish', 50); ok(money - was <= 1.500001, 'once'); fire('sb_mail:start', i); ok(sent['sb_mail:round'][1] == nil, 'a minute of rest')
end
-- teleporting is not paid
clock = clock + 3600000; me.at = Config.Offices[6].at; fire('sb_mail:start', 6)
for _ = 1, 5 do local v = sent['sb_mail:round'][1]; clock = clock + 600; me.at = Config.Offices[6].stops[v.stop].at; local w = money; fire('sb_mail:deliver'); local d = money - w; ok(d == 0 or d < 1, 'too fast') end
clock = clock + 1000; me.at = Config.Offices[6].at; fire('sb_mail:finish')
-- the hour, the clock, giving up
clock = (clock // 3600000 + 2) * 3600000 - (1700000000 % 3600) * 1000 + 1000; local w = money
for _ = 1, 20 do
    sent['sb_mail:round'] = {}; clock = clock + 61000; me.at = Config.Offices[6].at; fire('sb_mail:start', 6)
    for _ = 1, 5 do local v = sent['sb_mail:round'][1]; if v then clock = clock + 14000; me.at = vector3(0, 0, 0); local s = Config.Offices[6].stops[v.stop]; clock = clock + 11000; me.at = s.at; fire('sb_mail:deliver') end end
    clock = clock + 1000; me.at = Config.Offices[6].at; fire('sb_mail:finish')
    if clock % 3600000 > 3300000 then break end
end
ok(money - w <= 80.01, 'capped by the hour ' .. (money - w))
clock = clock + 7200000; me.at = Config.Offices[1].at; fire('sb_mail:start', 1); ok(sent['sb_mail:round'][1], 'started'); clock = clock + 1000; w = money; fire('sb_mail:finish', 50); ok(money == w and not sent['sb_mail:round'][1], 'giving up pays nothing')
clock = clock + 100000; fire('sb_mail:start', 1); clock = clock + 46 * 60000; me.at = Config.Offices[1].stops[sent['sb_mail:round'][1].stop].at; fire('sb_mail:deliver'); ok(money == w and not sent['sb_mail:round'][1], 'too late')
print(('mail: $%.2f to $%.2f a parcel'):format(lo, hi))

H, tips = {}, {}
run('sb_camp/config.lua'); run('sb_camp/server.lua')
for item in pairs(Config.Things) do
    bag[item] = 1
    fire('sb_camp:place'); ok(bag[item] == 1, 'only after using it')
    use[item]({ source = 5 }); ok(sent['sb_camp:try'][1] == item and bag[item] == 1, 'looks for a place first')
    fire('sb_camp:place'); ok(bag[item] == 0 and kv['out:7'] == item, 'put down'); fire('sb_camp:place'); ok(bag[item] == 0, 'not twice')
    bag[item] = 1; use[item]({ source = 5 }); fire('sb_camp:place'); ok(bag[item] == 1, 'one camp at a time'); bag[item] = 0
    ents = { [60] = { type = 3, owner = 5 }, [61] = { type = 3, owner = 9 }, [62] = { type = 1, owner = 5 } }
    fire('sb_camp:props', { 60, 61, 62 }); fire('sb_camp:props', 'x')
    full = true; fire('sb_camp:pack'); ok(bag[item] == 0 and kv['out:7'] == item, 'kept when it does not fit'); full = false
    ok(ents[61] and ents[62] and not ents[60], 'only its own things are removed')
    fire('sb_camp:pack'); ok(bag[item] == 1 and not kv['out:7'], 'packed up'); fire('sb_camp:pack'); ok(bag[item] == 1, 'only once')
    use[item]({ source = 5 }); fire('sb_camp:place'); fire('playerDropped'); ok(bag[item] == 0, 'left'); fire('sb_camp:pack'); ok(bag[item] == 1, 'handed back at the next login')
    bag[item] = 0; use[item]({ source = 5 }); fire('sb_camp:place'); ok(not kv['out:7'], 'not without having one')
end
print(('mail and camp: %d checks passed'):format(n))

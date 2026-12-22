-- Server checks for sb_skills. Run: lua test_skills.lua
local R = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_skills/'
local pass, fail = 0, 0
local function ok(c, m) if c then pass = pass + 1 else fail = fail + 1 print('FAIL ' .. m) end end
local db, sent, ostime, exported, handlers = {}, {}, 7200000, {}, {}
MySQL = {
    query = { await = function(q, a) if q:find('^SELECT') then local r = {} for k, v in pairs(db) do local id, s = k:match('(%d+):(.+)') if tonumber(id) == a[1] then r[#r + 1] = { skill = s, xp = v } end end return r end return {} end },
    update = function(q, a) db[a[1] .. ':' .. a[2]] = a[3] end,
    ready = function(f) f() end,
}
function exports(n, f) exported[n] = f end
function RegisterNetEvent(n, f) handlers[n] = f end
function AddEventHandler(n, f) handlers[n] = f end
function TriggerClientEvent(n, src, ...) sent[#sent + 1] = { n, ... } end
os.time = function() return ostime end
local cid = 5
setmetatable(_G, { __index = function(_, k) if k == 'exports' then return nil end end })
exports = setmetatable({ vorp_core = { GetCore = function() return { getUser = function() return { getUsedCharacter = { charIdentifier = cid } } end } end } }, { __call = function(_, n, f) exported[n] = f end })
dofile(R .. 'config.lua')
dofile(R .. 'server/main.lua')

ok(LevelOf(0) == 1 and LevelOf(99) == 1 and LevelOf(100) == 2 and LevelOf(3200) == 10 and LevelOf(99999) == 10, 'levels')
ok(Level(1, 'mining') == 1 and Perk(1, 'mining') == 1, 'start at 1')
Add(1, 'mining', 'x'); Add(1, 'nope', 10); Add(1, 'mining', -5); Add(1, 'mining', 0/0); ok(next(db) == nil, 'junk ignored')
Add(1, 'mining', 150); ok(Level(1, 'mining') == 2 and sent[#sent][1] == 'sb_skills:levelUp', 'level up note')
Add(1, 'mining', 1000); ok(db['5:mining'] == 400, 'hour cap: ' .. tostring(db['5:mining']))
ostime = ostime + 3600; Add(1, 'mining', 1000); ok(db['5:mining'] == 800, 'next hour')
for _ = 1, 20 do ostime = ostime + 3600; Add(1, 'mining', 400) end
ok(db['5:mining'] == 3200 and Level(1, 'mining') == 10, 'max')
ok(math.abs(Perk(1, 'mining') - 1.27) < 1e-9, 'perk 27%')
ok(Level(1, 'fishing') == 1, 'skills separate')
cid = 6; ok(Level(1, 'mining') == 1, 'characters separate')
local lucky = 0; cid = 5; for _ = 1, 10000 do if Lucky(1, 'mining') then lucky = lucky + 1 end end
ok(lucky > 2400 and lucky < 3000, 'lucky about 27%: ' .. lucky)
handlers['sb_skills:ask'](); ok(sent[#sent][1] == 'sb_skills:show' and #sent[#sent][2] == 7, 'panel data')
print(('%d passed, %d failed'):format(pass, fail))

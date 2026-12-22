-- Chopping and mining (server): counts the strikes, hands out what they bring and wears the tools.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local jobs, last = {}, {}                   -- src -> { kind, spot, at }; src -> when they last began
local spots = { tree = {}, rock = {} }      -- { x, y, z, left, need, till, entry }: begun or finished
local MIN_GAP = 700                         -- ms between strikes; the real swing is slower

-- skills (sb_skills): XP for the work, and a small bonus at higher levels; does nothing if sb_skills is not running
local function skillOn() return GetResourceState('sb_skills') == 'started' end
local function skillAdd(src, s, n) if skillOn() then pcall(function() exports.sb_skills:Add(src, s, n) end) end end
local function skillPerk(src, s) if not skillOn() then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, s) end) return ok and tonumber(v) or 1 end
local function skillLucky(src, s) if not skillOn() then return false end local ok, v = pcall(function() return exports.sb_skills:Lucky(src, s) end) return ok and v == true end

local function tell(src, msg) Core.NotifyRightTip(src, msg, 4000) end
local function near(src, p, reach)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local c = GetEntityCoords(ped)
    return (c.x - p.x) ^ 2 + (c.y - p.y) ^ 2 + (c.z - p.z) ^ 2 < reach * reach
end
local function spotAt(kind, p)
    local apart, now = Config.Kinds[kind].apart, os.time()
    for i = #spots[kind], 1, -1 do
        local s = spots[kind][i]
        if now > s.till then table.remove(spots[kind], i)
        elseif (s.x - p.x) ^ 2 + (s.y - p.y) ^ 2 + (s.z - p.z) ^ 2 < apart * apart then return s end
    end
end
-- rich spots: worked out from a secret number, so nothing about them is ever sent to the players
local secret, period, taken = 0, nil, {}
local function shift()
    local now = os.time() // (Config.RichHours * 3600)
    if now == period then return end
    period, taken = now, {}
    local kept, n = (GetResourceKvpString('rich') or ''):match('^(%d+):(%d+)$')
    if tonumber(kept) == now then secret = tonumber(n)
    else secret = math.random(1, 2000000000); SetResourceKvp('rich', now .. ':' .. secret) end
end
local function mix(a, b, c, d)
    local h = 0x9E3779B9
    for _, v in ipairs({ a, b, c, d }) do
        h = ((h ~ (v & 0xFFFFFFFF)) * 0x01000193 + 0x7F4A7C15) & 0xFFFFFFFF
        h = h ~ (h >> 15); h = (h * 0x2C1B3C6D) & 0xFFFFFFFF; h = h ~ (h >> 12)
    end
    return h
end
local function rich(kind, p)                             -- -> the key of the rich spot this is in
    local r = Config.Rich[kind]
    if not r then return end
    shift()
    local i, j = math.floor(p.x / r.cell), math.floor(p.y / r.cell)
    local k = kind == 'tree' and 1 or 2
    if mix(secret, i, j, k) % r.one ~= 0 then return end
    local play = r.cell / 2 - r.radius
    local x = (i + .5) * r.cell + (mix(secret, i, j, k + 10) / 0xFFFFFFFF * 2 - 1) * play
    local y = (j + .5) * r.cell + (mix(secret, i, j, k + 20) / 0xFFFFFFFF * 2 - 1) * play
    local key = kind .. i .. ':' .. j
    if (p.x - x) ^ 2 + (p.y - y) ^ 2 < r.radius ^ 2 and (taken[key] or 0) < r.jobs then return key end
end
local function number(v) return type(v) == 'number' and v == v and math.abs(v) < 1e5 end

RegisterNetEvent('sb_gather:start', function(kind, at, model)
    local src = source
    local k = type(kind) == 'string' and Config.Kinds[kind]
    local p = (type(at) == 'vector3' or type(at) == 'table') and at or nil
    local entry = k and math.type(model) == 'integer' and Catalog[kind][model & 0xFFFFFFFF]
    if not entry or not p or not number(p.x) or not number(p.y) or not number(p.z) or not near(src, p, 7.0) then return TriggerClientEvent('sb_gather:no', src) end
    local now = GetGameTimer()
    jobs[src] = nil
    if (last[src] or -1e9) + 400 > now then return TriggerClientEvent('sb_gather:no', src) end
    last[src] = now
    if not Inv:getItem(src, k.tool) then tell(src, 'You need a ' .. k.tool .. '.'); return TriggerClientEvent('sb_gather:tool', src, nil) end
    local main = Config.Yields[entry.class].always[1]
    if not Inv:canCarryItem(src, main[1], main[2]) then tell(src, 'Your satchel is too full.'); return TriggerClientEvent('sb_gather:no', src) end
    local s = spotAt(kind, p)
    if s and s.left <= 0 then return TriggerClientEvent('sb_gather:no', src, vector3(s.x, s.y, s.z), s.till - os.time()) end
    if not s then
        local need = Config.Strikes[entry.size]
        s = { x = p.x, y = p.y, z = p.z, left = need, need = need, entry = entry, till = os.time() + 600 }         -- half done: kept for 10 minutes
        table.insert(spots[kind], s)
    end
    jobs[src] = { kind = kind, spot = s, at = now }
    TriggerClientEvent('sb_gather:go', src, s.left, s.need)
end)

local felt = {}
RegisterNetEvent('sb_gather:feel', function(kind, at)    -- you stand right at it: does it look special?
    local src, now = source, GetGameTimer()
    local p = (type(at) == 'vector3' or type(at) == 'table') and at or nil
    if type(kind) ~= 'string' or not Config.Kinds[kind] or not p or not number(p.x) or not number(p.y) or not number(p.z) then return end
    if (felt[src] or -1e9) + 250 > now or not near(src, p, 7.0) then return end
    felt[src] = now
    if rich(kind, p) then TriggerClientEvent('sb_gather:rich', src, p) end
end)

local function wear(src, k)                              -- one tree or rock older -> is it broken?
    local item = Inv:getItem(src, k.tool)
    if not item then return true end
    local meta = item.metadata or {}
    local left = math.min(tonumber(meta.durability) or Config.ToolLife, Config.ToolLife) - 1
    if left <= 0 then
        Inv:subItem(src, k.tool, 1, meta)
        tell(src, 'Your ' .. k.tool .. ' broke.')
        return true
    end
    local new = {}
    for a, b in pairs(meta) do new[a] = b end
    new.durability, new.description = left, 'Condition ' .. left .. ' of ' .. Config.ToolLife
    Inv:setItemMetadata(src, item.id, new, 1)
    if left == 10 then tell(src, 'Your ' .. k.tool .. ' will not last much longer.') end
    return false
end
local function reward(src, entry, kind, hot)
    local y, f, got, full = Config.Yields[entry.class], Config.SizeFactor[entry.size], {}, false
    local r = hot and Config.Rich[kind]
    if r then f = f * r.amount end
    f = f * skillPerk(src, kind == 'tree' and 'woodcutting' or 'mining')
    local function give(item, a, b)
        local n = math.max(1, math.floor(math.random(a, b) * f + .5))
        while n > 0 and not Inv:canCarryItem(src, item, n) do n, full = n // 2, true end         -- as much as fits
        if n > 0 and Inv:addItem(src, item, n) ~= false then got[#got + 1] = { Config.Labels[item] or item, n } end
    end
    for _, v in ipairs(y.always) do give(v[1], v[2], v[3]) end
    for _, v in ipairs(y.extra) do if math.random() * 100 < v[2] * (r and r.extra or 1) then give(v[1], v[3], v[4]) end end
    f = 1                                                -- rare finds: one at a time
    for _, v in ipairs(Config.Rare[kind]) do if math.random() * 100 < (r and v[3] or v[2]) then give(v[1], 1, 1) end end
    if full then tell(src, 'Your satchel is too full for all of it.') end
    return got
end
RegisterNetEvent('sb_gather:strike', function(clean)
    local src = source
    local j, now = jobs[src], GetGameTimer()
    if not j or j.at + MIN_GAP > now then return end
    j.at = now
    local s, k = j.spot, Config.Kinds[j.kind]
    if s.left <= 0 then jobs[src] = nil; return TriggerClientEvent('sb_gather:no', src, vector3(s.x, s.y, s.z), s.till - os.time()) end      -- somebody else finished it
    if not near(src, s, 7.0) then jobs[src] = nil; return TriggerClientEvent('sb_gather:no', src) end
    s.left = s.left - (clean == true and 2 or 1)
    if s.left > 0 then return TriggerClientEvent('sb_gather:left', src, s.left, s.need) end
    s.left, s.till, jobs[src] = 0, os.time() + Config.RestMinutes * 60, nil        -- settled before anything waits
    if not Inv:getItem(src, k.tool) then return TriggerClientEvent('sb_gather:tool', src, nil) end
    local hot = rich(j.kind, s)
    if hot then
        taken[hot] = (taken[hot] or 0) + 1
        if taken[hot] >= Config.Rich[j.kind].jobs then tell(src, Config.Rich[j.kind].dry) end
    end
    local got = reward(src, s.entry, j.kind, hot)
    skillAdd(src, j.kind == 'tree' and 'woodcutting' or 'mining', 15)
    local broke = wear(src, k)
    TriggerClientEvent('sb_gather:done', src, vector3(s.x, s.y, s.z), got, Config.RestMinutes * 60)
    if broke then TriggerClientEvent('sb_gather:tool', src, nil) end
end)
RegisterNetEvent('sb_gather:stop', function() jobs[source] = nil end)
AddEventHandler('playerDropped', function() jobs[source], last[source], felt[source] = nil, nil, nil end)

for kind, k in pairs(Config.Kinds) do                    -- use the tool: take it in hand or put it away
    Inv:registerUsableItem(k.tool, function(data)
        Inv:closeInventory(data.source)
        TriggerClientEvent('sb_gather:tool', data.source, kind)
    end, GetCurrentResourceName())
end
print('[sb_gather] ready')

-- Farming (server): plants live in sb_crops. Growth only counts while a plant is watered.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local plants, ready, busy = {}, false, {}

local function tell(src, msg) Core.NotifyRightTip(src, msg, 4500) end
local function cid(src) local u = Core.getUser(src) local c = u and u.getUsedCharacter return c and tonumber(c.charIdentifier) or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end return GetEntityCoords(ped) end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function claimOf(src, at)
    if GetResourceState('sb_settlement') ~= 'started' then return nil end
    local ok, id = pcall(function() return exports.sb_settlement:ClaimAccess(src, at) end)
    return ok and id or nil
end
local function skillAdd(src, n) if GetResourceState('sb_skills') == 'started' then pcall(function() exports.sb_skills:Add(src, 'farming', n) end) end end
local function skillPerk(src) if GetResourceState('sb_skills') ~= 'started' then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, 'farming') end) return ok and tonumber(v) or 1 end

-- growth so far, in seconds, counting only watered time
local function grown(p, now)
    local g = p.grown
    local wetEnd = math.min(now, p.wet)
    if wetEnd > p.last then g = g + (wetEnd - p.last) end
    return g
end
local function settle(p, now) p.grown, p.last = grown(p, now), now end
local function state(p, now)
    local c = Config.Crops[p.seed]
    local need = c.grow * 60
    local g = grown(p, now)
    return { id = p.id, seed = p.seed, x = p.x, y = p.y, z = p.z, ripe = g >= need, pct = math.min(100, math.floor(g / need * 100)), wet = p.wet > now }
end
local function save(p) MySQL.update('UPDATE sb_crops SET grown = ?, wet = ?, last = ? WHERE id = ?', { p.grown, p.wet, p.last, p.id }) end
local function sendAll(target)
    local now, out = os.time(), {}
    for _, p in pairs(plants) do out[#out + 1] = state(p, now) end
    TriggerClientEvent('sb_farming:all', target or -1, out)
end
local function sendOne(p) TriggerClientEvent('sb_farming:one', -1, state(p, os.time())) end

for seed in pairs(Config.Crops) do
    Inv:registerUsableItem(seed, function(data)
        local src = data.source
        Inv:closeInventory(src)
        TriggerClientEvent('sb_farming:plantHere', src, seed)
    end, GetCurrentResourceName())
end

RegisterNetEvent('sb_farming:plant', function(seed)
    local src = source
    local c = type(seed) == 'string' and Config.Crops[seed]
    local id, p = cid(src), where(src)
    if not ready or not c or not id or not p or busy[src] then return end
    local at = { x = p.x, y = p.y, z = p.z - 0.98 }
    local claim = claimOf(src, at)
    if not claim then return tell(src, 'Plant on your own claim (or one you are allowed on).') end
    local n = 0
    for _, q in pairs(plants) do
        if q.claim == claim then n = n + 1 end
        if dist(q, at) < Config.Spacing then return tell(src, 'Too close to another plant.') end
    end
    if n >= Config.MaxPerClaim then return tell(src, ('This claim already has %d plants.'):format(Config.MaxPerClaim)) end
    busy[src] = true
    if Inv:subItem(src, seed, 1) == false then busy[src] = nil return tell(src, 'You have no seeds of that kind.') end
    local now = os.time()
    local ok, newId = pcall(MySQL.insert.await, 'INSERT INTO sb_crops (claim, owner, seed, x, y, z, grown, wet, last, planted) VALUES (?,?,?,?,?,?,0,0,?,?)',
        { claim, id, seed, at.x, at.y, at.z, now, now })
    busy[src] = nil
    if not ok or not newId then Inv:addItem(src, seed, 1) return tell(src, 'That could not be saved. Try again.') end
    local q = { id = newId, claim = claim, owner = id, seed = seed, x = at.x, y = at.y, z = at.z, grown = 0, wet = 0, last = now, planted = now }
    plants[newId] = q
    sendOne(q)
    skillAdd(src, 3)
    tell(src, c.label .. ' planted. Water it with a full water jug (G at the plant).')
end)

RegisterNetEvent('sb_farming:tend', function(pid)
    local src = source
    local p = math.type(pid) == 'integer' and plants[pid]
    local at = where(src)
    if not p or not at or busy[src] or dist(at, p) > Config.TendReach + 1.5 then return end
    if not claimOf(src, p) then return tell(src, 'That is not your field.') end
    local c, now = Config.Crops[p.seed], os.time()
    local s = state(p, now)
    busy[src] = true
    if s.ripe then
        local n = math.max(1, math.floor(math.random(c.from, c.to) * skillPerk(src) + .5))
        if not Inv:canCarryItem(src, c.item, n) then busy[src] = nil return tell(src, 'Your satchel is too full.') end
        plants[pid] = nil
        MySQL.update('DELETE FROM sb_crops WHERE id = ?', { pid })
        TriggerClientEvent('sb_farming:gone', -1, pid)
        Inv:addItem(src, c.item, n)
        skillAdd(src, 12)
        tell(src, ('Harvested %d %s.'):format(n, c.label))
    elseif s.wet then
        tell(src, ('%s: %d%% grown, still damp.'):format(c.label, s.pct))
    else
        local can = Inv:getItem(src, Config.FullCan)
        if not can then busy[src] = nil return tell(src, ('%s: %d%% grown and dry. You need a full water jug: fill an empty one in a river or lake.'):format(c.label, s.pct)) end
        settle(p, now)
        p.wet = now + Config.WetMinutes * 60
        save(p)
        local meta, left = type(can.metadata) == 'table' and can.metadata or {}, nil
        left = (tonumber(meta.uses) or Config.CanUses) - 1
        if left <= 0 then
            Inv:subItemID(src, can.id, nil, nil, 1)
            Inv:addItem(src, Config.EmptyCan, 1)
            tell(src, c.label .. ' watered. Your jug is empty now.')
        else
            local new = {}
            for k, v in pairs(meta) do new[k] = v end
            new.uses, new.description = left, ('Enough water for %d more plants'):format(left)
            Inv:setItemMetadata(src, can.id, new, 1)
            tell(src, ('%s watered (%d more in the jug).'):format(c.label, left))
        end
        skillAdd(src, 2)
        sendOne(p)
    end
    busy[src] = nil
end)

-- an empty jug filled in water (the game checks you stand in water)
Inv:registerUsableItem(Config.EmptyCan, function(data)
    Inv:closeInventory(data.source)
    TriggerClientEvent('sb_farming:fillHere', data.source)
end, GetCurrentResourceName())
RegisterNetEvent('sb_farming:fill', function()
    local src = source
    if busy[src] then return end
    busy[src] = true
    if Inv:subItem(src, Config.EmptyCan, 1) ~= false then
        Inv:addItem(src, Config.FullCan, 1, { uses = Config.CanUses, description = ('Enough water for %d plants'):format(Config.CanUses) })
        tell(src, 'You filled the water jug.')
    end
    busy[src] = nil
end)

RegisterNetEvent('sb_farming:hello', function() sendAll(source) end)

CreateThread(function()                                  -- ripe crops left too long rot; and keep everyone's growth bars fresh
    while true do
        Wait(60000)
        if ready then
            local now = os.time()
            for id, p in pairs(plants) do
                local c = Config.Crops[p.seed]
                if not c then plants[id] = nil
                elseif grown(p, now) >= c.grow * 60 and now - p.last > Config.RotHours * 3600 and p.wet < now - Config.RotHours * 3600 then
                    plants[id] = nil
                    MySQL.update('DELETE FROM sb_crops WHERE id = ?', { id })
                    TriggerClientEvent('sb_farming:gone', -1, id)
                end
            end
            sendAll()
        end
    end
end)

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_crops (id INT AUTO_INCREMENT PRIMARY KEY, claim INT NOT NULL, owner INT NOT NULL, seed VARCHAR(40) NOT NULL,
        x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, grown INT NOT NULL DEFAULT 0, wet BIGINT NOT NULL DEFAULT 0, last BIGINT NOT NULL, planted BIGINT NOT NULL, KEY claim (claim))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_crops') or {}) do
        if Config.Crops[r.seed] then
            plants[r.id] = { id = r.id, claim = r.claim, owner = r.owner, seed = r.seed, x = r.x, y = r.y, z = r.z, grown = r.grown, wet = r.wet, last = r.last, planted = r.planted }
        end
    end
    ready = true
    sendAll()
end)
AddEventHandler('playerDropped', function() busy[source] = nil end)

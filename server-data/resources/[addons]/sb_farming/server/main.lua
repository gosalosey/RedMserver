-- Farming (server): garden plots (from Wasteland Core's farm plots, rewritten for RedM / VORP).
-- Plots are bought and placed; seeds are planted in their spots; plants grow while the plot has water
-- (a jug, or rain); ripe plants are harvested (sometimes with seeds back). Every change is checked here.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local plots, ready, busy = {}, false, {}
local raining = false

local function tell(src, msg, ms) Core.NotifyRightTip(src, msg, ms or 4500) end
local function cidOf(src) local u = Core.getUser(src) local c = u and u.getUsedCharacter return c and tonumber(c.charIdentifier) or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end local c = GetEntityCoords(ped) return { x = c.x, y = c.y, z = c.z } end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function count(src, item) local ok, n = pcall(function() return Inv:getItemCount(src, nil, item) end) return ok and tonumber(n) or 0 end
local function skillAdd(src, n) if GetResourceState('sb_skills') == 'started' then pcall(function() exports.sb_skills:Add(src, Config.Skill, n) end) end end
local function land(src, at)
    if GetResourceState('sb_settlement') ~= 'started' then return false, 'Land records are not open right now.' end
    local ok, a, b = pcall(function() return exports.sb_settlement:FarmLand(src, at) end)
    if not ok then return false, 'Land records are not open right now.' end
    return a, b
end
local function mayUse(src, cid, p)                       -- owner; on a claim, anyone the claim lets in
    if p.owner == cid then return true end
    if p.claim then local ok, c = land(src, p) return ok and c == p.claim end
    return false
end

local function stage(s, c)
    local f = c.minutes > 0 and s.growth / c.minutes or 1
    if f >= 1 then return 'ripe' elseif f >= .6 then return 'grown' elseif f >= .25 then return 'young' end
    return 'sprout'
end
local function spots(p) return p.size * p.size end

-- what every client needs to draw a plot and its plants
local function info(p)
    local slots = {}
    for i = 1, spots(p) do
        local s = p.slots[i]
        local c = s and Config.Crops[s.crop]
        slots[i] = c and { crop = s.crop, g = math.floor(math.min(1, s.growth / c.minutes) * 100) / 100 } or false
    end
    return { id = p.id, owner = p.owner, kind = p.kind, size = p.size, x = p.x, y = p.y, z = p.z, h = p.h, wet = p.water > 0 or raining, slots = slots, zs = p.zs }
end
local function broadcast(p) TriggerClientEvent('sb_farming:plot', -1, info(p)) end
local function slotsJson(p) local o = {} for i = 1, spots(p) do o[i] = p.slots[i] or false end return json.encode(o) end
local function save(p) MySQL.update('UPDATE sb_garden_plots SET water = ?, slots = ? WHERE id = ?', { p.water, slotsJson(p), p.id }) end

---------------------------------------------------------------------------
-- the plot screen
---------------------------------------------------------------------------
local function view(src, p)
    local slots = {}
    for i = 1, spots(p) do
        local s = p.slots[i]
        local c = s and Config.Crops[s.crop]
        if c then
            local st = stage(s, c)
            slots[i] = { crop = s.crop, label = c.label, item = c.produce, stage = st, left = math.max(0, math.ceil(c.minutes - s.growth)),
                progress = math.floor(math.min(1, s.growth / c.minutes) * 100 + .5) }
        else slots[i] = false end
    end
    local seeds = {}
    for key, c in pairs(Config.Crops) do
        local n = count(src, c.seed)
        if n > 0 then seeds[#seeds + 1] = { crop = key, label = c.label, item = c.seed, count = n, minutes = c.minutes } end
    end
    table.sort(seeds, function(a, b) return a.label < b.label end)
    local kind = Config.Plots[p.kind]
    local jug = Inv:getItem(src, Config.Water.full)
    local pours = 0
    if jug then pours = tonumber(type(jug.metadata) == 'table' and jug.metadata.uses) or Config.Water.uses end
    local cid = cidOf(src)
    return { id = p.id, label = kind.label, size = p.size, slots = slots, seeds = seeds, water = math.floor(p.water + .5), maxWater = Config.MaxWater,
        pour = kind.pour, jugs = count(src, Config.Water.full), pours = pours, raining = raining, canPickUp = cid == p.owner }
end
local function sendView(src, p) TriggerClientEvent('sb_farming:view', src, view(src, p)) end
local function plotFor(src, id)
    local p = plots[math.tointeger(id) or -1]
    local cid, me = cidOf(src), where(src)
    if not p or not cid or not me then return nil end
    if dist(me, p) > Config.Reach + p.size then tell(src, 'Get closer to the garden plot.') return nil end
    if not mayUse(src, cid, p) then tell(src, 'This is not your garden.') return nil end
    return p, cid
end
RegisterNetEvent('sb_farming:open', function(id) local src = source local p = plotFor(src, id) if p then sendView(src, p) end end)

---------------------------------------------------------------------------
-- placing a plot (from its item)
---------------------------------------------------------------------------
for key, k in pairs(Config.Plots) do
    Inv:registerUsableItem(k.item, function(data) Inv:closeInventory(data.source) TriggerClientEvent('sb_farming:place', data.source, key) end, GetCurrentResourceName())
end
RegisterNetEvent('sb_farming:placed', function(key, x, y, z, h, zs)
    local src = source
    local kind, cid, me = Config.Plots[key], cidOf(src), where(src)
    x, y, z, h = tonumber(x), tonumber(y), tonumber(z), tonumber(h)
    if not ready or busy[src] or not kind or not cid or not me or not x or not y or not z or not h or type(zs) ~= 'table' then return end
    local at = { x = x, y = y, z = z }
    if dist(me, at) > 10 then return tell(src, 'Too far away to place that.') end
    local n = kind.size * kind.size
    local heights = {}
    for i = 1, n do local v = tonumber(zs[i]) if not v or math.abs(v - z) > 1.2 then return tell(src, 'The ground is too uneven there.') end heights[i] = math.floor(v * 1000) / 1000 end
    local ok, claim = land(src, at)
    if not ok then return tell(src, claim or 'You cannot farm here.') end
    local mine = 0
    for _, p in pairs(plots) do
        if p.owner == cid then mine = mine + 1 end
        local gap = (p.size + kind.size) / 2 * 1.42 + 2.2      -- room for both fences
        if math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2) < gap and math.abs(p.z - z) < 2 then return tell(src, 'There is already a garden plot there.') end
    end
    if mine >= Config.MaxPlots then return tell(src, ('You have %d garden plots already (the most allowed).'):format(mine)) end
    busy[src] = true
    if Inv:subItem(src, kind.item, 1) == false then busy[src] = nil return tell(src, 'You need a ' .. kind.label .. '.') end
    local p = { owner = cid, claim = claim, kind = key, size = kind.size, x = x, y = y, z = z, h = h % 360, water = 0, slots = {}, zs = heights }
    local okI, id = pcall(MySQL.insert.await, 'INSERT INTO sb_garden_plots (owner, claim, kind, size, x, y, z, h, water, slots, zs, created) VALUES (?,?,?,?,?,?,?,?,0,?,?,?)',
        { cid, claim, key, p.size, x, y, z, p.h, slotsJson(p), json.encode(heights), os.time() })
    busy[src] = nil
    if not okI or not id then Inv:addItem(src, kind.item, 1) return tell(src, 'The garden plot could not be saved. Try again.') end
    p.id = id
    plots[id] = p
    broadcast(p)
    skillAdd(src, 3)
    tell(src, kind.label .. ' placed. Walk up to it and press G to plant seeds and water it.', 7000)
end)

---------------------------------------------------------------------------
-- actions from the plot screen
---------------------------------------------------------------------------
local function plantOne(src, p, slot, crop)
    local c = Config.Crops[crop]
    if not c or p.slots[slot] then return false end
    if Inv:subItem(src, c.seed, 1) == false then return false end
    p.slots[slot] = { crop = crop, growth = 0 }
    return true
end
local function harvestOne(src, p, slot, got)
    local s = p.slots[slot]
    local c = s and Config.Crops[s.crop]
    if not c or s.growth < c.minutes then return false end
    local n = math.random(c.yield[1], c.yield[2])
    if not Inv:canCarryItem(src, c.produce, n) then return nil end
    p.slots[slot] = false
    Inv:addItem(src, c.produce, n)
    got[c.produce] = got[c.produce] or { label = c.label, item = c.produce, n = 0, seeds = 0 }
    got[c.produce].n = got[c.produce].n + n
    if math.random() < Config.SeedBack then
        local back = math.random(1, 2)
        if Inv:canCarryItem(src, c.seed, back) then Inv:addItem(src, c.seed, back) got[c.produce].seeds = got[c.produce].seeds + back end
    end
    return true
end
local function report(src, got)
    local list = {}
    for _, g in pairs(got) do list[#list + 1] = g end
    if #list == 0 then return end
    TriggerClientEvent('sb_farming:harvested', src, list)
    for _, g in ipairs(list) do tell(src, ('You harvest %d %s.%s'):format(g.n, g.label, g.seeds > 0 and (' And %d seeds back.'):format(g.seeds) or ''), 6000) end
end

RegisterNetEvent('sb_farming:act', function(id, action, slot, crop)
    local src = source
    if not ready or busy[src] or type(action) ~= 'string' then return end
    local p = plotFor(src, id)
    if not p then return end
    busy[src] = true
    slot = math.tointeger(slot)
    local n = spots(p)
    local changed = false
    if action == 'plant' and slot and slot >= 1 and slot <= n and type(crop) == 'string' then
        if p.slots[slot] then tell(src, 'Something already grows there.')
        elseif plantOne(src, p, slot, crop) then changed = true skillAdd(src, 1)
        else tell(src, 'You have no seeds of that kind.') end
    elseif action == 'plantAll' and type(crop) == 'string' and Config.Crops[crop] then
        local k = 0
        for i = 1, n do if not p.slots[i] then if plantOne(src, p, i, crop) then k = k + 1 else break end end end
        if k > 0 then changed = true skillAdd(src, k) tell(src, ('You plant %d %s.'):format(k, Config.Crops[crop].label)) else tell(src, 'No empty spots, or no seeds of that kind.') end
    elseif action == 'water' then
        if raining then tell(src, 'It is raining: the plot waters itself.')
        elseif p.water >= Config.MaxWater - 1 then tell(src, 'The soil is soaked already.')
        else
            local jug = Inv:getItem(src, Config.Water.full)
            if not jug then tell(src, 'You need a full water jug. Fill an empty one standing in a river or lake.')
            else
                local meta = type(jug.metadata) == 'table' and jug.metadata or {}
                local left = (tonumber(meta.uses) or Config.Water.uses) - 1
                if left <= 0 then
                    Inv:subItemID(src, jug.id, nil, nil, 1)
                    Inv:addItem(src, Config.Water.empty, 1)
                else
                    local new = {} for k2, v in pairs(meta) do new[k2] = v end
                    new.uses, new.description = left, ('Enough water for %d more pours'):format(left)
                    Inv:setItemMetadata(src, jug.id, new, 1)
                end
                local wasDry = p.water <= 0
                p.water = math.min(Config.MaxWater, p.water + Config.Plots[p.kind].pour)
                changed = true
                skillAdd(src, 1)
                TriggerClientEvent('sb_farming:pour', src)
                if wasDry then broadcast(p) end
            end
        end
    elseif action == 'harvest' and slot and slot >= 1 and slot <= n then
        local got = {}
        local r = harvestOne(src, p, slot, got)
        if r == nil then tell(src, 'Your satchel is too full.') elseif r then changed = true skillAdd(src, 3) report(src, got) end
    elseif action == 'harvestAll' then
        local got, k = {}, 0
        for i = 1, n do
            local r = harvestOne(src, p, i, got)
            if r == nil then tell(src, 'Your satchel is full.') break elseif r then k = k + 1 end
        end
        if k > 0 then changed = true skillAdd(src, 3 * k) report(src, got) end
    elseif action == 'pull' and slot and slot >= 1 and slot <= n and p.slots[slot] then
        p.slots[slot] = false
        changed = true
    elseif action == 'pickup' then
        if p.owner ~= cidOf(src) then tell(src, 'This is not your garden plot.')
        else
            for i = 1, n do if p.slots[i] then busy[src] = nil return tell(src, 'Harvest or pull up the plants first.') end end
            plots[p.id] = nil
            MySQL.update('DELETE FROM sb_garden_plots WHERE id = ?', { p.id })
            TriggerClientEvent('sb_farming:remove', -1, p.id)
            TriggerClientEvent('sb_farming:closeView', src)
            Inv:addItem(src, Config.Plots[p.kind].item, 1)
            tell(src, 'Garden plot picked up.')
            busy[src] = nil
            return
        end
    end
    if changed then save(p) broadcast(p) end
    sendView(src, p)
    busy[src] = nil
end)

-- an empty jug filled in water (the client checks you stand in it)
Inv:registerUsableItem(Config.Water.empty, function(data) Inv:closeInventory(data.source) TriggerClientEvent('sb_farming:fillHere', data.source) end, GetCurrentResourceName())
RegisterNetEvent('sb_farming:fill', function()
    local src = source
    if busy[src] then return end
    busy[src] = true
    if Inv:subItem(src, Config.Water.empty, 1) ~= false then
        Inv:addItem(src, Config.Water.full, 1, { uses = Config.Water.uses, description = ('Enough water for %d pours'):format(Config.Water.uses) })
        tell(src, 'You filled the water jug.')
    end
    busy[src] = nil
end)

---------------------------------------------------------------------------
-- growing: one tick a minute (plants grow only while the plot has water)
---------------------------------------------------------------------------
local function checkRain()
    if GetResourceState('weathersync') ~= 'started' then raining = false return end
    local ok, w = pcall(function() return exports.weathersync:getWeather() end)
    raining = ok and type(w) == 'string' and Config.Rain[w:lower()] == true or false
end
local function tick(p, dt)
    local changed = false
    if raining and p.water < Config.MaxWater then p.water = Config.MaxWater changed = true end
    local growing = false
    for i = 1, spots(p) do local s = p.slots[i] local c = s and Config.Crops[s.crop] if c and s.growth < c.minutes then growing = true end end
    if not growing or p.water <= 0 then return changed, false end
    local d = math.min(dt, p.water)
    local staged = false
    for i = 1, spots(p) do
        local s = p.slots[i]
        local c = s and Config.Crops[s.crop]
        if c and s.growth < c.minutes then
            local before = math.floor(s.growth / c.minutes * 20)
            s.growth = math.min(c.minutes, s.growth + d)
            if math.floor(s.growth / c.minutes * 20) ~= before then staged = true end
        end
    end
    if not raining then
        p.water = math.max(0, p.water - d)
        if p.water <= 0 then staged = true end
    end
    return true, staged
end
CreateThread(function()
    while not ready do Wait(1000) end
    while true do
        Wait(Config.TickSeconds * 1000)
        local wasRain = raining
        checkRain()
        for _, p in pairs(plots) do
            local changed, show = tick(p, Config.TickSeconds / 60)
            if changed then save(p) end
            if show or wasRain ~= raining then broadcast(p) end
        end
    end
end)

RegisterNetEvent('sb_farming:hello', function()
    if not ready then return end
    local list = {}
    for _, p in pairs(plots) do list[#list + 1] = info(p) end
    TriggerClientEvent('sb_farming:sync', source, list)
end)

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_garden_plots (id INT AUTO_INCREMENT PRIMARY KEY, owner INT NOT NULL, claim INT NULL, kind VARCHAR(16) NOT NULL,
        size TINYINT NOT NULL, x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, h DOUBLE NOT NULL, water DOUBLE NOT NULL DEFAULT 0,
        slots TEXT NOT NULL, zs TEXT NOT NULL, created BIGINT NOT NULL, KEY owner (owner))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_garden_plots') or {}) do
        if Config.Plots[r.kind] then
            local ok1, sl = pcall(json.decode, r.slots)
            local ok2, zs = pcall(json.decode, r.zs)
            local p = { id = r.id, owner = r.owner, claim = r.claim, kind = r.kind, size = r.size, x = r.x, y = r.y, z = r.z, h = r.h, water = r.water, slots = {}, zs = ok2 and zs or {} }
            for i = 1, r.size * r.size do local s = ok1 and type(sl) == 'table' and sl[i] if type(s) == 'table' and Config.Crops[s.crop] then p.slots[i] = { crop = s.crop, growth = tonumber(s.growth) or 0 } else p.slots[i] = false end end
            plots[r.id] = p
        end
    end
    checkRain()
    ready = true
    local n = 0 for _ in pairs(plots) do n = n + 1 end
    print(('[sb_farming] ready: %d garden plots'):format(n))
    local list = {}
    for _, p in pairs(plots) do list[#list + 1] = info(p) end
    TriggerClientEvent('sb_farming:sync', -1, list)
end)
AddEventHandler('playerDropped', function() busy[source] = nil end)

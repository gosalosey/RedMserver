-- Farming (server): garden plots (sb_farm_plots) made of 1 m squares, and the plants in them (sb_farm_plants).
-- Every number that matters is worked out here; the client only shows things and asks.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local P, C = Config.Plot, Config.Care
local plots, plants, ready, busy, lastWork = {}, {}, false, {}, {}
local raining = false

local function tell(src, msg, ms) Core.NotifyRightTip(src, msg, ms or 4500) end
local function cidOf(src) local u = Core.getUser(src) local c = u and u.getUsedCharacter return c and tonumber(c.charIdentifier) or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end return GetEntityCoords(ped) end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function skillAdd(src, n) if GetResourceState('sb_skills') == 'started' then pcall(function() exports.sb_skills:Add(src, Config.Skill, n) end) end end
local function skillPerk(src) if GetResourceState('sb_skills') ~= 'started' then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, Config.Skill) end) return ok and tonumber(v) or 1 end
local function land(src, at)
    if GetResourceState('sb_settlement') ~= 'started' then return false, 'Land records are not open right now.' end
    local ok, a, b = pcall(function() return exports.sb_settlement:FarmLand(src, at) end)
    if not ok then return false, 'Land records are not open right now.' end
    return a, b
end

---------------------------------------------------------------------------
-- plot geometry: square c (1..w*l) sits at column col (1..w, across) and row row (1..l, along)
---------------------------------------------------------------------------
local function cellXY(pl, c)
    local col, row = (c - 1) % pl.w + 1, (c - 1) // pl.w + 1
    local ox, oy = col - (pl.w + 1) / 2, row - (pl.l + 1) / 2
    local r = math.rad(pl.h)
    local cs, sn = math.cos(r), math.sin(r)
    return pl.x + ox * cs - oy * sn, pl.y + ox * sn + oy * cs
end
local function cellAt(pl, x, y)                          -- the square a point falls in, or nil
    local r = math.rad(pl.h)
    local cs, sn = math.cos(r), math.sin(r)
    local dx, dy = x - pl.x, y - pl.y
    local ox, oy = dx * cs + dy * sn, -dx * sn + dy * cs
    local col, row = math.floor(ox + pl.w / 2) + 1, math.floor(oy + pl.l / 2) + 1
    if col < 1 or col > pl.w or row < 1 or row > pl.l then return nil end
    return (row - 1) * pl.w + col
end
local function near(src, pl, c, reach)
    local me = where(src)
    if not me then return false end
    local x, y = cellXY(pl, c)
    local z = pl.zs[c] or pl.z
    return math.sqrt((me.x - x) ^ 2 + (me.y - y) ^ 2) <= (reach or P.reach) + 1.2 and math.abs(me.z - z) < 3.0
end
local function mayWork(src, cid, pl)                     -- owner always; on a claim, anyone the claim lets in
    if pl.owner == cid then return true end
    if pl.claim then
        local ok, claim = land(src, { x = pl.x, y = pl.y, z = pl.z })
        return ok and claim == pl.claim
    end
    return false
end

---------------------------------------------------------------------------
-- growing
---------------------------------------------------------------------------
local function settle(p, now)
    local cr = Config.Crops[p.crop]
    if not cr then return end
    local left = (now - p.last) / 3600
    p.last = now
    if left <= 0 then return end
    left = math.min(left, 24 * 14)
    local step = math.max(0.25, left / 60)
    while left > 0 and not p.dead do
        local st = math.min(step, left)
        left = left - st
        if raining then p.water = 100 else p.water = math.max(0, p.water - 100 / cr.thirst * st) end
        p.food = math.max(0, p.food - C.foodPerHour * st)
        p.weeds = math.min(100, p.weeds + C.weedsPerHour * st)
        local hurt = 0
        if p.water <= 0 then hurt = hurt + C.healthDry end
        if p.weeds > 75 then hurt = hurt + C.healthWeeds end
        if p.food <= 0 then hurt = hurt + C.healthHungry end
        p.health = clamp(p.health + (hurt > 0 and -hurt or C.healthBack) * st, 0, 100)
        if p.health <= 0 then p.dead = true break end
        if p.growth >= 1 then
            p.ripe = p.ripe + st
            if p.ripe >= C.rotHours then p.dead = true end
        else
            local wf = p.water <= 0 and 0 or (p.water < C.thirsty and 0.5 or 1)
            local ff = 0.75 + 0.5 * clamp(p.food, 0, 100) / 100
            local gf = 1 - p.weeds / 200
            local hf = 0.4 + 0.6 * p.health / 100
            p.growth = math.min(1, p.growth + st / cr.hours * wf * ff * gf * hf)
            p.qsum = p.qsum + st * (0.7 * p.health / 100 + 0.3 * math.min(p.food, 60) / 60)
            p.qh = p.qh + st
            if p.growth >= 1 then p.ripe = 0 end
        end
    end
end
local function quality(p) return p.qh > 0 and clamp(p.qsum / p.qh, 0, 1) or 1 end
local function label(list, v) for _, e in ipairs(list) do if v < e[1] then return e[2] end end return list[#list][2] end
local function rate(p)                                   -- growth per hour right now (for the estimate)
    local cr = Config.Crops[p.crop]
    local wf = p.water <= 0 and 0 or (p.water < C.thirsty and 0.5 or 1)
    return 1 / cr.hours * wf * (0.75 + 0.5 * p.food / 100) * (1 - p.weeds / 200) * (0.4 + 0.6 * p.health / 100)
end

local function brief(p)                                  -- what every client needs to show a plant
    return { id = p.id, plot = p.plot, cell = p.cell, slot = p.slot, crop = p.crop, g = math.floor(p.growth * 1000) / 1000,
        w = math.floor(p.water), wd = math.floor(p.weeds), dead = p.dead or nil, picks = p.picks }
end
local function plotBrief(pl) return { id = pl.id, owner = pl.owner, x = pl.x, y = pl.y, z = pl.z, h = pl.h, w = pl.w, l = pl.l, till = pl.till, zs = pl.zs } end
local function savePlant(p)
    MySQL.update('UPDATE sb_farm_plants SET growth=?, water=?, food=?, health=?, weeds=?, ripe=?, picks=?, qsum=?, qh=?, dead=?, last=? WHERE id=?',
        { p.growth, p.water, p.food, p.health, p.weeds, p.ripe, p.picks, p.qsum, p.qh, p.dead and 1 or 0, p.last, p.id })
end
local function savePlot(pl) MySQL.update('UPDATE sb_farm_plots SET till=?, seen=? WHERE id=?', { pl.till, pl.seen, pl.id }) end
local function sendPlant(p) TriggerClientEvent('sb_farming:plant', -1, brief(p)) end
local function sendPlot(pl) TriggerClientEvent('sb_farming:plot', -1, plotBrief(pl)) end
local function dropPlant(p) plants[p.id] = nil MySQL.update('DELETE FROM sb_farm_plants WHERE id=?', { p.id }) TriggerClientEvent('sb_farming:plantGone', -1, p.id) end
local function inCell(plotId, c) local out = {} for _, p in pairs(plants) do if p.plot == plotId and p.cell == c then out[#out + 1] = p end end table.sort(out, function(a, b) return a.slot < b.slot end) return out end
local function tilled(pl, c) return pl.till:sub(c, c) == '1' end

---------------------------------------------------------------------------
-- laying out a plot with the hoe
---------------------------------------------------------------------------
Inv:registerUsableItem(P.tool, function(data)
    Inv:closeInventory(data.source)
    TriggerClientEvent('sb_farming:layout', data.source)
end, GetCurrentResourceName())

local function overlaps(a, b)                            -- any square of a inside b (with a little gap)
    for c = 1, a.w * a.l do
        local x, y = cellXY(a, c)
        local r = math.rad(b.h)
        local dx, dy = x - b.x, y - b.y
        local ox, oy = dx * math.cos(r) + dy * math.sin(r), -dx * math.sin(r) + dy * math.cos(r)
        if math.abs(ox) < b.w / 2 + 0.9 and math.abs(oy) < b.l / 2 + 0.9 then return true end
    end
    return false
end

RegisterNetEvent('sb_farming:make', function(d)
    local src = source
    local cid, me = cidOf(src), where(src)
    if not ready or not cid or not me or busy[src] or type(d) ~= 'table' then return end
    local w, l = math.tointeger(d.w), math.tointeger(d.l)
    local x, y, z, h = tonumber(d.x), tonumber(d.y), tonumber(d.z), tonumber(d.h)
    if not w or not l or not x or not y or not z or not h or w < P.min or l < P.min or w > P.max or l > P.max then return end
    if type(d.zs) ~= 'table' or #d.zs ~= w * l then return end
    if math.sqrt((me.x - x) ^ 2 + (me.y - y) ^ 2) > P.max + 6 then return tell(src, 'Stand by the place you mean to farm.') end
    if not Inv:getItem(src, P.tool) then return tell(src, 'You need a hoe.') end
    local zs, lo, hi = {}, math.huge, -math.huge
    for i = 1, w * l do
        local v = tonumber(d.zs[i])
        if not v or math.abs(v - z) > 4 then return end
        zs[i] = math.floor(v * 1000) / 1000
        lo, hi = math.min(lo, v), math.max(hi, v)
    end
    if hi - lo > P.steep then return tell(src, 'The ground is too uneven there. Find flatter land.') end
    local pl = { x = x, y = y, z = z, h = h % 360, w = w, l = l, zs = zs }
    -- the land at the middle and every corner must be yours to work, all on the same claim (or all open land)
    local claim, first = nil, true
    local spots = { { x = x, y = y } }
    for _, c in ipairs({ 1, w, w * (l - 1) + 1, w * l }) do local cx, cy = cellXY(pl, c) spots[#spots + 1] = { x = cx, y = cy } end
    for _, s in ipairs(spots) do
        local ok, k = land(src, { x = s.x, y = s.y, z = z })
        if not ok then return tell(src, k or 'You cannot farm here.') end
        if first then claim, first = k, false elseif k ~= claim then return tell(src, 'Keep the whole plot on one piece of land.') end
    end
    local n, squares = 0, 0
    for _, o in pairs(plots) do
        if o.owner == cid then n, squares = n + 1, squares + o.w * o.l end
        if math.sqrt((o.x - x) ^ 2 + (o.y - y) ^ 2) < 20 and (overlaps(pl, o) or overlaps(o, pl)) then return tell(src, 'That runs into another garden plot.') end
    end
    if n >= P.maxPlots then return tell(src, ('You already work %d plots. Level one first.'):format(P.maxPlots)) end
    if squares + w * l > P.maxSquares then return tell(src, ('That is more land than one farmer can keep (%d squares left).'):format(math.max(0, P.maxSquares - squares))) end
    busy[src] = true
    local now = os.time()
    local till = ('0'):rep(w * l)
    local ok, id = pcall(MySQL.insert.await, 'INSERT INTO sb_farm_plots (owner, claim, x, y, z, h, w, l, till, zs, created, seen) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
        { cid, claim, x, y, z, pl.h, w, l, till, json.encode(zs), now, now })
    busy[src] = nil
    if not ok or not id then return tell(src, 'That could not be saved. Try again.') end
    pl.id, pl.owner, pl.claim, pl.till, pl.created, pl.seen = id, cid, claim, till, now, now
    plots[id] = pl
    sendPlot(pl)
    tell(src, ('Plot staked out: %d by %d. Work each square with the hoe (G) to raise the beds.'):format(w, l), 7000)
end)

RegisterNetEvent('sb_farming:level', function(id)                -- the owner removes a plot (and anything still in it)
    local src = source
    local cid, pl = cidOf(src), plots[math.tointeger(id) or -1]
    if not cid or not pl then return end
    if pl.owner ~= cid then return tell(src, 'Only the one who laid out this plot can level it.') end
    local me = where(src)
    if not me or math.sqrt((me.x - pl.x) ^ 2 + (me.y - pl.y) ^ 2) > P.max + 3 then return end
    for _, p in pairs(plants) do if p.plot == pl.id then dropPlant(p) end end
    plots[pl.id] = nil
    MySQL.update('DELETE FROM sb_farm_plots WHERE id=?', { pl.id })
    TriggerClientEvent('sb_farming:plotGone', -1, pl.id)
    tell(src, 'The plot is levelled. The grass will come back.')
end)

---------------------------------------------------------------------------
-- working a square: G at it. what = till | water | weed | harvest | clear
---------------------------------------------------------------------------
local function jugUse(src)
    local can = Inv:getItem(src, Config.Water.full)
    if not can then return false end
    local meta = type(can.metadata) == 'table' and can.metadata or {}
    local left = (tonumber(meta.uses) or Config.Water.uses) - 1
    if left <= 0 then
        Inv:subItemID(src, can.id, nil, nil, 1)
        Inv:addItem(src, Config.Water.empty, 1)
        return true, 0
    end
    local new = {}
    for k, v in pairs(meta) do new[k] = v end
    new.uses, new.description = left, ('Enough water for %d more squares'):format(left)
    Inv:setItemMetadata(src, can.id, new, 1)
    return true, left
end

RegisterNetEvent('sb_farming:work', function(id, c, what)
    local src = source
    local cid = cidOf(src)
    local pl = plots[math.tointeger(id) or -1]
    c = math.tointeger(c)
    if not ready or not cid or not pl or not c or c < 1 or c > pl.w * pl.l or busy[src] or type(what) ~= 'string' then return end
    if not near(src, pl, c) then return end
    if not mayWork(src, cid, pl) then return tell(src, 'That is not your garden.') end
    local now = os.time()
    if lastWork[src] and now - lastWork[src] < 2 then return end
    busy[src] = true
    lastWork[src] = now
    pl.seen = now
    local list = inCell(pl.id, c)
    for _, p in ipairs(list) do settle(p, now) end

    if what == 'till' then
        if not pl.till:find('0') then busy[src] = nil return end
        if not Inv:getItem(src, P.tool) then busy[src] = nil return tell(src, 'You need a hoe to work the soil.') end
        pl.till = ('1'):rep(pl.w * pl.l)                -- one go works the whole plot
        savePlot(pl) sendPlot(pl)
        skillAdd(src, 2 + pl.w * pl.l // 4)
        tell(src, 'The whole plot is worked into beds. Use seeds from your satchel, standing on a bed.', 6000)

    elseif what == 'water' then
        local dry = false
        for _, p in ipairs(list) do if not p.dead and p.water < 90 then dry = true end end
        if not dry then busy[src] = nil return tell(src, 'These plants have plenty of water.') end
        local ok, left = jugUse(src)
        if not ok then busy[src] = nil return tell(src, 'You need a full water jug. Fill an empty one standing in a river or lake.') end
        for _, p in ipairs(list) do if not p.dead then p.water = 100 savePlant(p) sendPlant(p) end end
        skillAdd(src, 1)
        tell(src, left > 0 and ('Watered. Enough left in the jug for %d more squares.'):format(left) or 'Watered. Your jug is empty now.')

    elseif what == 'weed' then
        local any = false
        for _, p in ipairs(list) do if p.weeds >= 20 then any = true p.weeds = 0 savePlant(p) sendPlant(p) end end
        if any then skillAdd(src, 1) tell(src, 'Weeds pulled.') end

    elseif what == 'clear' then
        local n = 0
        for _, p in ipairs(list) do if p.dead then dropPlant(p) n = n + 1 end end
        if n > 0 then tell(src, 'You cleared away the dead plants. The bed is free to plant again.') end

    elseif what == 'harvest' then
        local total, qs, n, overripe, cr = 0, 0, 0, false, nil
        local ripeOnes = {}
        for _, p in ipairs(list) do if not p.dead and p.growth >= 1 then ripeOnes[#ripeOnes + 1] = p end end
        if #ripeOnes == 0 then busy[src] = nil return end
        cr = Config.Crops[ripeOnes[1].crop]
        local perk = skillPerk(src)
        for _, p in ipairs(ripeOnes) do
            local q = quality(p)
            local k = cr.yield[1] + (cr.yield[2] - cr.yield[1]) * q
            if p.ripe > C.spoilHours then k = k / 2 overripe = true end
            k = math.max(1, math.floor(k * perk + math.random() * 0.99))
            if p.picks > 0 then k = math.max(1, math.floor(k * 0.75)) end
            total, qs, n = total + k, qs + q, n + 1
        end
        if not Inv:canCarryItem(src, cr.item, total) then busy[src] = nil return tell(src, 'Your satchel is too full to carry the harvest.') end
        for _, p in ipairs(ripeOnes) do
            p.picks = p.picks + 1
            if cr.again and p.picks < (cr.times or 1) then
                p.growth, p.ripe = cr.again, 0
                savePlant(p) sendPlant(p)
            else dropPlant(p) end
        end
        Inv:addItem(src, cr.item, total)
        skillAdd(src, 4 + 2 * n)
        local ql = label(Config.Quality, qs / n)
        TriggerClientEvent('sb_farming:harvested', src, { item = cr.item, label = cr.label, n = total, quality = ql, overripe = overripe })
        tell(src, ('You harvested %d %s (%s%s).'):format(total, cr.label, ql, overripe and ', overripe' or ''), 6000)
    end
    savePlot(pl)
    busy[src] = nil
end)

---------------------------------------------------------------------------
-- seeds and fertilizer, used from the satchel: the client says which square you stand on
---------------------------------------------------------------------------
local seedCrop = {}
for id, cr in pairs(Config.Crops) do seedCrop[cr.seed] = id end
for seed in pairs(seedCrop) do
    Inv:registerUsableItem(seed, function(data) Inv:closeInventory(data.source) TriggerClientEvent('sb_farming:useHere', data.source, 'seed', seed) end, GetCurrentResourceName())
end
for item in pairs(Config.Fertilizers) do
    Inv:registerUsableItem(item, function(data) Inv:closeInventory(data.source) TriggerClientEvent('sb_farming:useHere', data.source, 'feed', item) end, GetCurrentResourceName())
end

RegisterNetEvent('sb_farming:use', function(id, c, kind, item)
    local src = source
    local cid = cidOf(src)
    local pl = plots[math.tointeger(id) or -1]
    c = math.tointeger(c)
    if not ready or not cid or not pl or not c or c < 1 or c > pl.w * pl.l or busy[src] or type(item) ~= 'string' then return end
    if not near(src, pl, c) then return end
    if not mayWork(src, cid, pl) then return tell(src, 'That is not your garden.') end
    local now = os.time()
    local list = inCell(pl.id, c)
    busy[src] = true
    pl.seen = now
    if kind == 'seed' then
        local cropId = seedCrop[item]
        local cr = cropId and Config.Crops[cropId]
        if not cr then busy[src] = nil return end
        if not tilled(pl, c) then busy[src] = nil return tell(src, 'Work this square with the hoe first.') end
        if list[1] and list[1].crop ~= cropId then busy[src] = nil return tell(src, ('This bed already has %s in it. One crop to a square.'):format(Config.Crops[list[1].crop].label)) end
        local used = {}
        for _, p in ipairs(list) do used[p.slot] = true end
        local slot
        for s = 1, cr.per do if not used[s] then slot = s break end end
        if not slot then busy[src] = nil return tell(src, ('This square is full: %d %s plants fit in one square of a row.'):format(cr.per, cr.label)) end
        if Inv:subItem(src, item, 1) == false then busy[src] = nil return tell(src, 'You have no seeds of that kind.') end
        local p = { plot = pl.id, cell = c, slot = slot, crop = cropId, growth = 0, water = list[1] and list[1].water or 0, food = C.startFood, health = 100,
            weeds = list[1] and list[1].weeds or 0, ripe = 0, picks = 0, qsum = 0, qh = 0, dead = false, last = now }
        local ok, nid = pcall(MySQL.insert.await, 'INSERT INTO sb_farm_plants (plot, cell, slot, crop, growth, water, food, health, weeds, ripe, picks, qsum, qh, dead, last) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
            { p.plot, c, slot, cropId, 0, p.water, p.food, 100, p.weeds, 0, 0, 0, 0, 0, now })
        if not ok or not nid then Inv:addItem(src, item, 1) busy[src] = nil return tell(src, 'That could not be saved. Try again.') end
        p.id = nid
        plants[nid] = p
        sendPlant(p)
        skillAdd(src, 2)
        local room = cr.per - slot
        tell(src, ('%s planted%s. %s'):format(cr.label, room > 0 and (' (room for %d more in this square)'):format(room) or '',
            p.water < 30 and 'It needs water.' or 'Keep it watered and weeded.'))
    elseif kind == 'feed' then
        local f = Config.Fertilizers[item]
        if not f then busy[src] = nil return end
        local live = {}
        for _, p in ipairs(list) do if not p.dead then settle(p, now) live[#live + 1] = p end end
        if #live == 0 then busy[src] = nil return tell(src, 'Nothing is growing in this square to feed.') end
        if Inv:subItem(src, item, 1) == false then busy[src] = nil return end
        for _, p in ipairs(live) do
            p.food = math.min(100, p.food + f.food)
            if f.health then p.health = math.min(100, p.health + f.health) end
            if f.grow and p.growth < 1 then p.growth = math.min(0.99, p.growth + f.grow / 100) end
            savePlant(p) sendPlant(p)
        end
        skillAdd(src, 1)
        tell(src, 'You worked the fertilizer into the soil.')
    end
    savePlot(pl)
    busy[src] = nil
end)

-- sowing an area of a plot at once: the client sends the squares picked; plants every free spot there until the seeds run out
local function seedCount(src, item)
    local ok, n = pcall(function() return Inv:getItemCount(src, nil, item) end)
    return ok and tonumber(n) or 0
end
RegisterNetEvent('sb_farming:seedCount', function(item)
    local src = source
    if type(item) ~= 'string' or not seedCrop[item] then return end
    TriggerClientEvent('sb_farming:seedCount', src, item, seedCount(src, item))
end)
RegisterNetEvent('sb_farming:sow', function(id, cells, item)
    local src = source
    local cid, me = cidOf(src), where(src)
    local pl = plots[math.tointeger(id) or -1]
    local cropId = type(item) == 'string' and seedCrop[item]
    local cr = cropId and Config.Crops[cropId]
    if not ready or not cid or not me or not pl or not cr or busy[src] or type(cells) ~= 'table' or #cells > pl.w * pl.l then return end
    if math.sqrt((me.x - pl.x) ^ 2 + (me.y - pl.y) ^ 2) > math.max(pl.w, pl.l) / 2 + 3 then return end
    if not mayWork(src, cid, pl) then return tell(src, 'That is not your garden.') end
    busy[src] = true
    local now = os.time()
    local have = seedCount(src, item)
    local plan, seen = {}, {}
    for _, c in ipairs(cells) do
        c = math.tointeger(c)
        if c and c >= 1 and c <= pl.w * pl.l and not seen[c] and tilled(pl, c) then
            seen[c] = true
            local list = inCell(pl.id, c)
            if not list[1] or list[1].crop == cropId then
                local used = {}
                for _, p in ipairs(list) do used[p.slot] = true end
                for s = 1, cr.per do
                    if not used[s] and #plan < have then plan[#plan + 1] = { c = c, s = s, w = list[1] and list[1].water or 0, wd = list[1] and list[1].weeds or 0 } end
                end
            end
        end
    end
    if #plan == 0 then busy[src] = nil return tell(src, have == 0 and 'You have no seeds of that kind.' or 'There is no free room for that crop there.') end
    if Inv:subItem(src, item, #plan) == false then busy[src] = nil return tell(src, 'You have no seeds of that kind.') end
    local done = 0
    for _, q in ipairs(plan) do
        local p = { plot = pl.id, cell = q.c, slot = q.s, crop = cropId, growth = 0, water = q.w, food = C.startFood, health = 100,
            weeds = q.wd, ripe = 0, picks = 0, qsum = 0, qh = 0, dead = false, last = now }
        local ok, nid = pcall(MySQL.insert.await, 'INSERT INTO sb_farm_plants (plot, cell, slot, crop, growth, water, food, health, weeds, ripe, picks, qsum, qh, dead, last) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
            { p.plot, p.cell, p.slot, cropId, 0, p.water, p.food, 100, p.weeds, 0, 0, 0, 0, 0, now })
        if ok and nid then p.id = nid plants[nid] = p sendPlant(p) done = done + 1 end
    end
    if done < #plan then Inv:addItem(src, item, #plan - done) end
    pl.seen = now
    savePlot(pl)
    skillAdd(src, 1 + done // 2)
    tell(src, ('You sowed %d %s plants. Water them in.'):format(done, cr.label), 6000)
    busy[src] = nil
end)

-- empty jug filled in water (the client checks you stand in it)
Inv:registerUsableItem(Config.Water.empty, function(data) Inv:closeInventory(data.source) TriggerClientEvent('sb_farming:fillHere', data.source) end, GetCurrentResourceName())
RegisterNetEvent('sb_farming:fill', function()
    local src = source
    if busy[src] then return end
    busy[src] = true
    if Inv:subItem(src, Config.Water.empty, 1) ~= false then
        Inv:addItem(src, Config.Water.full, 1, { uses = Config.Water.uses, description = ('Enough water for %d squares'):format(Config.Water.uses) })
        tell(src, 'You filled the water jug.')
    end
    busy[src] = nil
end)

---------------------------------------------------------------------------
-- Left Alt at a plant: everything about it
---------------------------------------------------------------------------
RegisterNetEvent('sb_farming:info', function(pid)
    local src = source
    local p = plants[math.tointeger(pid) or -1]
    local me = where(src)
    if not p or not me then return end
    local pl = plots[p.plot]
    if not pl or not near(src, pl, p.cell, 4) then return end
    settle(p, os.time())
    local cr = Config.Crops[p.crop]
    local d = { crop = cr.label, item = cr.item, water = math.floor(p.water), food = math.floor(p.food), health = math.floor(p.health),
        weeds = math.floor(p.weeds), growth = math.floor(math.min(p.growth, 1) * 100), quality = label(Config.Quality, quality(p)),
        thirst = cr.thirst, picks = p.picks, times = cr.times or 1, yield = cr.yield, dead = p.dead, raining = raining }
    if p.dead then d.stage = 'Dead'
    elseif p.growth >= 1 then
        if p.ripe > C.spoilHours then d.stage, d.left = 'Overripe', math.max(0, C.rotHours - p.ripe) * 60
        else d.stage, d.left = 'Ripe', (C.spoilHours - p.ripe) * 60 end
    else
        d.stage = label(Config.Stages, p.growth)
        local r = rate(p)
        d.eta = r > 0 and math.floor((1 - p.growth) / r * 60) or nil
    end
    local tips = {}
    if p.dead then tips[#tips + 1] = 'Clear it away (G) to plant again.'
    else
        if p.growth >= 1 then tips[#tips + 1] = p.ripe > C.spoilHours and 'Pick it now before it rots.' or 'Ready to harvest (G).' end
        if p.water <= 0 then tips[#tips + 1] = 'Bone dry: it has stopped growing and is wilting.'
        elseif p.water < C.thirsty then tips[#tips + 1] = 'Thirsty: growing slowly.' end
        if p.weeds > 75 then tips[#tips + 1] = 'Choked with weeds: it is suffering.' elseif p.weeds >= 40 then tips[#tips + 1] = 'Weeds are coming up.' end
        if p.food <= 0 then tips[#tips + 1] = 'The soil is spent: feed it fertilizer.' elseif p.food < 25 then tips[#tips + 1] = 'The soil is getting poor.' end
        if p.health < 50 then tips[#tips + 1] = 'The plant looks poorly.' end
    end
    d.tips = tips
    TriggerClientEvent('sb_farming:infoCard', src, p.id, d)
end)

---------------------------------------------------------------------------
-- startup, the rounds, joining
---------------------------------------------------------------------------
local function sendAll(target)
    local ps, ls = {}, {}
    for _, pl in pairs(plots) do ps[#ps + 1] = plotBrief(pl) end
    for _, p in pairs(plants) do ls[#ls + 1] = brief(p) end
    TriggerClientEvent('sb_farming:all', target or -1, ps, ls)
end
RegisterNetEvent('sb_farming:hello', function() if ready then sendAll(source) end end)

local function checkRain()
    if GetResourceState('weathersync') ~= 'started' then raining = false return end
    local ok, w = pcall(function() return exports.weathersync:getWeather() end)
    raining = ok and type(w) == 'string' and Config.Rain[w:lower()] == true or false
end

CreateThread(function()
    while not ready do Wait(1000) end
    while true do
        Wait(C.tick * 1000)
        local now = os.time()
        for _, p in pairs(plants) do settle(p, now) end   -- weather counts from here on
        checkRain()
        for id, pl in pairs(plots) do                      -- open-land plots nobody tends go back to grass
            if not pl.claim and now - pl.seen > P.openDays * 86400 then
                for _, p in pairs(plants) do if p.plot == id then dropPlant(p) end end
                plots[id] = nil
                MySQL.update('DELETE FROM sb_farm_plots WHERE id=?', { id })
                TriggerClientEvent('sb_farming:plotGone', -1, id)
            end
        end
        for _, p in pairs(plants) do savePlant(p) end
        sendAll()
    end
end)

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_farm_plots (id INT AUTO_INCREMENT PRIMARY KEY, owner INT NOT NULL, claim INT NULL,
        x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, h DOUBLE NOT NULL, w TINYINT NOT NULL, l TINYINT NOT NULL,
        till VARCHAR(80) NOT NULL, zs TEXT NOT NULL, created BIGINT NOT NULL, seen BIGINT NOT NULL, KEY owner (owner))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_farm_plants (id INT AUTO_INCREMENT PRIMARY KEY, plot INT NOT NULL, cell TINYINT NOT NULL, slot TINYINT NOT NULL,
        crop VARCHAR(24) NOT NULL, growth DOUBLE NOT NULL, water DOUBLE NOT NULL, food DOUBLE NOT NULL, health DOUBLE NOT NULL, weeds DOUBLE NOT NULL,
        ripe DOUBLE NOT NULL DEFAULT 0, picks TINYINT NOT NULL DEFAULT 0, qsum DOUBLE NOT NULL DEFAULT 0, qh DOUBLE NOT NULL DEFAULT 0,
        dead TINYINT NOT NULL DEFAULT 0, last BIGINT NOT NULL, KEY plot (plot))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_farm_plots') or {}) do
        local ok, zs = pcall(json.decode, r.zs)
        plots[r.id] = { id = r.id, owner = r.owner, claim = r.claim, x = r.x, y = r.y, z = r.z, h = r.h, w = r.w, l = r.l, till = r.till,
            zs = ok and type(zs) == 'table' and zs or {}, created = r.created, seen = r.seen }
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_farm_plants') or {}) do
        if plots[r.plot] and Config.Crops[r.crop] then
            plants[r.id] = { id = r.id, plot = r.plot, cell = r.cell, slot = r.slot, crop = r.crop, growth = r.growth, water = r.water, food = r.food,
                health = r.health, weeds = r.weeds, ripe = r.ripe, picks = r.picks, qsum = r.qsum, qh = r.qh, dead = r.dead == 1, last = r.last }
        end
    end
    checkRain()
    local now = os.time()
    for _, p in pairs(plants) do settle(p, now) end
    ready = true
    local n = 0 for _ in pairs(plots) do n = n + 1 end
    print(('[sb_farming] ready: %d plots'):format(n))
    sendAll()
end)
AddEventHandler('playerDropped', function() busy[source] = nil lastWork[source] = nil end)

-- Livestock (server): animals live in sb_livestock. Everything that pays or gives items is checked here.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local animals, ready, busy = {}, false, {}
local leaders = {}                  -- animal id -> server id of the player it follows
local troughs = {}                  -- piece id -> { kind, till, x, y, z }
local A = Config.Animals

local function tell(src, msg) Core.NotifyRightTip(src, msg, 5000) end
local function charOf(src) local u = Core.getUser(src) return u and u.getUsedCharacter end
local function cid(src) local c = charOf(src) return c and tonumber(c.charIdentifier) or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end return GetEntityCoords(ped) end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function skillAdd(src, n) if GetResourceState('sb_skills') == 'started' then pcall(function() exports.sb_skills:Add(src, 'farming', n) end) end end
local function grown(a, now) return now - a.born >= Config.GrowHours * 3600 end
local function growth(a, now) return math.min(1.0, (now - a.born) / (Config.GrowHours * 3600)) end

-- the fenced pen (sb_settlement) it stands in, if any. -> true when that changed
local function penOf(a)
    local pen
    if a.mode ~= 'follow' and GetResourceState('sb_settlement') == 'started' then
        local at = a.mode == 'wander' and { x = a.hx, y = a.hy, z = a.hz } or { x = a.x, y = a.y, z = a.z }
        local ok, p = pcall(function() return exports.sb_settlement:PenAt(at) end)
        if ok and type(p) == 'table' then pen = p end
    end
    local changed = (a.pen and a.pen.id) ~= (pen and pen.id)
    a.pen = pen
    return changed
end

local function public(a)
    local now = os.time()
    local c, p = A[a.key], A[a.key].product
    return { id = a.id, owner = a.owner, key = a.key, x = a.x, y = a.y, z = a.z, h = a.h, mode = a.mode, leader = leaders[a.id], hx = a.hx, hy = a.hy, hz = a.hz, pen = a.pen,
        size = growth(a, now), ready = p ~= nil and grown(a, now) and now - a.last >= p.every * 60 or false, label = c.label }
end
local function sendOne(a) TriggerClientEvent('sb_livestock:one', -1, public(a)) end
local function sendAll(target)
    local out = {}
    for _, a in pairs(animals) do out[#out + 1] = public(a) end
    TriggerClientEvent('sb_livestock:all', target or -1, out)
end
local function save(a)
    MySQL.update('UPDATE sb_livestock SET x = ?, y = ?, z = ?, h = ?, mode = ?, hx = ?, hy = ?, hz = ?, last = ? WHERE id = ?',
        { a.x, a.y, a.z, a.h, a.mode, a.hx, a.hy, a.hz, a.last, a.id })
end
local function ownedBy(owner) local n = 0 for _, a in pairs(animals) do if a.owner == owner then n = n + 1 end end return n end
local function mine(src, id)
    local a = math.type(id) == 'integer' and animals[id]
    if not a or a.owner ~= cid(src) then return nil end
    return a
end

-- fed / watered: a filled trough of that kind close by
local function tended(a, kind)
    local now = os.time()
    for _, t in pairs(troughs) do if t.kind == kind and t.till > now and dist(t, a) < Config.TroughReach then return true end end
    return false
end

---------------------------------------------------------------------------
-- buying at a dealer: the animal starts out following you home
---------------------------------------------------------------------------
RegisterNetEvent('sb_livestock:buy', function(key)
    local src = source
    local c, owner, p = type(key) == 'string' and A[key], cid(src), where(src)
    if not ready or not c or not owner or not p or busy[src] then return end
    local near = false
    for _, d in ipairs(Config.Dealers) do if flat(p, d.at) < Config.DealerReach + 2.0 then near = true end end
    if not near then return end
    if ownedBy(owner) >= Config.MaxPerPlayer then return tell(src, ('You already own %d animals, the most one rancher can keep.'):format(Config.MaxPerPlayer)) end
    local follow = 0
    for id, l in pairs(leaders) do if l == src then follow = follow + 1 end end
    if follow >= Config.MaxFollowing then return tell(src, 'You are already leading as many animals as you can. Take these home first.') end
    local char = charOf(src)
    if not char or (tonumber(char.money) or 0) < c.price then return tell(src, ('A %s costs $%d.'):format(c.label:lower(), c.price)) end
    busy[src] = true
    char.removeCurrency(0, c.price)
    local now = os.time()
    local born = now - Config.GrowHours * 3600 - 60          -- bought grown
    local x, y, z = p.x + math.random(-15, 15) / 10, p.y + math.random(-15, 15) / 10, p.z - 0.5
    local ok, newId = pcall(MySQL.insert.await, 'INSERT INTO sb_livestock (owner, `key`, x, y, z, h, mode, hx, hy, hz, born, last) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
        { owner, key, x, y, z, 0.0, 'follow', x, y, z, born, now })
    busy[src] = nil
    if not ok or not newId then char.addCurrency(0, c.price) return tell(src, 'That could not be saved. Your money was given back.') end
    local a = { id = newId, owner = owner, key = key, x = x, y = y, z = z, h = 0.0, mode = 'follow', hx = x, hy = y, hz = z, born = born, last = now }
    animals[newId], leaders[newId] = a, src
    sendOne(a)
    tell(src, ('You bought a %s for $%d. It follows you on a lead: take it home, then hold right-click on it to tell it to stay or wander.'):format(c.label:lower(), c.price))
end)

---------------------------------------------------------------------------
-- orders from the owner: follow, stay, wander
---------------------------------------------------------------------------
RegisterNetEvent('sb_livestock:order', function(id, mode)
    local src = source
    local a, p = mine(src, id), where(src)
    if not a or not p or (mode ~= 'follow' and mode ~= 'stay' and mode ~= 'wander') then return end
    if dist(p, a) > 12.0 then return end
    if mode == 'follow' then
        local n = 0
        for i, l in pairs(leaders) do if l == src and i ~= id then n = n + 1 end end
        if n >= Config.MaxFollowing then return tell(src, ('You can lead %d animals at a time.'):format(Config.MaxFollowing)) end
        leaders[id] = src
    else
        leaders[id] = nil
        if mode == 'wander' then a.hx, a.hy, a.hz = a.x, a.y, a.z end
    end
    a.mode = mode
    penOf(a)
    save(a)
    sendOne(a)
    if a.pen and mode == 'wander' then tell(src, ('The %s has the run of the pen and stays inside it.'):format(A[a.key].label:lower())) end
end)

-- where an animal that follows has got to: from the one it follows, and only close to them
RegisterNetEvent('sb_livestock:pos', function(list)
    local src = source
    local p = where(src)
    if type(list) ~= 'table' or not p then return end
    for _, e in ipairs(list) do
        local a = type(e) == 'table' and math.type(e.id) == 'integer' and animals[e.id]
        local x, y, z, h = tonumber(e.x), tonumber(e.y), tonumber(e.z), tonumber(e.h)
        if a and leaders[e.id] == src and x and y and z and dist(p, { x = x, y = y, z = z }) < 20.0 then
            a.x, a.y, a.z, a.h = x, y, z, h or a.h
        end
    end
end)

---------------------------------------------------------------------------
-- collecting eggs, milk, wool
---------------------------------------------------------------------------
RegisterNetEvent('sb_livestock:collect', function(id)
    local src = source
    local a, p = mine(src, id), where(src)
    if not a or not p or busy[src] or dist(p, a) > 6.0 then return end
    local c, now = A[a.key], os.time()
    local pr = c.product
    if not pr then return end
    if not grown(a, now) then return tell(src, ('This %s is still young.'):format(c.label:lower())) end
    local wait = pr.every * 60 - (now - a.last)
    if wait > 0 then return tell(src, ('Nothing yet. Come back in about %d minutes.'):format(math.ceil(wait / 60))) end
    if not tended(a, 'feed') or not tended(a, 'water') then
        return tell(src, ('It needs a filled feed trough and water trough within %d m to give %s.'):format(math.floor(Config.TroughReach), pr.label))
    end
    local n = math.random(pr.from, pr.to)
    if not Inv:canCarryItem(src, pr.item, n) then return tell(src, 'Your satchel is too full.') end
    busy[src] = true
    a.last = now
    save(a)
    Inv:addItem(src, pr.item, n)
    busy[src] = nil
    skillAdd(src, 4)
    sendOne(a)
    tell(src, ('You got %d %s.'):format(n, pr.label))
end)

---------------------------------------------------------------------------
-- selling a grown animal you led to a butcher
---------------------------------------------------------------------------
RegisterNetEvent('sb_livestock:sell', function(id)
    local src = source
    local a, p = mine(src, id), where(src)
    if not a or not p or busy[src] then return end
    local at
    for _, b in ipairs(Config.Butchers) do if flat(p, b) < Config.SellReach and flat(a, b) < Config.SellReach then at = b end end
    if not at then return tell(src, 'Lead it to a butcher to sell it.') end
    local c, now = A[a.key], os.time()
    local price = grown(a, now) and c.sell or math.floor(c.sell * growth(a, now) * 100 / 2) / 100
    local char = charOf(src)
    if not char then return end
    busy[src] = true
    animals[id], leaders[id] = nil, nil
    MySQL.update('DELETE FROM sb_livestock WHERE id = ?', { id })
    char.addCurrency(0, price)
    busy[src] = nil
    TriggerClientEvent('sb_livestock:gone', -1, id)
    tell(src, ('The butcher paid $%s for your %s.'):format(price, c.label:lower()))
end)

---------------------------------------------------------------------------
-- slaughtering your own animal for meat and the rest (young ones give half)
---------------------------------------------------------------------------
RegisterNetEvent('sb_livestock:slaughter', function(id)
    local src = source
    local a, p = mine(src, id), where(src)
    if not a or not p or busy[src] or dist(p, a) > 6.0 then return end
    local c, now = A[a.key], os.time()
    local yields = Config.Slaughter[c.kind]
    if not yields then return end
    local g = grown(a, now) and 1.0 or 0.5
    local give = {}
    for _, y in ipairs(yields) do
        local n = math.max(1, math.floor(math.random(y.from, y.to) * g + 0.5))
        if not Inv:canCarryItem(src, y.item, n) then return tell(src, 'Your satchel is too full to carry what this animal gives.') end
        give[#give + 1] = { y.item, n, y.label }
    end
    busy[src] = true
    animals[id], leaders[id] = nil, nil
    MySQL.update('DELETE FROM sb_livestock WHERE id = ?', { id })
    TriggerClientEvent('sb_livestock:gone', -1, id)
    local parts = {}
    for _, it in ipairs(give) do Inv:addItem(src, it[1], it[2]); parts[#parts + 1] = it[2] .. ' ' .. it[3] end
    busy[src] = nil
    skillAdd(src, 3)
    tell(src, ('You slaughtered your %s: %s.'):format(c.label:lower(), table.concat(parts, ', ')))
end)

---------------------------------------------------------------------------
-- filling troughs (your own settlement pieces)
---------------------------------------------------------------------------
local function saveTrough(pid) local t = troughs[pid] SetResourceKvp('t:' .. pid, json.encode(t)) end
RegisterNetEvent('sb_livestock:fill', function(kind)
    local src = source
    local T, p = Config.Troughs[kind], where(src)
    if not ready or not T or not p or busy[src] or GetResourceState('sb_settlement') ~= 'started' then return end
    local ok, pid, owner = pcall(function() return exports.sb_settlement:PieceNear(src, T.piece, 3.5) end)
    if not ok or not pid then return tell(src, 'Only troughs built on a claim you can use.') end
    busy[src] = true
    if kind == 'feed' then
        local left, used = T.need, {}
        for _, item in ipairs(T.items) do
            if left <= 0 then break end
            local have = tonumber(Inv:getItemCount(src, nil, item)) or 0
            local take = math.min(have, left)
            if take > 0 then used[#used + 1] = { item, take }; left = left - take end
        end
        if left > 0 then busy[src] = nil return tell(src, ('You need %d corn, wheat, carrots or potatoes.'):format(T.need)) end
        for _, u in ipairs(used) do Inv:subItem(src, u[1], u[2]) end
    else
        local can = Inv:getItem(src, Config.FullCan)
        if not can then busy[src] = nil return tell(src, 'You need a full water jug (fill an empty one in a river or lake).') end
        local meta = type(can.metadata) == 'table' and can.metadata or {}
        local left = (tonumber(meta.uses) or Config.CanUses) - 1
        if left <= 0 then
            Inv:subItemID(src, can.id, nil, nil, 1)
            Inv:addItem(src, Config.EmptyCan, 1)
        else
            local new = {}
            for k, v in pairs(meta) do new[k] = v end
            new.uses, new.description = left, ('Enough water for %d more plants'):format(left)
            Inv:setItemMetadata(src, can.id, new, 1)
        end
    end
    troughs[pid] = { kind = kind, till = os.time() + T.hours * 3600, x = p.x, y = p.y, z = p.z }
    saveTrough(pid)
    busy[src] = nil
    skillAdd(src, 2)
    tell(src, ('Trough filled. It lasts %d hours for animals within %d m.'):format(T.hours, math.floor(Config.TroughReach)))
end)

---------------------------------------------------------------------------
-- wandering, breeding, saving
---------------------------------------------------------------------------
CreateThread(function()                                     -- wanderers pick a new spot now and then
    while true do
        Wait(12000)
        if ready then
            for _, a in pairs(animals) do
                if a.mode ~= 'follow' and penOf(a) then sendOne(a) end
                if a.mode == 'wander' and a.pen and math.random() < 0.4 then       -- anywhere in its pen, clear of the fence
                    local p, r = a.pen, math.rad(a.pen.h)
                    local lx, ly = (math.random() * 2 - 1) * (p.w - 1.6), 1.6 + math.random() * (p.d - 3.2)
                    a.x, a.y, a.z = p.x + lx * math.cos(r) - ly * math.sin(r), p.y + lx * math.sin(r) + ly * math.cos(r), a.hz
                    TriggerClientEvent('sb_livestock:walk', -1, a.id, a.x, a.y, a.z)
                elseif a.mode == 'wander' and not a.pen and math.random() < 0.4 then
                    local r, t = Config.WanderRadius * math.sqrt(math.random()), math.random() * 2 * math.pi
                    a.x, a.y, a.z = a.hx + r * math.cos(t), a.hy + r * math.sin(t), a.hz
                    TriggerClientEvent('sb_livestock:walk', -1, a.id, a.x, a.y, a.z)
                end
            end
        end
    end
end)

CreateThread(function()                                     -- follow positions saved now and then
    while true do
        Wait(30000)
        for id in pairs(leaders) do local a = animals[id] if a then save(a) end end
    end
end)

CreateThread(function()                                     -- a male and a female of a kind, grown, fed and watered, near each other
    while true do
        Wait(Config.Breed.everyMinutes * 60000)
        if ready then
            local now, groups = os.time(), {}
            for _, a in pairs(animals) do
                local c = A[a.key]
                if grown(a, now) and a.mode ~= 'follow' and tended(a, 'feed') and tended(a, 'water') then
                    local g = a.owner .. ':' .. c.kind
                    groups[g] = groups[g] or { m = {}, f = {}, owner = a.owner, kind = c.kind }
                    table.insert(groups[g][c.sex], a)
                end
            end
            for _, g in pairs(groups) do
                if #g.m > 0 and #g.f > 0 and math.random() < Config.Breed.chance and ownedBy(g.owner) < Config.MaxPerPlayer then
                    local mother = g.f[math.random(#g.f)]
                    local pair = false
                    for _, m in ipairs(g.m) do if dist(m, mother) < Config.Breed.reach then pair = true end end
                    if pair then
                        local keys = {}
                        for k, c in pairs(A) do if c.kind == g.kind then keys[#keys + 1] = k end end
                        local key = keys[math.random(#keys)]
                        local x, y, z = mother.x + 1.0, mother.y + 0.5, mother.z
                        local ok, newId = pcall(MySQL.insert.await, 'INSERT INTO sb_livestock (owner, `key`, x, y, z, h, mode, hx, hy, hz, born, last) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
                            { g.owner, key, x, y, z, mother.h, mother.mode, mother.hx, mother.hy, mother.hz, now, now })
                        if ok and newId then
                            local b = { id = newId, owner = g.owner, key = key, x = x, y = y, z = z, h = mother.h, mode = mother.mode, hx = mother.hx, hy = mother.hy, hz = mother.hz, born = now, last = now }
                            animals[newId] = b
                            sendOne(b)
                            for _, s in ipairs(GetPlayers()) do
                                if cid(tonumber(s)) == g.owner then
                                    tell(tonumber(s), ('A young %s was born on your ranch.'):format(A[key].label:lower()))
                                    skillAdd(tonumber(s), 10)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end)

CreateThread(function()                                     -- growth and "ready" marks kept fresh for everyone
    while true do
        Wait(120000)
        if ready then sendAll() end
    end
end)

RegisterNetEvent('sb_livestock:hello', function() local src = source TriggerClientEvent('sb_livestock:me', src, cid(src)) sendAll(src) end)
AddEventHandler('vorp:SelectedCharacter', function(src)
    src = tonumber(src)
    SetTimeout(3000, function() if src and GetPlayerName(src) then TriggerClientEvent('sb_livestock:me', src, cid(src)) sendAll(src) end end)
end)

AddEventHandler('playerDropped', function()
    local src = source
    busy[src] = nil
    for id, l in pairs(leaders) do                          -- what they were leading stays where it is
        if l == src then
            leaders[id] = nil
            local a = animals[id]
            if a then a.mode = 'stay'; save(a); sendOne(a) end
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for id in pairs(leaders) do local a = animals[id] if a then a.mode = 'stay'; save(a) end end
end)

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_livestock (id INT AUTO_INCREMENT PRIMARY KEY, owner INT NOT NULL, `key` VARCHAR(20) NOT NULL,
        x DOUBLE NOT NULL, y DOUBLE NOT NULL, z DOUBLE NOT NULL, h DOUBLE NOT NULL DEFAULT 0, mode VARCHAR(8) NOT NULL DEFAULT 'stay',
        hx DOUBLE NOT NULL, hy DOUBLE NOT NULL, hz DOUBLE NOT NULL, born BIGINT NOT NULL, last BIGINT NOT NULL, KEY owner (owner))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_livestock') or {}) do
        if A[r.key] then
            local mode = r.mode == 'follow' and 'stay' or r.mode          -- nobody is leading them after a restart
            animals[r.id] = { id = r.id, owner = r.owner, key = r.key, x = r.x, y = r.y, z = r.z, h = r.h, mode = mode, hx = r.hx, hy = r.hy, hz = r.hz, born = r.born, last = r.last }
        end
    end
    -- troughs filled before the restart
    local h = StartFindKvp('t:')
    if h ~= -1 then
        repeat
            local k = FindKvp(h)
            if k then
                local ok, t = pcall(json.decode, GetResourceKvpString(k))
                local pid = tonumber(k:sub(3))
                if ok and type(t) == 'table' and pid and (tonumber(t.till) or 0) > os.time() then troughs[pid] = t else DeleteResourceKvp(k) end
            end
        until not k
        EndFindKvp(h)
    end
    ready = true
    sendAll()
end)

---------------------------------------------------------------------------
-- admins: /adminanimal <hen|rooster|cow|bull|ewe|ram|sow|boar|all> [young]  - free, follows you
---------------------------------------------------------------------------
local function yes(v) return v == true or v == 1 end
local function isAdmin(src)
    if yes(IsPlayerAceAllowed(src, 'group.admin')) or yes(IsPlayerAceAllowed(src, 'command')) then return true end
    local user = Core.getUser(src)
    return user ~= nil and user.getGroup == 'admin'
end
RegisterCommand('adminanimal', function(src, args)
    if src == 0 or not ready then return end
    if not isAdmin(src) then return tell(src, 'Admins only.') end
    local owner, p = cid(src), where(src)
    if not owner or not p then return end
    local what, young = (args[1] or ''):lower(), (args[2] or ''):lower() == 'young'
    local keys = {}
    if what == 'all' then keys = Config.Order elseif A[what] then keys = { what }
    else return tell(src, 'Use: /adminanimal hen, rooster, cow, bull, ewe, ram, sow, boar or all (add "young" for a baby).') end
    local now, made = os.time(), 0
    for i, key in ipairs(keys) do
        if ownedBy(owner) >= Config.MaxPerPlayer then tell(src, 'You own the most animals one character can keep.') break end
        local born = young and now or now - Config.GrowHours * 3600 - 60
        local x, y, z = p.x + (i % 4) * 1.5 - 2.0, p.y - 2.0 - math.floor(i / 4) * 1.5, p.z - 0.5
        local ok, newId = pcall(MySQL.insert.await, 'INSERT INTO sb_livestock (owner, `key`, x, y, z, h, mode, hx, hy, hz, born, last) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
            { owner, key, x, y, z, 0.0, 'stay', x, y, z, born, now - 86400 })
        if ok and newId then
            local a = { id = newId, owner = owner, key = key, x = x, y = y, z = z, h = 0.0, mode = 'stay', hx = x, hy = y, hz = z, born = born, last = now - 86400 }
            animals[newId] = a
            sendOne(a)
            made = made + 1
        end
    end
    print(('[sb_livestock] admin %s spawned %d animal(s): %s'):format(GetPlayerName(src) or src, made, what))
    tell(src, ('Spawned %d animal(s). They stand where they are; their eggs, milk and wool are ready now.'):format(made))
end, false)

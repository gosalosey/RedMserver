-- Wagon work (server): what is on the hunting wagon, who rides the coach, what the crew eats, what the stall sells. All pay is decided here.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local jobs, rest, earned, busy, last = {}, {}, {}, {}, {}      -- by player; earned by character
local hunt = {}                                                -- wagon id -> list of { id, kind, model, quality, name }
local ready = false
local load_ = load                                         -- Lua's own load; below, load() reads a wagon

local function tell(src, msg) Core.NotifyRightTip(src, msg, 6000) end
local function character(src) local u = Core.getUser(src); local c = u and u.getUsedCharacter; return c and c.charIdentifier and c or nil end
local function where(src) local p = GetPlayerPed(src); return p and p ~= 0 and GetEntityCoords(p) or nil end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function cents(v) return math.floor(v * 100 + .5) / 100 end
local function soon(src, what, ms) local t, k = GetGameTimer(), src .. what; if t < (last[k] or 0) then return true end last[k] = t + ms end
local function wagon(src, job)                             -- the player's own wagon, close to them, and what it is for
    local w = exports.sb_stables:ActiveWagon(src)
    local kind, me = w and Config.Wagons[w.model], where(src)
    if not kind or not me or (job and kind.job ~= job) then return end
    w.kind, w.at = kind, GetEntityCoords(w.entity)
    if dist(w.at, me) > 15.0 then return end
    return w
end
local function at(s) return s.at or s end                    -- a place: { name, at } (or a bare vector)
local function stopAt(p, list) for i, s in ipairs(Config[list or 'Stops']) do if dist(p, at(s)) < Config.StopReach then return i end end end
local function locked(src, f) if busy[src] then return end busy[src] = true; local ok, e = pcall(f); busy[src] = nil; if not ok then print('[sb_wagonwork] ' .. tostring(e)) end end

local function room(cid)
    local h, e = os.time() // 3600, earned[cid]
    if not e or e.hour ~= h then e = { hour = h, sum = 0 }; earned[cid] = e end
    return math.max(0, Config.HourCap - e.sum), e
end
local function pay(c, v)                                   -- -> what was really paid
    local left, e = room(c.charIdentifier)
    v = cents(math.min(v, left))
    if v > 0 then e.sum = e.sum + v; c.addCurrency(0, v) end
    return v
end
local DONE = 'That is all the wagon work for this hour. You can do it again later.'
local function send(src) TriggerClientEvent('sb_wagonwork:job', src, jobs[src] and jobs[src].view or nil) end
local function drop(src, msg) if not jobs[src] then return end jobs[src] = nil; rest[src] = os.time() + 15; send(src); if msg then tell(src, msg) end end
local function pick(list) return list[math.random(#list)] end
local function trip(from, least)
    local l = {}
    for i, s in ipairs(Config.Stops) do if i ~= from and dist(s.at, Config.Stops[from].at) >= least then l[#l + 1] = i end end
    local to = pick(l)
    return to, dist(Config.Stops[to].at, Config.Stops[from].at)
end

---------------------------------------------------------------------------
-- the hunting wagon
---------------------------------------------------------------------------
local function load(id)
    if not hunt[id] then
        local rows = MySQL.query.await('SELECT id, kind, model, quality, name FROM sb_wagon_hunt WHERE wagon = ? ORDER BY id', { id }) or {}
        hunt[id] = hunt[id] or rows
    end
    return hunt[id]
end
local peltOf = {}                                          -- pelt quality hash -> the animal, from the price list of vorp_hunting
do
    local env = setmetatable({}, { __index = _G })
    local f = load_(LoadResourceFile('vorp_hunting', 'config.lua') or '', '@vorp_hunting/config.lua', 't', env)
    if f and pcall(f) and env.Config then
        for model, a in pairs(env.Config.Animals) do for _, q in ipairs({ a.poor or false, a.good or false, a.perfect or false }) do if q and not peltOf[q] then peltOf[q] = model end end end
    end
end
exports('HuntLoad', function(id) return ready and #load(id) or 0 end)
local function showLoad(src, w) TriggerClientEvent('sb_wagonwork:load', src, #load(w.id), Config.Hunt.room) end

RegisterNetEvent('sb_wagonwork:hunt', function(net, kind, quality)
    local src = source
    if not ready or math.type(net) ~= 'integer' or (kind ~= 'carcass' and kind ~= 'pelt') or soon(src, 'hunt', 800) then return end
    if quality ~= nil and math.type(quality) ~= 'integer' then return end
    locked(src, function()
        local w, me = wagon(src, 'hunt'), where(src)
        if not w or dist(me, w.at) > Config.Hunt.reach + 3.0 then return end
        local e = NetworkGetEntityFromNetworkId(net)
        if not e or e == 0 or not DoesEntityExist(e) or dist(GetEntityCoords(e), me) > 6.0 then return tell(src, 'That could not be loaded. Try again.') end
        local t, model = GetEntityType(e), GetEntityModel(e)
        if t == 2 or (t == 1 and IsPedAPlayer(e)) then return end
        if kind == 'carcass' then quality = nil end
        local animal = kind == 'pelt' and 0 or model
        if kind == 'pelt' then animal = peltOf[quality] end
        local name = animal and exports.vorp_hunting:AnimalName(kind, animal, quality)
        if not name then return tell(src, 'No butcher buys that.') end
        local l = load(w.id)
        if #l >= Config.Hunt.room then return tell(src, 'The wagon is full. Take the load to a butcher.') end
        local id = MySQL.insert.await('INSERT INTO sb_wagon_hunt (wagon, kind, model, quality, name) VALUES (?, ?, ?, ?, ?)', { w.id, kind, animal, quality, name })
        if not id then return tell(src, 'That could not be loaded. Try again.') end
        DeleteEntity(e)
        l[#l + 1] = { id = id, kind = kind, model = animal, quality = quality, name = name }
        TriggerClientEvent('sb_wagonwork:stowed', src, net)
        tell(src, ('%s%s loaded. %d of %d places used.'):format(name, kind == 'pelt' and ' pelt' or '', #l, Config.Hunt.room))
        showLoad(src, w)
    end)
end)
RegisterNetEvent('sb_wagonwork:huntSell', function()
    local src = source
    if not ready or soon(src, 'sell', 1500) then return end
    locked(src, function()
        local w, me, near = wagon(src), where(src), false
        w = w or (function()                               -- the wagon may stand a little further away, outside the shop
            local o = exports.sb_stables:ActiveWagon(src)
            if o and Config.Wagons[o.model] then o.kind, o.at = Config.Wagons[o.model], GetEntityCoords(o.entity); return o end
        end)()
        if not w or w.kind.job ~= 'hunt' or not me then return end
        for _, b in ipairs(Config.Butchers) do if dist(me, b) < 5.0 and dist(w.at, b) < Config.Hunt.butcherReach + 5.0 then near = true end end
        local c, l = character(src), load(w.id)
        if not near or not c then return end
        if #l == 0 then return tell(src, 'There is nothing on your wagon.') end
        local before, n = c.money, 0
        while #l > 0 do
            local a = l[#l]
            if MySQL.update.await('DELETE FROM sb_wagon_hunt WHERE id = ?', { a.id }) ~= 1 then break end      -- off the books first: never sold twice
            l[#l] = nil
            if exports.vorp_hunting:SellStored(src, a.kind, a.model, a.quality) then n = n + 1 end
        end
        local c2 = character(src)
        tell(src, ('The butcher took all %d. You made $%.2f, and the meat is in your satchel.'):format(n, cents((c2 and c2.money or before) - before)))
        showLoad(src, w)
    end)
end)
RegisterNetEvent('sb_wagonwork:hello', function()          -- the wagon just came out: what is on it
    local src = source
    if soon(src, 'hello', 1000) then return end
    for _ = 1, 10 do
        local w = ready and exports.sb_stables:ActiveWagon(src)
        if w then if Config.Wagons[w.model] and Config.Wagons[w.model].job == 'hunt' then showLoad(src, w) end return end
        Wait(500)
    end
end)

---------------------------------------------------------------------------
-- asking for work at a stop: passengers or a hungry crew
---------------------------------------------------------------------------
local function free(src, c)
    if (rest[src] or 0) > os.time() then tell(src, 'Nobody right now. Try again in a moment.') return false end
    if room(c.charIdentifier) <= 0 then tell(src, DONE) return false end
    return true
end
RegisterNetEvent('sb_wagonwork:ask', function()
    local src = source
    if soon(src, 'ask', 1200) then return end
    local w, c = wagon(src), character(src)
    local H = w and Config.Hauls[w.kind.job]
    local from = w and stopAt(w.at, H and H.from)
    if not from or not c then return end
    local j = jobs[src]
    if j and j.stage ~= 'offer' then return end
    if not j and not free(src, c) then return end
    if w.kind.job == 'coach' then
        local C = Config.Coach
        local to, d = trip(from, C.minTrip)
        local n, km = math.random(1, w.kind.party), d / 1000
        local fare = cents(math.min(C.max, (C.base + C.perKm * km) * (1 + C.perHead * (n - 1)) * w.kind.fare))
        local hurry = math.random(100) <= C.hurry.chance and math.floor(C.hurry.spare + km * C.hurry.secsPerKm) or nil
        jobs[src] = { type = 'coach', stage = 'offer', wagon = w.id, from = from, to = to, d = d, n = n, fare = fare, hurry = hurry, till = os.time() + C.offerSecs, bumps = 0 }
        jobs[src].view = { type = 'coach', stage = 'offer', to = to, n = n, pay = fare, km = cents(km), hurry = hurry, who = Config.Who[n], secs = C.offerSecs }
    elseif w.kind.job == 'chuck' then
        local C = Config.Chuck
        local to, d = trip(from, C.minTrip)
        local n = math.random(w.kind.plates[1], w.kind.plates[2])
        local travel = cents(C.base + C.perKm * d / 1000)
        jobs[src] = { type = 'chuck', stage = 'offer', wagon = w.id, from = from, to = to, d = d, n = n, travel = travel, till = os.time() + 60 }
        jobs[src].view = { type = 'chuck', stage = 'offer', to = to, n = n, pay = travel, km = cents(d / 1000), secs = 60 }
    elseif H then
        local fromAt, l = at(Config[H.from][from]), {}
        for i, p in ipairs(Config[H.to]) do
            local d = dist(at(p), fromAt)
            if d >= H.minTrip and d <= (H.maxTrip or 1e9) then l[#l + 1] = { i, d } end
        end
        if #l == 0 then return tell(src, 'Nobody here needs that hauled right now. Try another place.') end
        local t = pick(l)
        local n = H.people and math.random(2, w.kind.party or 3) or 1
        local fare = cents(math.min(H.max, (H.base + H.perKm * t[2] / 1000) * (1 + (H.perHead or 0) * (n - 1))))
        jobs[src] = { type = w.kind.job, haul = true, stage = 'offer', wagon = w.id, from = from, to = t[1], list = H.to, d = t[2], n = n, fare = fare, till = os.time() + 60, bumps = 0 }
        jobs[src].view = { type = w.kind.job, haul = true, stage = 'offer', to = t[1], list = H.to, n = n, pay = fare, km = cents(t[2] / 1000), secs = 60 }
    else return end
    send(src)
end)
RegisterNetEvent('sb_wagonwork:accept', function()
    local src = source
    local j, w = jobs[src], wagon(src)
    if not j or j.stage ~= 'offer' or not w or w.id ~= j.wagon or stopAt(w.at, j.haul and Config.Hauls[j.type].from) ~= j.from then return end
    if os.time() > j.till then return drop(src, 'They did not wait.') end
    if j.type == 'coach' or (j.haul and Config.Hauls[j.type].people) then j.stage = 'board'; j.till = os.time() + 90
    elseif j.haul then j.stage = 'drive'; j.left = os.time(); j.till = os.time() + 3600
    else j.stage = 'drive'; j.left = os.time(); j.till = os.time() + Config.Chuck.minutes * 60; j.view.secs = Config.Chuck.minutes * 60 end
    j.view.stage = j.stage
    send(src)
    if j.type == 'chuck' then tell(src, ('The crew at %s wants %d hot meals. Cook them and put them in the wagon box (U).'):format(Config.Stops[j.to].name, j.n)) end
end)
RegisterNetEvent('sb_wagonwork:boarded', function(n)
    local src = source
    local j = jobs[src]
    if not j or j.stage ~= 'board' or math.type(n) ~= 'integer' then return end
    if n < 1 then return drop(src, 'They could not get in, and went another way.') end
    if n < j.n then                                        -- not enough seats: the fare is for those who got in
        local C = j.haul and Config.Hauls[j.type] or Config.Coach
        j.fare = cents(j.fare * (1 + C.perHead * (n - 1)) / (1 + C.perHead * (j.n - 1))); j.n = n
    end
    j.stage, j.left, j.view.stage, j.view.pay, j.view.n = 'drive', os.time(), 'drive', j.fare, j.n
    j.till = os.time() + 3600
    j.view.secs = j.hurry
    send(src)
end)
RegisterNetEvent('sb_wagonwork:bump', function()           -- a hard knock only ever costs the driver
    local j = jobs[source]
    if not j or not (j.type == 'coach' or (j.haul and Config.Hauls[j.type].care)) or j.stage ~= 'drive' or soon(source, 'bump', 2500) then return end
    j.bumps = j.bumps + 1
    j.view.bumps = j.bumps
end)
local function arrived(j, w) return w and w.id == j.wagon and dist(w.at, at(Config[j.list or 'Stops'][j.to])) < Config.StopReach + 5.0 and os.time() - j.left >= j.d / Config.MaxSpeed end
RegisterNetEvent('sb_wagonwork:drop', function()          -- the end of a haul: workers off, or the load delivered
    local src = source
    if soon(src, 'drop', 1000) then return end
    local j, w, c = jobs[src], wagon(src), character(src)
    if not j or not j.haul or j.stage ~= 'drive' or not c or not arrived(j, w) then return end
    local H = Config.Hauls[j.type]
    local care = H.care and math.max(40, 100 - j.bumps * H.care) or 100
    jobs[src] = nil
    rest[src] = os.time() + H.rest
    local got = pay(c, j.fare * care / 100)
    local how = care >= 90 and 'Not a scratch on it.' or care >= 60 and 'A few things got knocked about.' or 'Much of it arrived broken.'
    tell(src, got <= 0 and DONE or (H.people and H.done:format(got) or H.done:format(how, got)))
    send(src)
end)
RegisterNetEvent('sb_wagonwork:arrive', function()
    local src = source
    if soon(src, 'arrive', 1000) then return end
    local j, w, c = jobs[src], wagon(src), character(src)
    if not j or j.type ~= 'coach' or j.stage ~= 'drive' or not c or not arrived(j, w) then return end
    local C, late = Config.Coach, j.hurry and os.time() - j.left > j.hurry
    local comfort = math.max(0, 100 - j.bumps * C.bump)
    local total = j.fare + j.fare * C.tip * comfort / 100 + (j.hurry and not late and j.fare * C.hurry.extra or 0)
    jobs[src] = nil
    rest[src] = os.time() + C.rest
    local got = pay(c, total)
    tell(src, got <= 0 and DONE or ('%s in %s. Fare and tip: $%.2f.%s'):format(
        comfort >= 85 and 'A fine, smooth ride. Everybody is' or comfort >= 45 and 'A bumpy ride, but they are' or 'Shaken and bruised, they are', Config.Stops[j.to].name, got,
        j.hurry and (late and ' They missed their appointment.' or ' Right on time!') or ''))
    send(src)
end)
RegisterNetEvent('sb_wagonwork:lost', function(why)        -- passengers hurt or left behind, or the player gives up
    local src = source
    if not jobs[src] then return end
    if jobs[src].type == 'market' then return end
    drop(src, why == 'hurt' and 'A passenger got hurt. Nobody pays for that.' or why == 'left' and 'You left your passengers behind. They found another ride.' or 'You called it off.')
end)

---------------------------------------------------------------------------
-- food and goods come out of the wagon box only, so nobody loses what they did not mean to sell
---------------------------------------------------------------------------
local function inBox(src, prices, factor)
    local box = exports.sb_stables:WagonBox(src)
    if not box then return nil end
    local by, list = {}, {}
    for _, i in ipairs(Inv:getCustomInventoryItems(box) or {}) do
        local v = prices[i.name]
        if v and (i.amount or 0) > 0 then
            local e = by[i.name]
            if not e then e = { name = i.name, label = i.label or i.name, price = v * (factor or 1), n = 0 }; by[i.name] = e; list[#list + 1] = e end
            e.n = e.n + i.amount
        end
    end
    return box, list
end
RegisterNetEvent('sb_wagonwork:serve', function()
    local src = source
    if soon(src, 'serve', 1500) then return end
    locked(src, function()
        local j, w, c = jobs[src], wagon(src, 'chuck'), character(src)
        if not j or j.type ~= 'chuck' or j.stage ~= 'drive' or not c or not arrived(j, w) then return end
        if os.time() > j.till then return drop(src, 'You are too late. The crew has gone.') end
        if room(c.charIdentifier) <= 0 then return tell(src, DONE) end
        local box, list = inBox(src, Config.Meals)
        if not box then return tell(src, 'Close the wagon box first.') end
        table.sort(list, function(a, b) return a.price > b.price end)
        local have = 0
        for _, e in ipairs(list) do have = have + e.n end
        if have < j.n then return tell(src, ('The crew needs %d meals. There are %d in the wagon box.'):format(j.n, have)) end
        -- one of each dish first (they like a choice), then the best ones
        local take, left, kinds = {}, j.n, 0
        for i, e in ipairs(list) do if left > 0 and i <= Config.Chuck.kinds then take[i] = 1; left = left - 1; kinds = kinds + 1 end end
        for i, e in ipairs(list) do local n = math.min(left, e.n - (take[i] or 0)); if n > 0 then if not take[i] then kinds = kinds + 1 end take[i] = (take[i] or 0) + n; left = left - n end end
        local sum, served = 0, 0
        for i, e in ipairs(list) do if take[i] and Inv:removeItemFromCustomInventory(box, e.name, take[i]) then sum = sum + e.price * take[i]; served = served + take[i] end end
        if served == 0 then return tell(src, 'The food could not be taken out. Try again.') end
        local choice = kinds >= Config.Chuck.kinds
        jobs[src] = nil
        rest[src] = os.time() + Config.Chuck.rest
        local got = pay(c, math.min(Config.Chuck.max, (j.travel + sum) * (choice and 1 + Config.Chuck.variety or 1)))
        TriggerClientEvent('sb_wagonwork:fed', src)
        tell(src, ('The crew ate well%s. They paid $%.2f for %d meals.'):format(choice and ' and liked having a choice' or '', got, served))
        send(src)
    end)
end)

---------------------------------------------------------------------------
-- the market stall
---------------------------------------------------------------------------
local goods = {}
for k, v in pairs(Config.Goods) do goods[k] = v end
for k, v in pairs(Config.Meals) do goods[k] = v * Config.StallMeal end
local function stall(src) local w = wagon(src, 'market'); if w and dist(w.at, where(src)) < Config.Market.reach and stopAt(w.at) then return w end end
RegisterNetEvent('sb_wagonwork:stall', function()
    local src = source
    if soon(src, 'stall', 1500) then return end
    if jobs[src] then if jobs[src].type == 'market' then drop(src, ('Stall closed. You sold for $%.2f.'):format(jobs[src].sum)) end return end
    local w, c = stall(src), character(src)
    if not w or not c or not free(src, c) then return end
    local box, list = inBox(src, goods)
    if not box then return tell(src, 'Close the wagon box first.') end
    if #list == 0 then return tell(src, 'Put crops, food, milk, eggs, wool or leather in the cart first (U).') end
    local j = { type = 'market', stage = 'open', wagon = w.id, sum = 0 }
    j.view = { type = 'market', stage = 'open', sum = 0 }
    jobs[src] = j
    send(src)
    tell(src, 'Your stall is open. Stay by the cart and customers will come.')
    CreateThread(function()
        while jobs[src] == j do
            Wait(math.random(Config.Market.every[1], Config.Market.every[2]) * 1000)
            if jobs[src] ~= j then return end
            local ok = stall(src)
            if not ok or ok.id ~= j.wagon then return drop(src, 'You left your stall, so it is closed.') end
            TriggerClientEvent('sb_wagonwork:customer', src)
            Wait(Config.Market.walk * 1000)
            if jobs[src] ~= j then return end
            ok, c = stall(src), character(src)
            if not ok or ok.id ~= j.wagon or not c then return drop(src, 'You left your stall, so it is closed.') end
            if room(c.charIdentifier) <= 0 then return drop(src, DONE) end
            local b, l = inBox(src, goods)
            if b then
                if #l == 0 then return drop(src, ('Sold out! You made $%.2f.'):format(j.sum)) end
                local e = pick(l)
                local n = math.min(e.n, math.random(Config.Market.take[1], Config.Market.take[2]))
                if Inv:removeItemFromCustomInventory(b, e.name, n) then
                    local got = pay(c, e.price * n)
                    j.sum = cents(j.sum + got); j.view.sum = j.sum
                    tell(src, ('Sold %d %s for $%.2f.'):format(n, e.label, got))
                    send(src)
                end
            end
        end
    end)
end)

---------------------------------------------------------------------------
CreateThread(function()                                    -- offers that ran out, wagons that went home
    while true do
        Wait(3000)
        for src, j in pairs(jobs) do
            if j.till and os.time() > j.till then drop(src, j.stage == 'offer' and 'They did not wait.' or 'Too much time went by. The job is off.')
            elseif j.type ~= 'market' then
                local w = exports.sb_stables:ActiveWagon(src)
                if not w or w.id ~= j.wagon then drop(src, 'Your wagon is gone, so the job is off.') end
            end
        end
    end
end)
AddEventHandler('playerDropped', function()
    jobs[source], rest[source], busy[source] = nil, nil, nil
    for k in pairs(last) do if k:match('^' .. source .. '%a') then last[k] = nil end end
end)
AddEventHandler('vorp:SelectedCharacter', function(src) src = tonumber(src); if src and jobs[src] then drop(src) end end)
CreateThread(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_wagon_hunt (id INT AUTO_INCREMENT PRIMARY KEY, wagon INT NOT NULL, kind VARCHAR(10) NOT NULL,
        model BIGINT NOT NULL, quality BIGINT DEFAULT NULL, name VARCHAR(60) NOT NULL, at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, INDEX (wagon))]])
    ready = true
    print('[sb_wagonwork] ready')
end)

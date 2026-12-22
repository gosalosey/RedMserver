-- Trains (server): keeps the clock running, sells the tickets, tells everybody where the trains are.
local Core = exports.vorp_core:GetCore()
local S, T, K = Config.Stations, Plan.trains, Plan.tickets
local last, riders = {}, {}                                -- by player: when they last asked something, the train they are on

local function tell(src, m) if src then Core.NotifyRightTip(src, m, 7000) end end
local function character(src) local u = Core.getUser(src); local c = u and u.getUsedCharacter; return c and c.charIdentifier and c or nil end
local function where(src) local p = GetPlayerPed(src); return p and p ~= 0 and GetEntityCoords(p) or nil end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function often(src, ms) local t = GetGameTimer(); if t < (last[src] or 0) then return true end last[src] = t + ms end
local function near(p, i)
    local c = S[i].clerk or S[i].stop
    return dist(p, c) < (S[i].clerk and Config.Reach + 2.5 or 14.0) and math.abs(p.z - c.z) < 6.0
end
local function minutes(s)
    if s < 45 then return 'any moment now' end
    local m = math.ceil(s / 60)
    return ('in about %d minute%s'):format(m, m == 1 and '' or 's')
end
local function index(key) for i, s in ipairs(S) do if s.key == key then return i end end end
local function fare(a, b)
    return math.floor(math.min(Config.MaxFare, Config.Fare + Config.PerKm * dist(S[a].stop, S[b].stop) / 1000) * 20 + .5) / 20
end

---------------------------------------------------------------------------
-- tickets: kept by character, so a restart does not cost anybody one
---------------------------------------------------------------------------
local function save(id)
    local k = K[id]
    if k then SetResourceKvp('ticket:' .. id, json.encode({ to = S[k.to].key, from = k.from and S[k.from].key, paid = k.paid, used = k.used }))
    else DeleteResourceKvp('ticket:' .. id) end
end
local function ticket(src, c)                              -- the character's ticket, looked up in the store the first time
    local id = c.charIdentifier
    local k = K[id]
    if not k then
        local ok, d = pcall(json.decode, GetResourceKvpString('ticket:' .. id) or 'null')
        local to = ok and type(d) == 'table' and index(d.to)
        if not to then return end
        k = { to = to, from = index(d.from), paid = tonumber(d.paid) or 0, used = d.used }
        K[id] = k
    end
    k.src = src
    return k
end
local function view(k)
    if not k.src then return end
    local t = k.train and T[k.train]
    TriggerClientEvent('sb_trains:ticket', k.src, { to = S[k.to].name, from = k.from and S[k.from].name, aboard = k.aboard, train = k.train,
        board = t and k.lap1 and Plan.eta(t, k.lap1, k.from), arrive = t and k.lap2 and Plan.eta(t, k.lap2, k.to) })
end
local function drop(id)
    local k = K[id]
    K[id] = nil
    save(id)
    if k and k.src then TriggerClientEvent('sb_trains:ticket', k.src) end
end

---------------------------------------------------------------------------
-- the clerk
---------------------------------------------------------------------------
local function coming(i)                                   -- the next trains that stop here
    local list = {}
    for _, t in ipairs(T) do
        for n = t.lap, t.lap + 2 do
            local s = Plan.stopAt(Plan.lap(t, n).way, i)
            local here = t.at == i and n == t.lap
            if s and (here or ((n > t.lap or s > t.s + 60) and Plan.stops(t, n, { station = i, s = s }))) then
                local on = {}
                for m = n, n + 1 do
                    for _, x in ipairs(Rail.stops[Plan.lap(t, m).way]) do
                        if #on < 4 and (m > n or x.s > s) and Plan.stops(t, m, x) then on[#on + 1] = S[x.station].name end
                    end
                end
                list[#list + 1] = { secs = math.floor(Plan.eta(t, n, i) or 0), here = here, to = on }
            end
        end
    end
    table.sort(list, function(a, b) return a.secs < b.secs end)
    for n = #list, 4, -1 do list[n] = nil end
    return list
end

local function riding(p)                                   -- the train somebody at p really stands on
    for _, t in ipairs(T) do
        local off, at = Rail.locate(t.way, Plan.lap(t, t.lap + 1).way, t.s, p, 220.0)
        if off < 14.0 and at > t.s - 200.0 and at < t.s + 60.0 then return t end
    end
end

local function standing(src, i)                            -- is the player where they say? 0 is on board -> character, train
    if math.type(i) ~= 'integer' then return end
    local p, c = where(src), character(src)
    if not p or not c then return end
    if i == 0 then
        local t = riding(p)
        if t and riders[src] == t.id then return c, t end
    elseif S[i] and near(p, i) then return c end
end

local function open(src, i, c, t)
    local list = {}
    local from = t and (t.at or Plan.nextStop(t)) or i
    for to, s in ipairs(S) do
        local r
        if t then r = t.at ~= to and Plan.rideTo(t, to) elseif to ~= i then r = Plan.trip(i, to) end
        if r and from then
            list[#list + 1] = { i = to, name = s.name, fare = from == to and Config.Fare or fare(from, to),
                board = r.board and math.floor(r.board), ride = math.floor(r.arrive - (r.board or 0)) }
        end
    end
    local k = ticket(src, c)
    TriggerClientEvent('sb_trains:open', src, { station = i, name = t and 'On board' or S[i].name, coming = t and {} or coming(i), list = list,
        money = tonumber(c.money) or 0, ticket = k and { to = S[k.to].name, back = not k.used and k.paid or nil } or nil })
end

RegisterNetEvent('sb_trains:talk', function(i)
    local src = source
    if often(src, 400) then return end
    local c, t = standing(src, i)
    if c then open(src, i, c, t) end
end)

RegisterNetEvent('sb_trains:buy', function(i, to)
    local src = source
    if often(src, 700) then return end
    local c, t = standing(src, i)
    if not c or math.type(to) ~= 'integer' or not S[to] or to == i then return end
    local old = ticket(src, c)
    if old then return tell(src, ('You already have a ticket to %s. Hand it in or use it first.'):format(S[old.to].name)) end
    local from = t and (t.at or Plan.nextStop(t)) or i
    if not from or (t and t.at == to) then return end
    local r
    if t then r = Plan.rideTo(t, to) else r = Plan.trip(i, to) end
    if not r then return tell(src, 'No train can take you there right now. Try again in a few minutes.') end
    local price = from == to and Config.Fare or fare(from, to)
    if (tonumber(c.money) or 0) < price then return tell(src, ('A ticket to %s costs $%.2f.'):format(S[to].name, price)) end
    c.removeCurrency(0, price)
    local k = { to = to, from = from, paid = price, src = src }
    K[c.charIdentifier] = k
    if t then Plan.board(k, t); k.used = true else Plan.book(k, r) end
    save(c.charIdentifier)
    view(k)
    tell(src, t and ('Ticket to %s, $%.2f. The train will stop there for you.'):format(S[to].name, price)
        or ('Ticket to %s, $%.2f. Your train is here %s.'):format(S[to].name, price, minutes(r.board)))
end)

RegisterNetEvent('sb_trains:again', function(i)            -- a ticket from before a missed train or a restart: which train now?
    local src = source
    if often(src, 700) then return end
    local c, t = standing(src, i)
    local k = c and not t and ticket(src, c)
    if not k or k.aboard then return end
    if k.from and k.from ~= i and not k.used then return tell(src, ('This ticket starts at %s. You can hand it in for your money back.'):format(S[k.from].name)) end
    if k.to == i then return tell(src, ('This ticket is to %s, and that is right here.'):format(S[i].name)) end
    Plan.unbook(k)                                         -- its old place must not stand in the way of a new one
    local r = Plan.trip(i, k.to)
    if not r then view(k) return tell(src, 'No train can take you there right now. Try again in a few minutes.') end
    k.from = i
    Plan.book(k, r)
    view(k)
    tell(src, ('Your train to %s is here %s.'):format(S[k.to].name, minutes(r.board)))
end)

RegisterNetEvent('sb_trains:refund', function(i)
    local src = source
    if often(src, 700) then return end
    local c, t = standing(src, i)
    local k = c and not t and ticket(src, c)
    if not k or k.aboard then return end
    drop(c.charIdentifier)                                 -- first gone, then paid
    if not k.used and k.paid > 0 then
        c.addCurrency(0, k.paid)
        tell(src, ('You got $%.2f back for your ticket.'):format(k.paid))
    else tell(src, 'You threw the used ticket away.') end
end)

---------------------------------------------------------------------------
-- getting on and off
---------------------------------------------------------------------------
RegisterNetEvent('sb_trains:aboard', function(id)
    local src = source
    local p, c = where(src), character(src)
    if not p or not c then return end
    local t = math.type(id) == 'integer' and T[id] or nil
    if t and riding(p) ~= t then return end
    riders[src] = t and t.id or nil
    local k = ticket(src, c)
    if not t then
        if not k or not k.aboard then return end
        if k.arrived then return drop(c.charIdentifier) end
        Plan.unbook(k)
        k.from, k.used = nil, true
        save(c.charIdentifier)
        view(k)
        return tell(src, ('You got off early. Your ticket to %s is still good: show it to a clerk, or get back on a train.'):format(S[k.to].name))
    end
    if not k then return tell(src, ('You have no ticket. Press %s to buy one from the conductor, and the train will stop where you want.'):format(Config.Keyname)) end
    if k.aboard then return end
    if not k.used and k.from and dist(p, S[k.from].stop) > 400.0 then return tell(src, ('Your ticket starts at %s, not here.'):format(S[k.from].name)) end
    if t.at == k.to then return end
    if Plan.board(k, t) then
        k.used, k.arrived = true, nil
        save(c.charIdentifier)
        view(k)
        tell(src, ('All aboard for %s: there %s.'):format(S[k.to].name, minutes(Plan.eta(t, k.lap2, k.to) or 0)))
    else tell(src, ('This train will not come through %s for a while. Ask the clerk which one does.'):format(S[k.to].name)) end
end)

local on = {}
function on.arrive(t, st)
    for _, k in pairs(K) do
        if k.train == t.id then
            if k.aboard and k.lap2 == t.lap and k.to == st then
                k.arrived = true
                tell(k.src, ('This is %s, your stop.'):format(S[st].name))
            elseif not k.aboard and k.lap1 == t.lap and k.from == st then
                tell(k.src, ('Your train to %s is at the platform.'):format(S[k.to].name))
            end
        end
    end
end
function on.hold(t, st, stood)                             -- a little longer for those who are nearly there, or not yet off
    if stood > Config.Wait + Config.Linger then return false end
    for _, k in pairs(K) do
        if k.train == t.id then
            if k.aboard and k.arrived then return true end
            if not k.aboard and k.lap1 == t.lap and k.from == st then
                local p = k.src and where(k.src)
                if p and dist(p, S[st].stop) < 150.0 then return true end
            end
        end
    end
    return false
end
function on.leave(t, st)
    local gone = {}
    for id, k in pairs(K) do
        if k.train == t.id then
            if k.aboard and k.arrived then gone[#gone + 1] = id
            elseif not k.aboard and k.lap1 == t.lap and k.from == st then
                Plan.unbook(k)
                local p = k.src and where(k.src)
                local r = p and dist(p, S[st].stop) < 150.0 and Plan.trip(st, k.to)
                if r then Plan.book(k, r) end
                view(k)
                tell(k.src, r and ('The train left without you. The next one is here %s.'):format(minutes(r.board))
                    or 'You missed your train. The ticket is still good: show it to the clerk.')
            end
        end
    end
    for _, id in ipairs(gone) do
        tell(K[id].src, ('You stayed on past %s. For another place, buy a new ticket from the conductor.'):format(S[st].name))
        drop(id)
    end
end

---------------------------------------------------------------------------
-- the clock
---------------------------------------------------------------------------
math.randomseed(os.time())
Plan.start()
CreateThread(function()
    local was, tick = GetGameTimer(), 0
    while true do
        Wait(250)
        local now = GetGameTimer()
        local dt = math.min(2.0, (now - was) / 1000)
        was, tick = now, tick + 1
        local ok, err = pcall(Plan.step, dt, on)
        if not ok then print('[trains] ' .. tostring(err)); Wait(5000); was = GetGameTimer() end
        if tick % 4 == 0 and GetNumPlayerIndices() > 0 then
            local list = {}
            for i, t in ipairs(T) do
                local st, n, go = Plan.nextStop(t)
                list[i] = { t.way, Plan.lap(t, t.lap + 1).way, math.floor(t.s * 100) / 100, math.floor(t.v * 100) / 100, t.at or 0, math.ceil(t.wait),
                    st or 0, st and math.floor(Plan.eta(t, n, st) or 0) or 0, go and math.floor(go) or 0 }
            end
            TriggerClientEvent('sb_trains:where', -1, list)
        end
        if tick % 40 == 0 then
            for id, k in pairs(K) do
                local c = k.src and character(k.src)
                if not c or c.charIdentifier ~= id then K[id] = nil        -- playing somebody else now: the ticket waits in the store
                elseif k.train then view(k) end
            end
        end
    end
end)

local notes, noted = 0, {}
local KINDS = { made = true, failed = true, strayed = true, turned = true }
RegisterNetEvent('sb_trains:note', function(kind, a, b)    -- what a player's game made of the train, so that faults show up in this log
    local src = source
    if not KINDS[kind] or notes > 300 or (noted[src] or 0) > GetGameTimer() then return end
    noted[src], notes = GetGameTimer() + 1000, notes + 1
    print(('[trains] %s: %s %s %s'):format(src, kind, tostring(a):sub(1, 60):gsub('%c', ' '), (tostring(b):sub(1, 60):gsub('%c', ' '))))
end)

AddEventHandler('playerDropped', function()
    local src = source
    last[src], noted[src], riders[src] = nil, nil, nil
    for id, k in pairs(K) do
        if k.src == src then
            if k.arrived then drop(id) end
            K[id] = nil
        end
    end
end)

-- The timetable: where the trains are, where they will stop, and which train a ticket is for. No game calls in here, so it can be tested.
-- Every train counts its laps. laps[n] = { way, stop = { [station] = true } } is planned three laps ahead.
Plan = { trains = {}, tickets = {} }                       -- tickets by character: { to, from, train, lap1, lap2, aboard }

local T, K = Plan.trains, Plan.tickets
local rnd = math.random

local function stopAt(way, station)
    for _, x in ipairs(Rail.stops[way]) do if x.station == station then return x.s end end
end
Plan.stopAt = stopAt

local function lapOf(t, n)
    for i = t.lap, n do
        if not t.laps[i] then
            local l = { way = rnd() < Config.Rhodes and 'R' or 'V', stop = {} }
            for s = 1, #Config.Stations do l.stop[s] = rnd() < Config.StopOdds end
            t.laps[i] = l
        end
    end
    return t.laps[n]
end
Plan.lap = lapOf

local function left(t) return Rail.len[t.way] - t.s end
local function braking(v) return v * v / (2 * Config.Brake) end

function Plan.start()
    for i = 1, Config.Trains do
        local t = { id = i, lap = 1, laps = {}, v = 0.0, wait = 0 }
        T[i] = t
        t.way = lapOf(t, 1).way
        t.s = Rail.len[t.way] - 100.0 - (i - 1) * Rail.len[t.way] / Config.Trains
        lapOf(t, 4)
    end
end

-- does anybody's ticket need this train at this station in this lap?
local function needed(t, lap, station)
    for _, k in pairs(K) do
        if k.train == t.id and ((k.lap2 == lap and k.to == station) or (not k.aboard and k.lap1 == lap and k.from == station)) then return true end
    end
    return false
end
local function express(t, lap, s)                          -- somebody on board is going past here: no stops that nobody needs
    for _, k in pairs(K) do
        if k.train == t.id and k.aboard and (k.lap2 > lap or (k.lap2 == lap and (stopAt(lapOf(t, lap).way, k.to) or 0) > s)) then return true end
    end
    return false
end
local function stops(t, lap, x)
    if needed(t, lap, x.station) then return true end
    return lapOf(t, lap).stop[x.station] and not express(t, lap, x.s)
end
Plan.stops = stops

local function locked(t, lap)                              -- somebody counts on the way this lap goes
    if lap <= t.lap or (lap == t.lap + 1 and left(t) < 40.0) then return true end
    for _, k in pairs(K) do
        if k.train == t.id then
            for _, q in ipairs({ not k.aboard and { k.lap1, k.from } or false, { k.lap2, k.to } }) do
                if q and q[1] == lap and not (stopAt('V', q[2]) and stopAt('R', q[2])) then return true end
            end
        end
    end
    return false
end

-- can it still stop there?
local function ahead(t, lap, station)
    if lap > t.lap then return true end
    if t.at == station then return t.wait > 10 end
    local s = stopAt(t.way, station)
    return s and s > t.s + braking(t.v) + 40.0
end

-- the first lap from `lap` on in which the train comes by a station, changing the way of a later lap if nobody minds
local function reach(t, station, lap, after, ways)
    for n = lap, t.lap + 3 do
        local way = ways[n] or lapOf(t, n).way
        local s = stopAt(way, station)
        if not s and not ways[n] and not locked(t, n) then
            way = way == 'V' and 'R' or 'V'
            s = stopAt(way, station)
        end
        if s and ahead(t, n, station) and (n > lap or not after or s > after) then
            if way ~= lapOf(t, n).way then ways[n] = way end
            return n, s
        end
    end
end

local LOSS = Config.Speed / 2 * (1 / Config.Accel + 1 / Config.Brake)       -- seconds that braking and pulling away cost
function Plan.eta(t, lap, station, ways)                   -- seconds until the train stands there
    ways = ways or {}
    if t.at == station and lap == t.lap then return 0 end
    local sum = t.at and t.wait or 0
    for n = t.lap, lap do
        local way = ways[n] or lapOf(t, n).way
        local from, to = n == t.lap and t.s or 0, n == lap and stopAt(way, station) or Rail.len[way]
        if not to then return nil end
        sum = sum + (to - from) / Config.Speed
        for _, x in ipairs(Rail.stops[way]) do
            if x.s > from + 1 and x.s < to - 1 and stops(t, n, x) then sum = sum + Config.Wait + LOSS end
        end
    end
    return sum + LOSS / 2
end

-- the best train between two stations -> { train, lap1, lap2, ways, board, arrive }
function Plan.trip(from, to)
    if from == to then return end
    local best
    for _, t in ipairs(T) do
        local ways = {}
        local a, s = reach(t, from, t.lap, nil, ways)
        if a then
            ways[a] = ways[a] or lapOf(t, a).way           -- the way in is settled before looking for the way out
            local b = reach(t, to, a, s, ways)
            if b then
                local r = { train = t.id, lap1 = a, lap2 = b, ways = ways, board = Plan.eta(t, a, from, ways), arrive = Plan.eta(t, b, to, ways) }
                if not best or r.arrive < best.arrive then best = r end
            end
        end
    end
    return best
end
function Plan.rideTo(t, to)                                -- from on board
    local ways = {}
    local b = reach(t, to, t.lap, nil, ways)
    if b and not (t.at == to and b == t.lap) then return { train = t.id, lap2 = b, ways = ways, arrive = Plan.eta(t, b, to, ways) } end
    if b then                                              -- standing there right now: the round after this one
        b = reach(t, to, t.lap + 1, nil, ways)
        return b and { train = t.id, lap2 = b, ways = ways, arrive = Plan.eta(t, b, to, ways) }
    end
end
local function settle(r) for n, w in pairs(r.ways) do lapOf(T[r.train], n).way = w end end

function Plan.book(k, r)                                   -- ticket k takes trip r
    settle(r)
    k.train, k.lap1, k.lap2 = r.train, r.lap1, r.lap2
end
function Plan.unbook(k) k.train, k.lap1, k.lap2, k.aboard = nil, nil, nil, nil end

function Plan.board(k, t)                                  -- somebody with a ticket is on this train -> can it take them?
    local r = Plan.rideTo(t, k.to)
    if not r then return false end
    k.aboard = true
    settle(r)
    k.train, k.lap1, k.lap2 = t.id, nil, r.lap2
    return true
end

function Plan.nextStop(t)                                  -- -> station, lap, metres to go
    local d = -t.s
    for n = t.lap, t.lap + 3 do
        local way = lapOf(t, n).way
        for _, x in ipairs(Rail.stops[way]) do
            local go = d + x.s
            if go > -3.0 and not (n == t.lap and t.done == x.station) and (go > 3.0 or t.v < 3.0) and stops(t, n, x) then return x.station, n, math.max(0, go) end
        end
        d = d + Rail.len[way]
    end
end

function Plan.gap(t)                                       -- metres to the train in front, as far as it matters
    local my, best = left(t), math.huge
    for _, o in ipairs(T) do
        if o ~= t then
            local his = left(o)
            local g = my - his
            if g < 0 or (g == 0 and o.id > t.id) then g = my + o.s end        -- it is behind me, or already in the next lap
            best = math.min(best, g)
        end
    end
    return best
end

-- one step of time. on.arrive(t, station), on.leave(t, station), on.hold(t, station, seconds waited) -> wait longer?
function Plan.step(dt, on)
    for _, t in ipairs(T) do
        if t.at then
            t.wait, t.stood = t.wait - dt, t.stood + dt
            if t.wait <= 0 and not on.hold(t, t.at, t.stood) and Plan.gap(t) > Config.Gap then
                local was = t.at
                t.at, t.done, t.wait = nil, was, 0
                on.leave(t, was)
            elseif t.wait < 0 then t.wait = 0 end
        else
            local st, _, go = Plan.nextStop(t)
            local want = Config.Speed
            if st then want = math.min(want, math.sqrt(2 * Config.Brake * go)) end
            local gap = Plan.gap(t) - Config.Gap
            if gap < 400 then want = math.min(want, math.max(0, gap / 400 * Config.Speed)) end
            if want > t.v then t.v = math.min(want, t.v + Config.Accel * dt) else t.v = math.max(want, t.v - 2 * Config.Brake * dt) end
            if st and go < 1.0 then
                t.v, t.at, t.wait, t.stood = 0.0, st, Config.Wait, 0
                on.arrive(t, st)
            else
                if st and go < 20 then t.v = math.max(t.v, math.min(0.6, go)) end
                t.s = t.s + t.v * dt
                if t.done and math.abs((stopAt(t.way, t.done) or -99) - t.s) > 10 then t.done = nil end
                if t.s >= Rail.len[t.way] then
                    t.s = t.s - Rail.len[t.way]
                    t.laps[t.lap] = nil
                    t.lap = t.lap + 1
                    t.way = lapOf(t, t.lap).way
                    lapOf(t, t.lap + 3)
                end
            end
        end
    end
end

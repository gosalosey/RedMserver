-- Offline test of the trains: line, stops, spacing, timetable, tickets.   lua tools/test_trains.lua
local D = (arg[1] or 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_trains') .. '/'
function vector3(x, y, z) return { x = x, y = y, z = z } end
function vector4(x, y, z, w) return { x = x, y = y, z = z, w = w } end
for _, f in ipairs { 'config', 'shared/track', 'shared/rail', 'server/plan' } do dofile(D .. f .. '.lua') end
local n, bad = 0, 0
local function ok(c, m) n = n + 1; if not c then bad = bad + 1; if bad < 25 then print('FAIL ' .. m) end end end
local S = Config.Stations
for _, w in ipairs { 'V', 'R' } do
    local names = {}
    for _, x in ipairs(Rail.stops[w]) do names[#names + 1] = ('%s %.0f'):format(S[x.station].key, x.s) end
    print(w, math.floor(Rail.len[w]), table.concat(names, ', '))
    for s = 0, Rail.len[w], 97 do                          -- there and back again
        local x, y, z = Rail.where(w, s)
        local off, at = Rail.locate(w, 'V', s + 20, { x = x, y = y, z = z }, 400)
        ok(off < 0.1 and math.abs(at - s) < 0.5, ('locate %s %d -> %.2f %.1f'):format(w, s, off, at))
    end
end
ok(#Rail.stops.V == 10, 'V stops')
ok(#Rail.stops.R == 8, 'R stops ' .. #Rail.stops.R)
-- over the end of a lap
local x, y = Rail.where('R', 30)
local off, at = Rail.locate('V', 'R', Rail.len.V - 20, { x = x, y = y }, 400)
ok(off < .1 and math.abs(at - Rail.len.V - 30) < .5, 'next lap')
x, y = Rail.where('V', Rail.len.V - 30)
off, at = Rail.locate('R', 'V', 10, { x = x, y = y }, 400)
ok(off < .1 and math.abs(at + 30) < .5, 'last lap ' .. at)

local K, T = Plan.tickets, Plan.trains
local gapmin, served, done, misses, visits, late, fail, rides = 1e9, 0, 0, 0, {}, {}, 0, 0
local waits, trips = {}, {}
for seed = 1, 6 do
    math.randomseed(seed)
    for k in pairs(T) do T[k] = nil end
    for k in pairs(K) do K[k] = nil end
    Plan.start()
    local clock, id = 0, 0
    local on = {}
    function on.arrive(t, st)
        visits[st] = (visits[st] or 0) + 1
        local s = Plan.stopAt(t.way, st)
        ok(s and math.abs(s - t.s) < 3, 'stands at the station')
        for i, k in pairs(K) do
            if k.train == t.id then
                if k.aboard and k.lap2 == t.lap and k.to == st then
                    late[#late + 1] = clock - k.promised
                    rides = rides + clock - k.got
                    K[i] = nil
                    done = done + 1
                elseif not k.aboard and k.lap1 == t.lap and k.from == st then
                    if math.random() < .15 then k.miss = true
                    else
                        ok(Plan.board(k, t), 'board')
                        k.got = clock
                        k.promised = clock + (Plan.eta(t, k.lap2, k.to) or 1e9)
                        served = served + 1
                    end
                end
            end
        end
    end
    function on.hold() return false end
    function on.leave(t, st)
        for _, k in pairs(K) do
            if k.train == t.id and not k.aboard and k.lap1 == t.lap and k.from == st then
                k.miss = nil
                misses = misses + 1
                Plan.unbook(k)
                local r = Plan.trip(st, k.to)
                ok(r, 'another train')
                if r then Plan.book(k, r) end
            end
        end
    end
    local quiet = {}
    for step = 1, 4 * 3600 * 6 do
        clock = clock + .25
        Plan.step(.25, on)
        for _, t in ipairs(T) do
            for _, o in ipairs(T) do                       -- only where they share the rails: same way, or both past the merge
                local a, b = Rail.len[t.way] - t.s, Rail.len[o.way] - o.s
                if o ~= t and a >= b and (t.way == o.way or a < 11700) then gapmin = math.min(gapmin, a - b) end
                if o ~= t and a + o.s < 5000 then gapmin = math.min(gapmin, a + o.s) end
            end
            quiet[t.id] = (t.v == 0 and not t.at) and (quiet[t.id] or 0) + 1 or 0
            ok(quiet[t.id] < 4 * 400, 'stuck')
            ok(Plan.lap(t, t.lap).way == t.way, 'way changed under a train')
        end
        if step % 240 == 0 and seed % 2 == 0 or step % 1600 == 0 and seed % 2 == 1 then
            local a, b = math.random(#S), math.random(#S)
            if a ~= b then
                local r = Plan.trip(a, b)
                if not r then fail = fail + 1 else
                    ok(r.board and r.arrive and r.arrive > r.board and r.arrive < 5400, 'times')
                    id = id + 1
                    K[id] = { to = b, from = a, born = clock }
                    Plan.book(K[id], r)
                    waits[#waits + 1] = r.board
                    if S[a].key == 'valentine' and S[b].key == 'stdenis' then trips[#trips + 1] = r.arrive - r.board end
                end
            end
        end
    end
    local old = 0
    for _, k in pairs(K) do
        if clock - k.born > 7200 then
            old = old + 1
            if old == 1 then print('old', seed, S[k.from].key, S[k.to].key, k.train, k.lap1, k.lap2, T[k.train].lap, k.aboard) end
        end
    end
    ok(old == 0, old .. ' tickets forgotten in run ' .. seed)
end
table.sort(late); table.sort(waits); table.sort(trips)
print(('boarded %d, arrived %d, missed %d, refused %d, smallest gap %.0f, mean ride %.1f min'):format(served, done, misses, fail, gapmin, rides / done / 60))
print(('wait for the train: median %.1f min, longest %.1f; Valentine to Saint Denis median %.1f min'):format(waits[#waits // 2] / 60, waits[#waits] / 60, (trips[#trips // 2 + 1] or 0) / 60))
print(('arrival against the promise at boarding: median %.0f s, 5%% %.0f s, 95%% %.0f s'):format(late[#late // 2], late[#late // 20 + 1], late[#late * 19 // 20]))
for i, s in ipairs(S) do io.write(s.key, ' ', visits[i] or 0, '  ') end
print()
ok(gapmin > 300, 'gap ' .. gapmin)
ok(done > 200, 'enough rides')
print(bad == 0 and ('ALL %d CHECKS PASSED'):format(n) or ('%d of %d FAILED'):format(bad, n))
os.exit(bad == 0 and 0 or 1)

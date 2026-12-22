-- Odd jobs (server): picks the job, watches where the player really stands and for how long, and pays.
local Core = exports.vorp_core:GetCore()
local jobs, rest, earned = {}, {}, {}   -- src -> job; src -> time they may ask again; charid -> { hour, sum }

local function tell(src, msg) Core.NotifyRightTip(src, msg, 4500) end
local function character(src) local u = Core.getUser(src) return u and u.getUsedCharacter end
local function where(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    return GetEntityCoords(ped)
end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function close(a, b, r) return flat(a, b) < r and math.abs(a.z - b.z) < 6.0 end
local function now() return os.time() end
local collect

local function count(j) local n = 0 for _, m in ipairs(j.marks) do if m.done then n = n + 1 end end return n end
local function send(src)
    local j = jobs[src]
    local marks
    if j then
        marks = {}
        for k, m in ipairs(j.marks) do marks[k] = { x = m.x, y = m.y, z = m.z, done = m.done, placed = m.placed } end
    end
    TriggerClientEvent('sb_oddjobs:job', src, j and { label = j.label, verb = j.verb, scenario = j.scenario, giver = j.giver,
        done = count(j), need = Config.Spots, secs = Config.WorkSecs, marks = marks } or nil)
end
local function scatter(g)                                -- the chore spots: around the giver, apart from each other
    local list, tries = {}, 0
    while #list < Config.Spots and tries < 400 do
        tries = tries + 1
        local a, d = math.random() * math.pi * 2, Config.Near + math.random() * (Config.Far - Config.Near)
        local s = { x = g.at.x + math.cos(a) * d, y = g.at.y + math.sin(a) * d, z = g.at.z }
        local ok = true
        for _, o in ipairs(list) do if flat(s, o) < Config.Apart * 1.5 then ok = false break end end
        if ok then s.ox, s.oy = s.x, s.y table.insert(list, s) end
    end
    return list
end

RegisterNetEvent('sb_oddjobs:ask', function(i)
    local src = source
    local g = math.type(i) == 'integer' and Config.Givers[i]
    local p = where(src)
    if not g or not p or not close(p, g.at, Config.AskReach + 1.0) then return end
    if jobs[src] and count(jobs[src]) >= Config.Spots then return collect(src) end
    if jobs[src] then
        jobs[src] = nil
        tell(src, 'You told them you are done for now. No pay for half a job.')
        return send(src)
    end
    local c = character(src)
    if not c then return end
    if (rest[src] or 0) > now() then return tell(src, 'Nothing right now. Come back in a little while.') end
    local e = earned[c.charIdentifier]
    if e and e.hour == now() // 3600 and e.sum >= Config.HourCap then
        return tell(src, "That's enough work for this hour. Come back later.")
    end
    local list = Config.Jobs[g.kind]
    local pick = list[math.random(#list)]
    jobs[src] = { giver = i, label = pick.label, verb = pick.verb, scenario = pick.scenario, marks = scatter(g), began = nil }
    tell(src, g.name .. ': ' .. pick.label .. '. Work at the rings, then come back for your pay.')
    send(src)
end)

-- the game moves each spot onto walkable ground near where the server put it; only small moves are kept
RegisterNetEvent('sb_oddjobs:place', function(list)
    local src = source
    local j = jobs[src]
    if not j or type(list) ~= 'table' then return end
    local g = Config.Givers[j.giver]
    for k, m in ipairs(j.marks) do
        local s = list[k]
        if not m.placed and not m.done and type(s) == 'table' and type(s.x) == 'number' and type(s.y) == 'number' and type(s.z) == 'number'
            and s.x == s.x and s.y == s.y and s.z == s.z and flat(s, { x = m.ox, y = m.oy }) <= Config.Snap
            and math.abs(s.z - g.at.z) < 15 and flat(s, g.at) <= Config.Area then
            m.x, m.y, m.z, m.placed = s.x, s.y, s.z, true
        end
    end
    send(src)
end)

RegisterNetEvent('sb_oddjobs:begin', function()
    local src = source
    local j, p = jobs[src], where(src)
    if not j or not p then return end
    j.began = nil
    for k, m in ipairs(j.marks) do
        if not m.done and flat(p, m) < Config.Ring + .6 and (not m.placed or math.abs(p.z - m.z) < 3.0) then
            j.began = { at = p, t = GetGameTimer(), mark = k }
            return TriggerClientEvent('sb_oddjobs:work', src)
        end
    end
    tell(src, 'Stand in one of the rings to work.')
end)

RegisterNetEvent('sb_oddjobs:stop', function()
    local j = jobs[source]
    if j then j.began = nil end
end)

RegisterNetEvent('sb_oddjobs:done', function()
    local src = source
    local j, p = jobs[src], where(src)
    if not j or not j.began or not p then return end
    local b = j.began
    j.began = nil
    if GetGameTimer() - b.t < Config.WorkSecs * 1000 - 500 then return end
    if flat(p, b.at) > 2.0 then return end
    j.marks[b.mark].done = true
    local n = count(j)
    if n >= Config.Spots then tell(src, 'All done. Go back and get paid.')
    else tell(src, ('Done %d of %d.'):format(n, Config.Spots)) end
    send(src)
end)

function collect(src)
    local j, p = jobs[src], where(src)
    if not j or count(j) < Config.Spots or not p then return end
    local g = Config.Givers[j.giver]
    if not close(p, g.at, Config.AskReach + 1.0) then return end
    local c = character(src)
    if not c then return end
    jobs[src] = nil
    rest[src] = now() + Config.Rest
    local hour = now() // 3600
    local e = earned[c.charIdentifier]
    if not e or e.hour ~= hour then e = { hour = hour, sum = 0 } earned[c.charIdentifier] = e end
    local lo, hi = Config.Pay[1], Config.Pay[2]
    local pay = math.floor((lo + math.random() * (hi - lo)) * 100 + .5) / 100
    pay = math.min(pay, Config.HourCap - e.sum)
    if pay > 0 then
        e.sum = e.sum + pay
        c.addCurrency(0, pay)
        tell(src, ('Here you go, $%.2f. Thanks for the help.'):format(pay))
    end
    send(src)
end
RegisterNetEvent('sb_oddjobs:collect', function() collect(source) end)

AddEventHandler('playerDropped', function() jobs[source], rest[source] = nil, nil end)

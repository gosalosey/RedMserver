---------------------------------------------------------------------------
-- Career profile per character (Bridge cid = VORP charIdentifier / RSG citizenid), cached while online.
---------------------------------------------------------------------------
Prog = {}

local cache = {}       -- [cid] = profile
local P = Config.Progression

local function New(cid)
    return { cid = cid, xp = 0, level = 1, completed = 0, failed = 0, earned = 0, distance = 0, city_rep = {}, stats = {} }
end

-- profile of a player's current character (loads it once); nil = no character
function Prog.Get(src)
    local pl = Bridge.GetPlayer(src)
    if not pl or not pl.cid then return nil end
    local cid = tostring(pl.cid)
    local p = cache[cid]
    if p then return p, pl end
    p = DB.LoadPlayer(cid) or New(cid)
    p.cid = cid
    p.distance = tonumber(p.distance) or 0
    p.level = FD.LevelFromXp(p.xp or 0)
    cache[cid] = p
    return p, pl
end

function Prog.Save(p) DB.SavePlayer(p) end

function Prog.ByCid(cid) return cache[tostring(cid)] end

function Prog.Forget(cid) cache[cid] = nil end

-- adds xp, returns the new level and whether it went up
function Prog.AddXp(p, amount)
    amount = math.max(0, math.floor(amount))
    local before = p.level
    p.xp = p.xp + amount
    p.level = FD.LevelFromXp(p.xp)
    return p.level, p.level > before
end

function Prog.CityRep(p, loc) return tonumber(p.city_rep[loc]) or 0 end

function Prog.AddCityRep(p, loc, n)
    if not P.cityRep.enabled then return end
    p.city_rep[loc] = math.min(P.cityRep.max, Prog.CityRep(p, loc) + n)
end

function Prog.Stat(p, key, n)
    p.stats[key] = (tonumber(p.stats[key]) or 0) + (n or 1)
end

function Prog.StatMax(p, key, v)
    if v > (tonumber(p.stats[key]) or 0) then p.stats[key] = v end
end

-- what the client shows on the career page
function Prog.View(p)
    local cur, nxt = FD.XpForLevel(p.level), FD.XpForLevel(math.min(P.maxLevel, p.level + 1))
    local reps = {}
    for id in pairs(Config.Locations) do
        reps[#reps + 1] = { id = id, label = FD.LocationLabel(id), rep = Prog.CityRep(p, id), bonus = FD.CityRepBonus(Prog.CityRep(p, id)) }
    end
    table.sort(reps, function(a, b) return a.rep == b.rep and a.label < b.label or a.rep > b.rep end)
    return {
        level = p.level, maxLevel = P.maxLevel, title = FD.Title(p.level),
        xp = p.xp, xpLevel = p.xp - cur, xpNeed = math.max(1, nxt - cur), maxed = p.level >= P.maxLevel,
        completed = p.completed, failed = p.failed, earned = p.earned, distance = p.distance,
        levelBonus = FD.LevelBonus(p.level), repMax = P.cityRep.max, reps = reps,
        bestChain = tonumber(p.stats.best_chain) or 0, events = tonumber(p.stats.events) or 0,
        boat = tonumber(p.stats.boat) or 0, wagon = tonumber(p.stats.wagon) or 0,
    }
end

-- unlock list for the career page: { level, text, done }
function Prog.Unlocks(level)
    local list = {}
    for id, t in pairs(Config.Contracts.templates) do
        if (t.level or 1) > 1 then list[#list + 1] = { level = t.level, text = _L('unlock_contract', FD.TemplateLabel(id)) } end
    end
    for _, v in ipairs(Config.CompanyVehicles) do
        if (v.level or 1) > 1 then list[#list + 1] = { level = v.level, text = _L('unlock_vehicle', FD.VehicleLabel(v.id)) } end
    end
    for id, c in pairs(Config.Cargo) do
        if (c.level or 1) > 1 then list[#list + 1] = { level = c.level, text = _L('unlock_cargo', FD.CargoLabel(id)) } end
    end
    for _, e in ipairs({ 'ambush', 'suspicious' }) do
        local ev = Config.Events[e]
        if ev and ev.enabled and (ev.level or 1) > 1 then list[#list + 1] = { level = ev.level, text = _L('unlock_event_' .. e) } end
    end
    table.sort(list, function(a, b) return a.level == b.level and a.text < b.text or a.level < b.level end)
    for _, u in ipairs(list) do u.done = level >= u.level end
    return list
end

-- drop the cache of characters that are no longer online (character switch keeps it until here)
CreateThread(function()
    while true do
        Wait(10 * 60000)
        local online = {}
        for _, id in ipairs(GetPlayers()) do
            local pl = Bridge.GetPlayer(tonumber(id))
            if pl and pl.cid then online[tostring(pl.cid)] = true end
        end
        for cid in pairs(cache) do
            if not online[cid] then cache[cid] = nil end
        end
    end
end)

exports('GetProfile', function(src)
    local p = Prog.Get(src)
    return p and { level = p.level, xp = p.xp, completed = p.completed, failed = p.failed, earned = p.earned } or nil
end)

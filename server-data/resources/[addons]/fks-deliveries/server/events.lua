---------------------------------------------------------------------------
-- Random events. The server rolls, keeps the state and applies every consequence. The owner's client plays the
-- event out (peds, broken vehicle, dialog) and reports; each report is checked against the server state.
-- Nothing here touches other players: peds are created by the owner and deleted when the event ends.
---------------------------------------------------------------------------
Events = {}

local E = Config.Events
local cool = {}        -- [cid] = { any = os.time(), [kind] = os.time() } (until when)
local ORDER = { 'suspicious', 'ambush', 'breakdown', 'help', 'leak' }

local function Token() return ('e%x%06x'):format(os.time(), math.random(0, 0xFFFFFF)) end

local function Rand(r) return math.random(r[1], math.max(r[1], r[2])) end

local function Notify(src, msg, kind) Missions.Notify(src, msg, kind, 8000) end

-- share of the trip done, by time (server clock, the client has no say)
local function Progress(m, now)
    local expected = m.contract.distance / Config.Contracts.speed[m.transport]
    if expected <= 0 then return 1 end
    return (now - (m.transitAt or now)) / expected
end

local function Cool(cid)
    cool[cid] = cool[cid] or {}
    return cool[cid]
end

local function Eligible(m, kind, now, p)
    local c = E[kind]
    if not c or not c.enabled then return false end
    if c.transport and c.transport ~= m.transport then return false end
    if p and p.level < (c.level or 1) then return false end
    if Progress(m, now) < (c.minProgress or 0) then return false end
    if m.had and m.had[kind] then return false end
    if (Cool(m.cid)[kind] or 0) > now then return false end
    if kind == 'breakdown' and m.vehicle.owned and m.transport ~= 'wagon' then return false end
    return true
end

local function Chance(m, kind)
    local c = E[kind]
    local chance = c.chance or 0
    if kind == 'ambush' and m.suspicious then chance = chance * (E.suspicious.ambushChanceMult or 1) end
    if kind == 'breakdown' then
        local e = Missions.Veh(m)
        if e then
            local lost = math.max(0, 1000 - GetEntityHealth(e)) / 10   -- % of health lost
            chance = chance + lost * (c.damageBoost or 0)
        end
    end
    return chance
end

---------------------------------------------------------------------------
-- Start / end
---------------------------------------------------------------------------
local function Trigger(src, m, kind, now)
    local c = E[kind]
    local ev = { kind = kind, token = Token(), startedAt = now, state = 'active', netIds = {} }
    local data = { kind = kind, token = ev.token }

    if kind == 'ambush' then
        local veh = Missions.Veh(m)
        ev.origin = veh and GetEntityCoords(veh)
        data.count = math.min(8, Rand(c.count) + math.floor(m.contract.risk * 10 / math.max(1, c.riskExtra or 2)))
        data.models, data.weapons, data.accuracy = c.models, c.weapons, c.accuracy
        data.distance = c.spawnDistance
        data.escape = c.escapeDistance
    elseif kind == 'breakdown' then
        data.seconds = c.repairSeconds
    elseif kind == 'help' then
        ev.state = 'waiting'
        data.model = c.models[math.random(#c.models)]
        data.scenario = c.scenario
        data.distance = c.distance
    elseif kind == 'suspicious' then
        ev.state = 'offer'
        data.mult = c.rewardMult
    elseif kind == 'leak' then
        ev.lastDrain = now
        data.seconds = c.repairSeconds
    end

    m.event = ev
    m.events = (m.events or 0) + 1
    m.had = m.had or {}
    m.had[kind] = true
    local cd = Cool(m.cid)
    cd[kind] = now + (c.cooldown or 10) * 60
    cd.any = now + (E.globalCooldown or 0) * 60

    FD.Debug(('event %s -> %s'):format(kind, src))
    TriggerClientEvent('fks-deliveries:client:event', src, data)
    Missions.Update(src, m)
end

local function DeleteEntities(ev)
    for _, n in ipairs(ev.netIds or {}) do
        local e = Security.Entity(n)
        if e then DeleteEntity(e) end
    end
    ev.netIds = {}
end

local function LawAlert(src, m)
    local la = E.suspicious.lawAlert
    if not la or not la.enabled then return end
    local jobs = {}
    for _, j in ipairs(la.jobs or {}) do jobs[j] = true end
    local s = m.stops[m.stop]
    local town = s and FD.LocationLabel(s.loc) or '?'
    for _, id in ipairs(GetPlayers()) do
        local t = tonumber(id)
        if t ~= src then
            local pl = Bridge.GetPlayer(t)
            if pl and jobs[pl.job] then
                Bridge.Notify(t, { title = _L('law_alert_title'), description = _L('law_alert', town), type = 'warning', duration = 12000 })
            end
        end
    end
end

-- outcome of an event (already validated)
local function Resolve(src, m, outcome)
    local ev = m.event
    if not ev or ev.state == 'done' then return end
    local c = E[ev.kind]
    ev.state = 'done'
    local pl = Bridge.GetPlayer(src)
    local p = Prog.Get(src)

    if ev.kind == 'ambush' then
        if outcome == 'cleared' then
            local paid = Rewards.Pay(src, pl, c.clearBonus or 0, 'fks-deliveries ambush')
            Notify(src, _L('ambush_cleared', FD.Money(paid)), 'success')
        elseif outcome == 'escaped' then
            Notify(src, _L('ambush_escaped'), 'success')
        else
            Notify(src, _L('ambush_robbed', math.floor(c.lossIntegrity or 0)), 'error')
            Missions.Damage(src, m, c.lossIntegrity or 0, 'ambush')
        end
    elseif ev.kind == 'help' then
        if outcome == 'helped' then
            local paid = Rewards.Pay(src, pl, Rand(c.reward), 'fks-deliveries help')
            if p then Prog.AddXp(p, c.xp or 0) end
            Notify(src, _L('help_done', FD.Money(paid), c.xp or 0), 'success')
        end
    elseif ev.kind == 'suspicious' then
        if outcome == 'accepted' then
            m.suspicious = true
            m.contract.mult = c.rewardMult or 1.0
            if p then m.estimate = Rewards.Estimate(m.contract, p) end
            Notify(src, _L('suspicious_accepted', FD.Money(m.estimate or 0)), 'warning')
            LawAlert(src, m)
        end
    elseif ev.kind == 'breakdown' or ev.kind == 'leak' then
        if outcome == 'repaired' then Notify(src, _L('repaired'), 'success') end
    end

    if p then Prog.Stat(p, 'events') end
    -- ambush bodies / the helped NPC stay a moment so it does not look like they vanish
    local ids = ev.netIds
    ev.netIds = {}
    SetTimeout(20000, function() DeleteEntities({ netIds = ids }) end)
    if Missions.Get(src) == m then
        TriggerClientEvent('fks-deliveries:client:eventEnd', src, ev.token, outcome)
        Missions.Update(src, m)
    end
end

function Events.Cleanup(m)
    local ev = m.event
    if not ev then return end
    DeleteEntities(ev)
    if GetPlayerName(m.src) then TriggerClientEvent('fks-deliveries:client:eventEnd', m.src, ev.token, 'cleanup') end
    m.event = nil
end

---------------------------------------------------------------------------
-- Tick (called by missions.lua every second for every mission past `spawn`)
---------------------------------------------------------------------------
function Events.Tick(src, m, now)
    local ev = m.event
    if ev and ev.state ~= 'done' then
        if ev.kind == 'leak' and now - (ev.lastDrain or now) >= 60 then
            ev.lastDrain = now
            Missions.Damage(src, m, E.leak.drainPerMinute or 5, 'leak')
            return
        end
        -- breakdown / leak wait for the repair (the contract time keeps running)
        if ev.kind ~= 'breakdown' and ev.kind ~= 'leak' and now - ev.startedAt > (E.timeout or 240) then
            Resolve(src, m, 'timeout')
        end
        return
    end

    if not E.enabled or m.stage ~= 'transit' then return end
    if now - (m.lastRoll or m.transitAt or now) < (E.checkSeconds or 45) then return end
    m.lastRoll = now
    if (m.events or 0) >= (E.maxPerContract or 2) then return end
    if (Cool(m.cid).any or 0) > now then return end

    -- only on the road: the vehicle must be moving
    local e = Missions.Veh(m)
    if not e or #(GetEntityVelocity(e)) < 2.0 then return end

    local p = Prog.Get(src)
    for _, kind in ipairs(ORDER) do
        if Eligible(m, kind, now, p) and math.random() * 100 < Chance(m, kind) then
            Trigger(src, m, kind, now)
            return
        end
    end
end

---------------------------------------------------------------------------
-- Reports from the client
---------------------------------------------------------------------------
-- peds the client created for the event (deleted by the server at the end, even if the client is gone)
Security.Event('eventEntities', function(src, token, netIds)
    local m = Missions.Get(src)
    local ev = m and m.event
    if not ev or ev.token ~= token or type(netIds) ~= 'table' then return end
    for i = 1, math.min(#netIds, 8) do
        local n = tonumber(netIds[i])
        local e = n and Security.Entity(n)
        if e and GetEntityType(e) == 1 then ev.netIds[#ev.netIds + 1] = n end
    end
    if ev.kind == 'help' then ev.pedNet = ev.netIds[1] end
end, 300)

Security.Callback('eventResult', function(src, token, outcome)
    local m = Missions.Get(src)
    local ev = m and m.event
    if not ev or ev.token ~= token or ev.state == 'done' then return false end
    local now = os.time()

    if ev.kind == 'ambush' then
        if outcome == 'cleared' then
            if #ev.netIds == 0 or now - ev.startedAt < 8 then return false end
            for _, n in ipairs(ev.netIds) do
                local e = Security.Entity(n)
                if e and GetEntityHealth(e) > 0 then return false end
            end
        elseif outcome == 'escaped' then
            local veh = Missions.Veh(m)
            if not veh or not ev.origin or #(GetEntityCoords(veh) - ev.origin) < (E.ambush.escapeDistance or 200) * 0.8 then return false end
        elseif outcome ~= 'robbed' then
            return false
        end
    elseif ev.kind == 'help' then
        if outcome ~= 'ignored' then return false end
    elseif ev.kind == 'suspicious' then
        if ev.state ~= 'offer' or (outcome ~= 'accepted' and outcome ~= 'declined') then return false end
    else
        return false
    end
    Resolve(src, m, outcome)
    return true
end, 300)

---------------------------------------------------------------------------
-- Work kinds used by the events (missions.lua workBegin / workFinish)
---------------------------------------------------------------------------
local Pre, Apply = Missions.Pre, Missions.Apply

function Pre.repair(src, m)
    local ev = m.event
    if not ev or ev.state ~= 'active' or (ev.kind ~= 'breakdown' and ev.kind ~= 'leak') then return false, _L('nothing_to_repair') end
    local veh, pos = Missions.Veh(m), Security.PedPos(src)
    if not veh or not pos or #(pos - GetEntityCoords(veh)) > 8.0 then return false, _L('go_vehicle') end
    return true, E[ev.kind].repairSeconds or 10
end

function Apply.repair(src, m)
    -- the wagon lost a wheel: the client brings a new one in its place (missions.lua vehicleReplaced)
    if m.event.kind == 'breakdown' and E.breakdown.breakWheel and not m.vehicle.owned then
        m.swap = { old = m.netId, expires = os.time() + 30 }
    end
    Resolve(src, m, 'repaired')
    return true
end

function Pre.help(src, m)
    local ev = m.event
    if not ev or ev.kind ~= 'help' or ev.state ~= 'waiting' then return false, _L('error') end
    local ped, pos = Security.Entity(ev.pedNet), Security.PedPos(src)
    if not ped or not pos or #(pos - GetEntityCoords(ped)) > 5.0 then return false, _L('too_far') end
    return true, E.help.seconds or 8
end

function Apply.help(src, m)
    Resolve(src, m, 'helped')
    return true
end

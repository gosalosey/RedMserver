---------------------------------------------------------------------------
-- Missions: the state machine of every delivery. The server owns the state, the time, the integrity and the
-- money; the client reports what it sees (vehicle created, impacts, work done) and every report is checked.
--
--   spawn -> load -> transit (stop 1..n) -> completed      any state -> failed
---------------------------------------------------------------------------
Missions = {}

local MC = Config.Missions
local VR = Config.VehicleReturn
local active = {}      -- [src] = mission
local held = {}        -- [src] = vehicle kept after a delivery { netId, vehicle, deposit, expires, owned }
local offers = {}      -- [src] = chained offer { token, contract, expires }
local finished = {}    -- [missionId] = true (ids are never reused)

Missions.active = active

local function Notify(src, msg, kind, duration)
    Bridge.Notify(src, { title = _L('title'), description = msg, type = kind or 'inform', duration = duration })
end
Missions.Notify = Notify

local function NewMissionId()
    local id
    repeat id = ('m%x%06x'):format(os.time(), math.random(0, 0xFFFFFF)) until not finished[id]
    return id
end

local function Veh(m) return m and Security.Entity(m.netId) end
Missions.Veh = Veh

local function Dist(a, b) return #(vector3(a.x, a.y, a.z) - vector3(b.x, b.y, b.z)) end

local function NpcPos(co) return vector3(co.npc.coords.x, co.npc.coords.y, co.npc.coords.z) end

local function NearCompany(src, co)
    local pos = Security.PedPos(src)
    return pos ~= nil and Dist(pos, NpcPos(co)) <= (co.distance or 2.5) + 4.0
end

local function Remaining(m)
    local n = 0
    for _, s in ipairs(m.stops) do if not s.done then n = n + s.qty end end
    return n
end

---------------------------------------------------------------------------
-- What the client gets
---------------------------------------------------------------------------
local function EventView(m)
    local e = m.event
    if not e or e.state == 'done' then return nil end
    return { kind = e.kind, token = e.token, state = e.state }
end

-- boats: spot on the pier where the player stands to load (company boatLoad, or the origin town pier on a
-- chained contract). nil = load next to the boat
local function LoadPier(m)
    if m.transport ~= 'boat' then return nil end
    local co = m.company and FD.Company(m.company)
    if co and co.boatLoad then return co.boatLoad end
    local l = Config.Locations[m.origin]
    return l and l.pier
end

function Missions.Payload(m)
    local stops = {}
    for i, s in ipairs(m.stops) do stops[i] = { loc = s.loc, qty = s.qty, done = s.done } end
    return {
        id = m.id, label = FD.TemplateLabel(m.contract.template), transport = m.transport,
        cargo = m.cargo, cargoLabel = FD.CargoLabel(m.cargo), qty = m.qty, remaining = Remaining(m),
        stops = stops, stop = m.stop, stage = m.stage, integrity = m.integrity,
        seconds = math.max(0, m.deadline - os.time()), netId = m.netId, loadPoint = m.loadPoint, loadPier = LoadPier(m),
        vehicleLabel = m.vehicle.label, owned = m.vehicle.owned, spawn = m.spawn, event = EventView(m),
        perishable = FD.Perishable(m.cargo), reward = m.estimate,
    }
end

local function Send(src, m)
    TriggerClientEvent('fks-deliveries:client:mission', src, Missions.Payload(m))
end
Missions.Send = Send

-- small update (integrity, stage, stop...): the client merges it
function Missions.Update(src, m, fields)
    fields = fields or {}
    fields.integrity = m.integrity
    fields.seconds = math.max(0, m.deadline - os.time())
    fields.event = EventView(m)
    TriggerClientEvent('fks-deliveries:client:update', src, fields)
end

---------------------------------------------------------------------------
-- Vehicles
---------------------------------------------------------------------------
local function DeleteVeh(netId)
    local e = Security.Entity(netId)
    if e then DeleteEntity(e) end
end

local function Refund(src, amount, why)
    if not amount or amount <= 0 or not GetPlayerName(src) then return end
    local pl = Bridge.GetPlayer(src)
    if pl then
        pl.add('cash', amount, 'fks-deliveries deposit')
        if why then Notify(src, _L(why, FD.Money(amount)), 'success') end
    end
end

-- releases the mission vehicle when a mission ends without a chain / hold
local function ReleaseVehicle(src, m, refund)
    if not m.netId then
        if refund then Refund(src, m.deposit) end
        return
    end
    if m.vehicle.owned then
        local e = Veh(m)
        if e then Entity(e).state:set('fksDelivery', nil, true) end
        return
    end
    DeleteVeh(m.netId)
    if refund then Refund(src, m.deposit, 'deposit_back') end
end

local function GangBusy(src)
    if not (MC.blockDuringGangContract and Config.Integrations.fksGangs) then return false end
    if GetResourceState('fks-gangs') ~= 'started' then return false end
    local ok, r = pcall(function() return exports['fks-gangs']:GetActiveMission(src) end)
    return ok and r ~= nil
end

-- vehicle choices for a contract (the accept dialog)
local function VehicleOptions(src, c, p, co)
    local opts = {}
    local h = held[src]
    if h and h.vehicle.transport == c.transport and FD.ClassCarries(h.vehicle.class, c.cargo) and h.vehicle.capacity >= c.weight then
        opts[#opts + 1] = { value = 'held', label = _L('vehicle_current', h.vehicle.label) }
    end
    for _, v in ipairs(Config.CompanyVehicles) do
        if FD.ClassTransport(v.class) == c.transport and FD.ClassCarries(v.class, c.cargo) and v.capacity >= c.weight
            and p.level >= (v.level or 1) and (c.transport ~= 'boat' or co.boatSpawn) then
            local dep = (v.deposit or 0) > 0 and _L('deposit_short', FD.Money(v.deposit)) or _L('free')
            opts[#opts + 1] = { value = 'v:' .. v.id, label = ('%s · %d · %s'):format(FD.VehicleLabel(v.id), v.capacity, dep) }
        end
    end
    if c.transport == 'wagon' and Contracts.OwnedOn() then
        opts[#opts + 1] = { value = 'owned', label = _L('vehicle_owned') }
    end
    return opts
end

---------------------------------------------------------------------------
-- New mission
---------------------------------------------------------------------------
local function NewMission(src, p, c, vehicle, netId, deposit, company)
    local stops = {}
    for i, s in ipairs(c.stops) do stops[i] = { loc = s.loc, qty = s.qty, done = false, paid = 0 } end
    local now = os.time()
    local m = {
        id = NewMissionId(), src = src, cid = p.cid, contract = c, transport = c.transport, origin = c.origin,
        cargo = c.cargo, qty = c.qty, stops = stops, stop = 1, stage = netId and 'load' or 'spawn',
        integrity = 100.0, vehicle = vehicle, netId = netId, deposit = deposit or 0,
        startedAt = now, deadline = now + c.seconds, chain = c.chain or 0, company = company,
        paid = 0, events = 0, estimate = Rewards.Estimate(c, p),
    }
    return m
end

local function Start(src, m)
    active[src] = m
    local e = Veh(m)
    if e then
        m.loadPoint = GetEntityCoords(e)
        m.lastHealth = GetEntityHealth(e)
        Entity(e).state:set('fksDelivery', src, true)
    end
    Send(src, m)
    TriggerEvent('fks-deliveries:started', src, m.id, m.contract.template)
end

---------------------------------------------------------------------------
-- End
---------------------------------------------------------------------------
local FAIL_NO_STAT = { admin = true, restart = true }

function Missions.Fail(src, reason)
    local m = active[src]
    if not m then return end
    active[src] = nil
    finished[m.id] = true
    Events.Cleanup(m)

    local quiet = reason == 'disconnect' or reason == 'restart'
    ReleaseVehicle(src, m, VR.depositOnFail or quiet or reason == 'admin')

    -- physical cargo still on the player
    if Config.Physical.enabled and m.loaded and GetPlayerName(src) then
        local item = Config.Cargo[m.cargo].item
        if item then
            local n = math.min(Remaining(m), Bridge.ItemCount(src, item))
            if n > 0 then Bridge.RemoveItem(src, item, n) end
        end
    end

    local count = not FAIL_NO_STAT[reason] and (reason ~= 'disconnect' or MC.disconnectCountsAsFail)
    if count then
        -- by cid: the player may have left already (the cached profile stays until the cleanup)
        local p = Prog.ByCid(m.cid)
        if p then
            p.failed = p.failed + 1
            Prog.Save(p)
        else
            CreateThread(function()
                local row = DB.LoadPlayer(m.cid)
                if row then row.failed = row.failed + 1 DB.SavePlayer(row) end
            end)
        end
    end

    if GetPlayerName(src) then
        TriggerClientEvent('fks-deliveries:client:end', src, { ok = false, reason = reason })
        Notify(src, _L('fail_' .. reason), 'error', 8000)
    end
    TriggerEvent('fks-deliveries:failed', src, m.id, reason)
end

local function Offer(src, m, p)
    local c = Contracts.Chain(m, p)
    if not c then return end
    local o = { token = ('%x%x'):format(os.time(), math.random(0, 0xFFFFFF)), contract = c, expires = os.time() + Config.Contracts.chain.offerSeconds }
    offers[src] = o
    local view = Contracts.View(c, p)
    TriggerClientEvent('fks-deliveries:client:offer', src, { token = o.token, contract = view, seconds = Config.Contracts.chain.offerSeconds })
end

local function Complete(src)
    local m = active[src]
    if not m then return end
    local p, pl = Prog.Get(src)
    if not p then return Missions.Fail(src, 'disconnect') end

    -- plausibility: no route can be done faster than this
    local straight, at = 0, FD.Point(m.origin, m.transport)
    for _, s in ipairs(m.stops) do
        local pt = FD.Point(s.loc, m.transport)
        straight = straight + #(pt - at)
        at = pt
    end
    local minTime = straight / (Config.Security.maxSpeed[m.transport] or 22.0)
    local took = os.time() - (m.transitAt or m.startedAt)
    if took < minTime then
        Security.Flag(src, 'too_fast', { mission = m.id, took = took, min = math.floor(minTime) })
        return Missions.Fail(src, 'invalid')
    end

    active[src] = nil
    finished[m.id] = true
    Events.Cleanup(m)

    local mult = Rewards.IntegrityMult(m.integrity)
    local total = Rewards.Estimate(m.contract, p) * mult
    local paid = Rewards.Pay(src, pl, math.max(0, total - m.paid), 'fks-deliveries contract')
    local earned = m.paid + paid

    local X = Config.Progression.xp
    local km = m.contract.distance / 1000
    local xp = X.base + km * X.perKm + (#m.stops - 1) * X.perStop + (m.integrity / 100) * X.integrity + (m.chain or 0) * X.chain
    xp = math.min(X.maxPerContract, xp)
    local level, up = Prog.AddXp(p, xp)

    p.completed = p.completed + 1
    p.earned = p.earned + earned
    p.distance = p.distance + m.contract.distance
    Prog.Stat(p, m.transport)
    Prog.StatMax(p, 'best_chain', m.chain or 0)
    Prog.Save(p)

    -- the vehicle stays with the player for a while (chain / return)
    local veh = m.netId and Veh(m)
    if veh then
        Entity(veh).state:set('fksDelivery', nil, true)   -- free again (Start marks it on the next contract)
        local h = { netId = m.netId, vehicle = m.vehicle, deposit = m.deposit, owned = m.vehicle.owned }
        if m.vehicle.owned then
            h.expires = os.time() + Config.Contracts.chain.offerSeconds + 30
        elseif VR.mode == 'company' then
            h.expires = os.time() + VR.returnMinutes * 60
        else
            Refund(src, m.deposit, 'deposit_back')
            h.deposit = 0
            h.expires = os.time() + math.max(Config.Contracts.chain.offerSeconds + 30, (VR.autoMinutes or 2) * 60)
        end
        held[src] = h
    end

    TriggerClientEvent('fks-deliveries:client:end', src, {
        ok = true, paid = earned, xp = math.floor(xp), level = level, levelUp = up, title = FD.Title(level),
        integrity = math.floor(m.integrity), held = held[src] ~= nil and not m.vehicle.owned and VR.mode == 'company',
        returnMinutes = VR.returnMinutes,
    })
    Notify(src, _L('done', FD.Money(earned), math.floor(xp)), 'success', 8000)
    if up then Notify(src, _L('level_up', level, FD.Title(level)), 'success', 10000) end
    TriggerEvent('fks-deliveries:completed', src, { id = m.id, template = m.contract.template, paid = earned, xp = xp, integrity = m.integrity })

    Offer(src, m, p)
end

-- integrity loss from any source (hits, decay, events)
function Missions.Damage(src, m, amount, why)
    if amount <= 0 or active[src] ~= m then return end
    local before = math.floor(m.integrity)
    m.integrity = math.max(0, m.integrity - amount)
    FD.Debug(('damage %s %.1f (%s) -> %.1f'):format(src, amount, why or '?', m.integrity))
    if m.integrity <= Config.Integrity.failAt then
        return Missions.Fail(src, 'cargo_destroyed')
    end
    if math.floor(m.integrity) ~= before then Missions.Update(src, m) end
end

---------------------------------------------------------------------------
-- Company menu
---------------------------------------------------------------------------
Security.Callback('open', function(src, companyId)
    local co = FD.Company(companyId)
    if not co or co.enabled == false then return false, _L('error') end
    if not NearCompany(src, co) then return false, _L('too_far') end
    local p = Prog.Get(src)
    if not p then return false, _L('no_character') end

    local list, refreshIn = Contracts.Board(companyId)
    local contracts = {}
    for _, c in ipairs(list) do
        local v = Contracts.View(c, p)
        v.vehicles = VehicleOptions(src, c, p, co)
        contracts[#contracts + 1] = v
    end
    table.sort(contracts, function(a, b)
        if a.locked ~= b.locked then return not a.locked end
        return a.reward > b.reward
    end)

    local m = active[src]
    local h = held[src]
    local canReturn = h and not h.owned and VR.mode == 'company' and co.transports[h.vehicle.transport] == true
    return true, {
        company = { id = co.id, label = co.label, location = co.location, town = FD.LocationLabel(co.location) },
        profile = Prog.View(p), unlocks = Prog.Unlocks(p.level),
        contracts = contracts, refreshIn = refreshIn,
        market = Market.Town(co.location), top = Market.Top(co.location, 6), marketOn = Config.Market.enabled,
        active = m and { label = FD.TemplateLabel(m.contract.template), cargo = FD.CargoLabel(m.cargo), integrity = math.floor(m.integrity),
            seconds = math.max(0, m.deadline - os.time()), stop = m.stop, stops = #m.stops,
            next = m.stops[m.stop] and FD.LocationLabel(m.stops[m.stop].loc) } or nil,
        held = h and not h.owned and { label = h.vehicle.label, deposit = h.deposit, seconds = math.max(0, h.expires - os.time()), canReturn = canReturn } or nil,
    }
end)

---------------------------------------------------------------------------
-- Accept a contract from a company board
--   choice = 'v:<vehicle id>' (company vehicle) | 'held' (the vehicle kept from the last delivery) | 'owned' (fks-stables)
---------------------------------------------------------------------------
Security.Callback('accept', function(src, companyId, contractId, choice, ownedNetId)
    local co = FD.Company(companyId)
    if not co or co.enabled == false or type(contractId) ~= 'string' or type(choice) ~= 'string' then return false, _L('error') end
    if active[src] then return false, _L('busy') end
    if not NearCompany(src, co) then return false, _L('too_far') end
    if GangBusy(src) then return false, _L('gang_busy') end
    local p, pl = Prog.Get(src)
    if not p then return false, _L('no_character') end

    local c = Contracts.Find(companyId, contractId)
    if not c then return false, _L('contract_gone') end
    if p.level < c.level then return false, _L('locked_level', c.level) end

    local npc = NpcPos(co)
    local vehicle, netId, deposit

    if choice == 'held' then
        local h = held[src]
        local e = h and Security.Entity(h.netId)
        if not e then held[src] = nil return false, _L('vehicle_gone') end
        if h.vehicle.transport ~= c.transport or not FD.ClassCarries(h.vehicle.class, c.cargo) or h.vehicle.capacity < c.weight then
            return false, _L('vehicle_unfit')
        end
        if Dist(GetEntityCoords(e), npc) > VR.returnRadius + 40.0 then return false, _L('vehicle_far') end
        vehicle, netId, deposit = h.vehicle, h.netId, h.deposit
        held[src] = nil

    elseif choice == 'owned' then
        if c.transport ~= 'wagon' or not Contracts.OwnedOn() then return false, _L('error') end
        local e = Security.Entity(ownedNetId)
        if not e or Entity(e).state.fksOwner ~= src or not Entity(e).state.fksWagon then return false, _L('owned_none') end
        local model, meta, metaModel = GetEntityModel(e), nil, nil
        for name, w in pairs(Config.OwnedWagons.models) do
            if (joaat(name) & 0xFFFFFFFF) == (model & 0xFFFFFFFF) then meta, metaModel = w, name break end
        end
        if not meta then return false, _L('owned_unknown') end
        if not FD.ClassCarries(meta.class, c.cargo) or meta.capacity < c.weight then return false, _L('vehicle_unfit') end
        if Dist(GetEntityCoords(e), npc) > VR.returnRadius + 40.0 then return false, _L('vehicle_far') end
        if GetEntityHealth(e) <= 0 then return false, _L('vehicle_gone') end
        if Entity(e).state.fksDelivery then return false, _L('vehicle_busy') end
        vehicle = { id = 'owned', model = metaModel, class = meta.class, capacity = meta.capacity, transport = 'wagon', owned = true, label = _L('vehicle_owned') }
        netId, deposit = ownedNetId, 0

    else
        local v = FD.Vehicle(choice:match('^v:(.+)$') or '')
        if not v then return false, _L('error') end
        if FD.ClassTransport(v.class) ~= c.transport or not FD.ClassCarries(v.class, c.cargo) or v.capacity < c.weight then return false, _L('vehicle_unfit') end
        if p.level < (v.level or 1) then return false, _L('locked_level', v.level) end
        if c.transport == 'boat' and not co.boatSpawn then return false, _L('no_port') end
        if (v.deposit or 0) > 0 and not pl.remove('cash', v.deposit, 'fks-deliveries deposit') then
            return false, _L('no_money', FD.Money(v.deposit))
        end
        vehicle = { id = v.id, model = v.model, class = v.class, capacity = v.capacity, transport = c.transport, owned = false, label = FD.VehicleLabel(v.id) }
        deposit = v.deposit or 0
    end

    Contracts.Take(companyId, contractId)
    local m = NewMission(src, p, c, vehicle, netId, deposit, companyId)
    if not netId then
        local at = c.transport == 'boat' and co.boatSpawn or co.vehicleSpawn
        m.spawnPoint = at and vector3(at.x, at.y, at.z) or npc
        m.spawn = { model = vehicle.model, boat = c.transport == 'boat', coords = at, near = co.npc.coords }
    end
    Start(src, m)
    return true
end)

---------------------------------------------------------------------------
-- The client created the company vehicle
---------------------------------------------------------------------------
Security.Event('vehicleSpawned', function(src, netId)
    local m = active[src]
    if not m or m.stage ~= 'spawn' or m.spawning or type(netId) ~= 'number' then return end
    m.spawning = true

    local e
    for _ = 1, 50 do
        e = Security.Entity(netId)
        if e then break end
        Wait(100)
    end
    m.spawning = nil
    if active[src] ~= m then if e then DeleteEntity(e) end return end

    local ok = e and (GetEntityModel(e) & 0xFFFFFFFF) == (joaat(m.vehicle.model) & 0xFFFFFFFF) and Dist(GetEntityCoords(e), m.spawnPoint) <= 120.0
    if not ok then
        if e then DeleteEntity(e) end
        Security.Flag(src, 'bad_vehicle', { mission = m.id })
        return Missions.Fail(src, 'spawn')
    end
    m.netId = netId
    m.stage = 'load'
    m.spawn = nil
    m.loadPoint = GetEntityCoords(e)
    m.lastHealth = GetEntityHealth(e)
    Entity(e).state:set('fksDelivery', src, true)
    Send(src, m)
end)

-- after a repaired breakdown the client swaps the wagon without a wheel for a new one (same model, same spot)
Security.Event('vehicleReplaced', function(src, netId)
    local m = active[src]
    local s = m and m.swap
    if not s or os.time() > s.expires or type(netId) ~= 'number' then return end
    m.swap = nil

    local e
    for _ = 1, 50 do
        e = Security.Entity(netId)
        if e then break end
        Wait(100)
    end
    if active[src] ~= m then if e then DeleteEntity(e) end return end

    local old = Security.Entity(s.old)
    local ok = e and old and m.netId == s.old and (GetEntityModel(e) & 0xFFFFFFFF) == (joaat(m.vehicle.model) & 0xFFFFFFFF)
        and Dist(GetEntityCoords(e), GetEntityCoords(old)) <= 15.0
    if not ok then
        if e then DeleteEntity(e) end
        if e and old then Security.Flag(src, 'bad_vehicle', { mission = m.id, swap = true }) end
        return Missions.Update(src, m, { netId = m.netId })
    end
    m.netId = netId
    m.lastHealth = GetEntityHealth(e)
    m.lastPos, m.lastPosAt = GetEntityCoords(e), GetGameTimer()
    Entity(e).state:set('fksDelivery', src, true)
    DeleteEntity(old)
    Missions.Update(src, m, { netId = netId })
end)

---------------------------------------------------------------------------
-- Work: load / unload / repair / help. begin -> client progress bar -> finish (time checked here)
---------------------------------------------------------------------------
local Pre, Apply = {}, {}

local function PlayerNearVeh(src, m, maxd)
    local e, pos = Veh(m), Security.PedPos(src)
    if not e or not pos then return false end
    return Dist(pos, GetEntityCoords(e)) <= maxd, e
end

-- boats with a pier: the player stands on the pier and the boat must be moored next to it
local function OnPier(src, m, pier)
    local e, pos = Veh(m), Security.PedPos(src)
    if not e or not pos then return false end
    if Dist(pos, pier) > MC.pierRadius then return false, _L('go_pier') end
    if Dist(GetEntityCoords(e), pier) > MC.pierBoatDistance then return false, _L('boat_far_pier') end
    return true, e
end

function Pre.load(src, m)
    if m.stage ~= 'load' then return false, _L('error') end
    local e
    local pier = LoadPier(m)
    if pier then
        local ok, r = OnPier(src, m, pier)
        if not ok then return false, r or _L('go_vehicle') end
        e = r
    else
        local near
        near, e = PlayerNearVeh(src, m, MC.workDistance)
        if not near then return false, _L('go_vehicle') end
    end
    if Dist(GetEntityCoords(e), m.loadPoint) > MC.loadRadius then return false, _L('vehicle_moved') end
    if Config.Physical.enabled then
        local item = Config.Cargo[m.cargo].item
        if item and not Bridge.CanCarry(src, item, m.qty) then return false, _L('cant_carry') end
    end
    return true, MC.loadSeconds
end

function Apply.load(src, m)
    if Config.Physical.enabled then
        local item = Config.Cargo[m.cargo].item
        if item and Bridge.AddItem(src, item, m.qty) then m.loaded = true end
    end
    local e = Veh(m)
    m.stage = 'transit'
    m.transitAt = os.time()
    m.lastPos, m.lastPosAt = GetEntityCoords(e), GetGameTimer()
    Missions.Update(src, m, { stage = 'transit', stop = m.stop })
    return true
end

function Pre.unload(src, m)
    if m.stage ~= 'transit' then return false, _L('error') end
    local s = m.stops[m.stop]
    if not s or s.done then return false, _L('error') end
    if m.event and m.event.kind == 'ambush' and m.event.state ~= 'done' then return false, _L('cant_now') end
    local e
    local pier = m.transport == 'boat' and Config.Locations[s.loc].pier
    if pier then
        local ok, r = OnPier(src, m, pier)
        if not ok then return false, r or _L('go_vehicle') end
        e = r
    else
        local near
        near, e = PlayerNearVeh(src, m, MC.workDistance)
        if not near then return false, _L('go_vehicle') end
    end
    local pt = FD.Point(s.loc, m.transport)
    if Dist(GetEntityCoords(e), pt) > FD.PointRadius(s.loc, m.transport) + 6.0 then return false, _L('not_at_stop') end
    if Config.Physical.enabled then
        local item = Config.Cargo[m.cargo].item
        if item and Bridge.ItemCount(src, item) < s.qty then return false, _L('need_items', s.qty, Bridge.ItemLabel(item)) end
    end
    return true, MC.unloadSeconds
end

function Apply.unload(src, m)
    local s = m.stops[m.stop]
    if Config.Physical.enabled then
        local item = Config.Cargo[m.cargo].item
        if item and not Bridge.RemoveItem(src, item, s.qty) then return false, _L('need_items', s.qty, Bridge.ItemLabel(item)) end
    end
    s.done = true
    Market.Delivered(s.loc, m.cargo, s.qty)
    local p, pl = Prog.Get(src)
    if p then Prog.AddCityRep(p, s.loc, Config.Progression.cityRep.perStop) end

    if m.stop >= #m.stops then
        Complete(src)
        return true
    end

    local R = Config.Contracts.reward
    if R.partial and p then
        local share = Rewards.Estimate(m.contract, p) * (s.qty / m.qty) * R.partialShare * Rewards.IntegrityMult(m.integrity)
        local paid = Rewards.Pay(src, pl, share, 'fks-deliveries stop')
        s.paid = paid
        m.paid = m.paid + paid
        if paid > 0 then Notify(src, _L('stop_paid', FD.LocationLabel(s.loc), FD.Money(paid)), 'success') end
    else
        Notify(src, _L('stop_done', FD.LocationLabel(s.loc)), 'success')
    end
    m.stop = m.stop + 1
    Missions.Update(src, m, { stop = m.stop, remaining = Remaining(m), stops = (function()
        local list = {}
        for i, x in ipairs(m.stops) do list[i] = { loc = x.loc, qty = x.qty, done = x.done } end
        return list
    end)() })
    return true
end

-- events.lua adds Pre.repair / Pre.help / Apply.repair / Apply.help
Missions.Pre, Missions.Apply = Pre, Apply

Security.Callback('workBegin', function(src, kind)
    local m = active[src]
    if not m or not Pre[kind] then return false, _L('error') end
    local ok, sec = Pre[kind](src, m)
    if not ok then return false, sec end
    m.work = { kind = kind, at = GetGameTimer(), need = sec * 1000 }
    return true, sec
end)

Security.Callback('workFinish', function(src, kind)
    local m = active[src]
    if not m or not m.work or m.work.kind ~= kind then return false, _L('error') end
    local w = m.work
    m.work = nil
    if GetGameTimer() - w.at < w.need - 1500 then
        Security.Flag(src, 'work_too_fast', { kind = kind, ms = GetGameTimer() - w.at })
        return false, _L('error')
    end
    local ok, err = Pre[kind](src, m)
    if not ok then return false, err end
    return Apply[kind](src, m)
end, 300)

Security.Callback('workCancel', function(src)
    local m = active[src]
    if m then m.work = nil end
    return true
end, 100)

---------------------------------------------------------------------------
-- Impacts reported by the client (it has the physics; the server limits what they can cost)
--   kind = 'hit' (value = speed lost, m/s) | 'rollover'
---------------------------------------------------------------------------
Security.Event('impact', function(src, kind, value)
    local m = active[src]
    if not m or m.stage ~= 'transit' then return end
    local I = Config.Integrity
    local near, e = PlayerNearVeh(src, m, 15.0)
    if not near then return end

    local now = GetGameTimer()
    if now - (m.lastHit or 0) < I.hitCooldown * 1000 then return end

    local dmg
    if kind == 'hit' then
        local v = tonumber(value) or 0
        if v < I.minImpact then return end
        v = math.min(v, 40.0)
        local t = math.min(1.0, (v - I.minImpact) / math.max(0.1, I.severeImpact - I.minImpact))
        dmg = I.impactDamage + (I.severeDamage - I.impactDamage) * t
    elseif kind == 'rollover' then
        if m.transport ~= 'wagon' then return end
        local rot = GetEntityRotation(e)
        if math.abs(rot.y) < 60.0 and math.abs(rot.x) < 60.0 then return end   -- it is standing: not true
        dmg = I.rolloverDamage
    else
        return
    end
    m.lastHit = now

    dmg = dmg * FD.Fragility(m.cargo)
    -- budget per minute: a burst of hits never costs more than maxPerMinute
    local win = m.hitWindow
    if not win or now - win.at > 60000 then win = { at = now, sum = 0 } m.hitWindow = win end
    dmg = math.max(0, math.min(dmg, I.maxPerMinute - win.sum))
    win.sum = win.sum + dmg
    Missions.Damage(src, m, dmg, kind)
end, 200)

---------------------------------------------------------------------------
-- Abandon, chained offer, vehicle return
---------------------------------------------------------------------------
Security.Callback('abandon', function(src)
    if not active[src] then return false, _L('error') end
    Missions.Fail(src, 'abandon')
    return true
end)

Security.Callback('offerAnswer', function(src, token, accept)
    local o = offers[src]
    if not o or o.token ~= token then return false, _L('offer_gone') end
    offers[src] = nil
    if not accept then return true end
    if os.time() > o.expires then return false, _L('offer_gone') end
    if active[src] then return false, _L('busy') end
    if GangBusy(src) then return false, _L('gang_busy') end
    local p = Prog.Get(src)
    local h = held[src]
    local e = h and Security.Entity(h.netId)
    if not p or not e then held[src] = nil return false, _L('vehicle_gone') end
    local c = o.contract
    if p.level < c.level or h.vehicle.capacity < c.weight or not FD.ClassCarries(h.vehicle.class, c.cargo) then return false, _L('vehicle_unfit') end
    if Dist(GetEntityCoords(e), FD.Point(c.origin, c.transport)) > 80.0 then return false, _L('vehicle_far') end
    held[src] = nil
    local m = NewMission(src, p, c, h.vehicle, h.netId, h.deposit, nil)
    Start(src, m)
    return true
end)

Security.Callback('returnVehicle', function(src, companyId)
    local co = FD.Company(companyId)
    if not co or not NearCompany(src, co) then return false, _L('too_far') end
    local h = held[src]
    if not h or h.owned then return false, _L('nothing_to_return') end
    if not co.transports[h.vehicle.transport] then return false, _L('wrong_company') end
    local e = Security.Entity(h.netId)
    if not e then held[src] = nil return false, _L('vehicle_gone') end
    local point = co.returnPoint or NpcPos(co)
    if h.vehicle.transport == 'boat' and co.boatSpawn then point = co.returnPoint or co.boatSpawn end
    if Dist(GetEntityCoords(e), point) > VR.returnRadius then return false, _L('vehicle_far') end
    held[src] = nil
    DeleteEntity(e)
    Refund(src, h.deposit, 'deposit_back')
    TriggerClientEvent('fks-deliveries:client:held', src, nil)
    return true, _L('vehicle_returned')
end)

---------------------------------------------------------------------------
-- Server tick: time limits, lost / destroyed / abandoned vehicles, teleports, perishables, events
---------------------------------------------------------------------------
local tick = 0
CreateThread(function()
    local I = Config.Integrity
    while true do
        Wait(1000)
        tick = tick + 1
        local now = os.time()
        for src, m in pairs(active) do
            if not GetPlayerName(src) then
                Missions.Fail(src, 'disconnect')
            elseif now >= m.deadline then
                Missions.Fail(src, 'time')
            elseif m.stage == 'spawn' then
                if now - m.startedAt > MC.spawnSeconds then Missions.Fail(src, 'spawn') end
            else
                local e = Veh(m)
                if not e then
                    Missions.Fail(src, 'vehicle_lost')
                elseif tick % 2 == 0 then
                    local ped = GetPlayerPed(src)
                    local vpos = GetEntityCoords(e)

                    -- vehicle health (server copy of the entity)
                    local hp = GetEntityHealth(e)
                    if m.lastHealth and hp < m.lastHealth and m.stage == 'transit' and I.vehicleHealthDamage > 0 then
                        Missions.Damage(src, m, (m.lastHealth - hp) * I.vehicleHealthDamage * FD.Fragility(m.cargo), 'vehicle')
                    end
                    m.lastHealth = hp

                    if active[src] == m then
                        -- abandoned vehicle
                        local pos = GetEntityCoords(ped)
                        if #(pos - vpos) > MC.abandonDistance then
                            if not m.awayAt then
                                m.awayAt = now
                                Notify(src, _L('abandon_warning', FD.Clock(MC.abandonSeconds)), 'warning', 8000)
                            elseif now - m.awayAt > MC.abandonSeconds then
                                Missions.Fail(src, 'abandoned')
                            end
                        else
                            m.awayAt = nil
                        end
                    end

                    -- teleport / speed hack on the vehicle
                    if active[src] == m and m.stage == 'transit' and m.lastPos then
                        local dt = (GetGameTimer() - m.lastPosAt) / 1000
                        if dt > 0 then
                            local speed = #(vpos - m.lastPos) / dt
                            if speed > (Config.Security.maxSpeed[m.transport] or 22.0) * 1.5 then
                                Security.Flag(src, 'teleport', { mission = m.id, speed = math.floor(speed) })
                                if Config.Security.teleportFails then Missions.Fail(src, 'invalid') end
                            end
                        end
                    end
                    m.lastPos, m.lastPosAt = vpos, GetGameTimer()

                    -- sunk boat: several metres down in a few seconds without moving away (no river drops like that)
                    if active[src] == m and m.transport == 'boat' then
                        local hist = m.zHist or {}
                        m.zHist = hist
                        hist[#hist + 1] = vpos
                        if #hist > 10 then table.remove(hist, 1) end   -- ~20 s of samples
                        local old = hist[1]
                        local flat = #(vector2(old.x, old.y) - vector2(vpos.x, vpos.y))
                        if old.z - vpos.z > 4.0 and flat < 30.0 then
                            Missions.Fail(src, 'boat_sunk')
                        end
                    end

                    if active[src] == m and MC.failOnDeath and GetEntityHealth(ped) <= 0 then
                        Missions.Fail(src, 'death')
                    end
                end

                -- perishable goods spoil with time (on the server, the client has no say)
                if active[src] == m and m.stage == 'transit' and FD.Perishable(m.cargo) and tick % 60 == 0 then
                    local cargo = Config.Cargo[m.cargo]
                    local minutes = (now - m.transitAt) / 60
                    if minutes > (cargo.fresh or 10) then
                        Missions.Damage(src, m, cargo.decay or 2.0, 'decay')
                    end
                end

                if active[src] == m then Events.Tick(src, m, now) end
            end
        end

        -- vehicles kept after a delivery
        for src, h in pairs(held) do
            local gone = not GetPlayerName(src) or now >= h.expires
            -- left behind: collected after idleMinutes away from it
            if not gone and not h.owned and (VR.idleMinutes or 0) > 0 and tick % 2 == 0 then
                local e, pos = Security.Entity(h.netId), Security.PedPos(src)
                if e and pos and Dist(pos, GetEntityCoords(e)) > (VR.idleDistance or 150.0) then
                    if not h.awayAt then
                        h.awayAt = now
                        Notify(src, _L('held_away', FD.Clock(VR.idleMinutes * 60)), 'warning', 8000)
                    elseif now - h.awayAt >= VR.idleMinutes * 60 then
                        gone = true
                    end
                else
                    h.awayAt = nil
                end
            end
            if gone then
                held[src] = nil
                if not h.owned then
                    DeleteVeh(h.netId)
                    if GetPlayerName(src) then
                        if (h.deposit or 0) > 0 then Notify(src, _L('deposit_lost', FD.Money(h.deposit)), 'error')
                        else Notify(src, _L('vehicle_collected'), 'inform') end
                        TriggerClientEvent('fks-deliveries:client:held', src, nil)
                    end
                end
            end
        end
        for src, o in pairs(offers) do
            if now > o.expires + 5 then offers[src] = nil end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if active[src] then Missions.Fail(src, 'disconnect') end
    local h = held[src]
    if h and not h.owned then DeleteVeh(h.netId) end
    held[src], offers[src] = nil, nil
end)

-- restart: missions live in memory, so they end here. Vehicles are removed and deposits given back.
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for src, m in pairs(active) do
        Events.Cleanup(m)
        if m.netId and not m.vehicle.owned then DeleteVeh(m.netId) end
        if GetPlayerName(src) then pcall(Refund, src, m.deposit) end
    end
    for src, h in pairs(held) do
        if not h.owned then
            DeleteVeh(h.netId)
            if GetPlayerName(src) then pcall(Refund, src, h.deposit) end
        end
    end
end)

-- state after a restart of the client resource (F8 restart, reconnect while the server kept nothing)
Security.Callback('sync', function(src)
    local m = active[src]
    if m then Send(src, m) end
    return true, m ~= nil
end, 2000)

exports('GetActiveDelivery', function(src)
    local m = active[src]
    return m and { id = m.id, template = m.contract.template, stage = m.stage, integrity = m.integrity, stop = m.stop, stops = #m.stops } or nil
end)

function Missions.Get(src) return active[src] end
function Missions.Held(src) return held[src] end

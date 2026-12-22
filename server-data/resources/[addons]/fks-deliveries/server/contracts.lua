---------------------------------------------------------------------------
-- Contract generation. Every company has one board (built lazily, the same for every player) mixed from the
-- templates in config/contracts.lua, the goods, the towns and the market demand. Taking a contract removes it
-- from the board, so two players never get the same one. Chained offers are built the same way, starting where
-- the player is and fitting the vehicle they already have.
---------------------------------------------------------------------------
Contracts = {}

local C = Config.Contracts
local boards = {}      -- [companyId] = { list = { contract }, expires = os.time() }
local used = {}        -- ids ever generated since start (never reused)
local seq = 0

local function NewId()
    local id
    repeat
        seq = seq + 1
        id = ('%x%04x%04x'):format(os.time() % 0xFFFFFF, seq % 0xFFFF, math.random(0, 0xFFFF))
    until not used[id]
    used[id] = true
    return id
end

local function InList(list, v)
    if not list then return false end
    for _, x in ipairs(list) do if x == v then return true end end
    return false
end

local function Weighted(items)   -- { { value, w } }
    local total = 0
    for _, it in ipairs(items) do total = total + math.max(0, it[2]) end
    if total <= 0 then return nil end
    local r = math.random() * total
    for _, it in ipairs(items) do
        r = r - math.max(0, it[2])
        if r <= 0 then return it[1] end
    end
    return items[#items][1]
end

local function Rand(range) return math.random(range[1], math.max(range[1], range[2])) end

---------------------------------------------------------------------------
-- Capacity: the biggest load any usable vehicle can take for this cargo
---------------------------------------------------------------------------
local function OwnedOn()
    return Config.OwnedWagons.enabled and Config.Integrations.fksStables and GetResourceState('sb_stables') == 'started'
end

function Contracts.OwnedOn() return OwnedOn() end

local function MaxCapacity(transport, cargoId)
    local best = 0
    for _, v in ipairs(Config.CompanyVehicles) do
        if FD.ClassTransport(v.class) == transport and FD.ClassCarries(v.class, cargoId) then best = math.max(best, v.capacity) end
    end
    if transport == 'wagon' and OwnedOn() then
        for _, w in pairs(Config.OwnedWagons.models) do
            if FD.ClassCarries(w.class, cargoId) then best = math.max(best, w.capacity) end
        end
    end
    return best
end

-- lowest career level of a vehicle that can carry this load (the contract asks for at least that)
local function VehicleLevel(transport, cargoId, weight)
    if transport == 'wagon' and OwnedOn() then
        for _, w in pairs(Config.OwnedWagons.models) do
            if FD.ClassCarries(w.class, cargoId) and w.capacity >= weight then return 1 end
        end
    end
    local best
    for _, v in ipairs(Config.CompanyVehicles) do
        if FD.ClassTransport(v.class) == transport and FD.ClassCarries(v.class, cargoId) and v.capacity >= weight then
            best = math.min(best or math.huge, v.level or 1)
        end
    end
    return best or 1
end

---------------------------------------------------------------------------
-- Build one contract
--   opts = { origin, templates = { ids }, capacity? (fixed vehicle), class? (fixed vehicle), maxLevel?, avoid? }
---------------------------------------------------------------------------
local function Build(opts)
    local pool = {}
    for _, id in ipairs(opts.templates) do
        local t = C.templates[id]
        if t and (not opts.maxLevel or (t.level or 1) <= opts.maxLevel) then pool[#pool + 1] = { id, t.weight or 1 } end
    end
    if #pool == 0 then return nil end

    for _ = 1, 10 do
        local tplId = Weighted(pool)
        local tpl = C.templates[tplId]
        local transport = tpl.transport
        local from = FD.Point(opts.origin, transport)
        if not from then return nil end

        -- goods this template / vehicle can take
        local goods = {}
        for id, g in pairs(Config.Cargo) do
            local cap = opts.capacity or MaxCapacity(transport, id)
            local fits = InList(tpl.categories, g.category) and (transport ~= 'boat' or g.boat ~= false)
                and (not opts.class or FD.ClassCarries(opts.class, id))
                and (not opts.maxLevel or (g.level or 1) <= opts.maxLevel)
                and cap >= g.weight * math.max(1, tpl.stops[1])
            if fits then goods[#goods + 1] = id end
        end

        if #goods > 0 then
            local cargoId = goods[math.random(#goods)]
            local cargo = Config.Cargo[cargoId]

            -- destinations reachable by this transport
            local cands = {}
            for loc in pairs(Config.Locations) do
                local p = FD.Point(loc, transport)
                if loc ~= opts.origin and loc ~= opts.avoid and p then
                    local d = #(p - from)
                    if d >= C.minDistance and d <= C.maxDistance then cands[#cands + 1] = loc end
                end
            end

            local nStops = math.min(Rand(tpl.stops), #cands)
            if nStops >= 1 then
                local stops, prev, left = {}, from, cands
                for i = 1, nStops do
                    local items = {}
                    for _, loc in ipairs(left) do
                        local d = #(FD.Point(loc, transport) - prev)
                        -- later stops: prefer close towns (a route, not a zig-zag) and high demand
                        local w = Market.Get(loc, cargoId) ^ 2
                        if i > 1 then w = w * (1 / math.max(0.25, d / 2000)) end
                        if i == 1 or d <= C.maxDistance then items[#items + 1] = { loc, w } end
                    end
                    local loc = Weighted(items)
                    if not loc then break end
                    stops[#stops + 1] = { loc = loc }
                    prev = FD.Point(loc, transport)
                    local rest = {}
                    for _, l in ipairs(left) do if l ~= loc then rest[#rest + 1] = l end end
                    left = rest
                end

                local cap = opts.capacity or MaxCapacity(transport, cargoId)
                local qty = math.min(Rand(tpl.qty), math.floor(cap / cargo.weight))
                if #stops >= 1 and qty >= #stops then
                    -- split the units between the stops (at least one each)
                    local each = qty // #stops
                    for i, s in ipairs(stops) do s.qty = each + (i == 1 and qty - each * #stops or 0) end

                    local dist, at = 0, from
                    for _, s in ipairs(stops) do
                        local p = FD.Point(s.loc, transport)
                        dist = dist + #(p - at)
                        at = p
                    end
                    dist = dist * (transport == 'boat' and C.seaFactor or C.roadFactor)

                    local M = Config.Missions
                    local seconds = math.ceil(dist / C.speed[transport] * C.timeMargin * (tpl.deadlineFactor or 1.0))
                        + C.timeBuffer + M.loadSeconds + M.unloadSeconds * #stops

                    local c = {
                        id = NewId(), template = tplId, transport = transport, origin = opts.origin,
                        cargo = cargoId, qty = qty, weight = qty * cargo.weight, stops = stops,
                        distance = dist, risk = math.min(1.0, (tpl.risk or 0) + FD.CargoRisk(cargoId)),
                        urgency = tpl.urgency or 0,
                        level = math.max(tpl.level or 1, cargo.level or 1, VehicleLevel(transport, cargoId, qty * cargo.weight)),
                        seconds = seconds, created = os.time(),
                    }
                    c.gross = Rewards.Gross(c)
                    return c
                end
            end
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- Company boards
---------------------------------------------------------------------------
local function CompanyTemplates(co)
    local list = {}
    for id, t in pairs(C.templates) do
        local ok = co.transports and co.transports[t.transport] and (not co.kinds or InList(co.kinds, id))
        if ok and t.transport == 'boat' then ok = co.boatSpawn ~= nil and FD.Point(co.location, 'boat') ~= nil end
        if ok then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end

function Contracts.Board(companyId)
    local co = FD.Company(companyId)
    if not co or co.enabled == false then return {} end
    local now = os.time()
    local b = boards[companyId]
    if not b or now >= b.expires then
        b = { list = {}, expires = now + C.refreshMinutes * 60 }
        boards[companyId] = b
    end
    local tpls = CompanyTemplates(co)
    local tries = 0
    while #b.list < C.boardSize and tries < C.boardSize * 3 do
        tries = tries + 1
        local c = Build({ origin = co.location, templates = tpls })
        if c then
            c.company = companyId
            b.list[#b.list + 1] = c
        end
    end
    return b.list, b.expires - now
end

function Contracts.Find(companyId, contractId)
    local b = boards[companyId]
    if not b then return nil end
    for i, c in ipairs(b.list) do
        if c.id == contractId then return c, i end
    end
    return nil
end

-- removes it from the board (the next look at the board makes a new one)
function Contracts.Take(companyId, contractId)
    local c, i = Contracts.Find(companyId, contractId)
    if not c then return nil end
    table.remove(boards[companyId].list, i)
    return c
end

function Contracts.Refresh(companyId)
    if companyId then boards[companyId] = nil else boards = {} end
end

---------------------------------------------------------------------------
-- Chained offer: from the last stop, fits the vehicle in use, only what the player can do
--   m = finished mission, p = profile
---------------------------------------------------------------------------
function Contracts.Chain(m, p)
    local ch = C.chain
    if not ch.enabled then return nil end
    local tpls = {}
    for id, t in pairs(C.templates) do
        if t.transport == m.transport then tpls[#tpls + 1] = id end
    end
    table.sort(tpls)
    local last = m.stops[#m.stops].loc
    local c = Build({
        origin = last, templates = tpls, capacity = m.vehicle.capacity, class = m.vehicle.class,
        maxLevel = p.level, avoid = ch.noBounce and m.origin or nil,
    })
    if not c then return nil end
    local links = (m.chain or 0) + 1
    if links > ch.maxLinks then links = 0 end
    c.chain = links
    c.chainBonus = math.min(ch.maxBonus, ch.bonusPerLink * links)
    return c
end

---------------------------------------------------------------------------
-- What the menu shows of a contract (estimate for this player, lock state)
---------------------------------------------------------------------------
function Contracts.View(c, p)
    local stops = {}
    for _, s in ipairs(c.stops) do stops[#stops + 1] = { loc = s.loc, label = FD.LocationLabel(s.loc), qty = s.qty } end
    local cargo = Config.Cargo[c.cargo]
    return {
        id = c.id, template = c.template, label = FD.TemplateLabel(c.template), transport = c.transport,
        origin = FD.LocationLabel(c.origin), stops = stops,
        cargo = c.cargo, cargoLabel = FD.CargoLabel(c.cargo), category = cargo.category, categoryLabel = FD.CategoryLabel(cargo.category),
        qty = c.qty, weight = c.weight, distance = c.distance, seconds = c.seconds,
        risk = c.risk, urgency = c.urgency, level = c.level, locked = p.level < c.level,
        reward = Rewards.Estimate(c, p), demand = c.demand or 1.0, bonus = Rewards.Bonus(c, p),
        fragility = FD.Fragility(c.cargo), perishable = FD.Perishable(c.cargo), fresh = cargo.fresh,
        chainBonus = c.chainBonus, mult = c.mult,
    }
end

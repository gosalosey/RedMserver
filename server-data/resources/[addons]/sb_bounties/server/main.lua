-- Bounty Hunting (server) - posters, contracts and payouts are all decided here.
local Core = exports.vorp_core:GetCore()

local Posters = {}   -- [boardKey] = { [posterId] = poster }
local Active  = {}   -- [src] = contract; riders of one posse share the same one (contract.riders[src] = true)
local nextId  = 0

local function boardVec(key)
    local b = Config.Boards[key]
    return vector3(b.x, b.y, b.z)
end

local function pickWeighted(tbl)
    local total = 0
    for _, w in pairs(tbl) do total = total + w end
    local r = math.random() * total
    for k, w in pairs(tbl) do
        r = r - w
        if r <= 0 then return k end
    end
    return next(tbl)
end

local function hideoutsFor(boardKey)
    local list, bv = {}, boardVec(boardKey)
    for i, h in ipairs(Config.Hideouts) do
        local d = #(vector2(h.x, h.y) - vector2(bv.x, bv.y))
        if d <= Config.HideoutRange and d >= 250.0 then list[#list + 1] = i end
    end
    return list
end

local HideoutCache = {}

local function hideoutTaken(idx)
    for _, c in pairs(Active) do
        if c.hideout == idx then return true end
    end
    for _, posters in pairs(Posters) do
        for _, p in pairs(posters) do
            if p.hideout == idx then return true end
        end
    end
    return false
end

local function makePoster(boardKey)
    local pool = HideoutCache[boardKey]
    if not pool or #pool == 0 then return nil end
    local hideout
    for _ = 1, 10 do
        local candidate = pool[math.random(#pool)]
        if not hideoutTaken(candidate) then hideout = candidate break end
    end
    if not hideout then return nil end

    local tiers = {}
    for i, t in ipairs(Config.Tiers) do tiers[i] = t.weight end
    local tier = Config.Tiers[pickWeighted(tiers)]
    local behaviour = pickWeighted(Config.Behaviours)
    local gang = math.random(tier.gang[1], tier.gang[2])
    local reward = math.random(tier.min, tier.max) + gang * 5 + (behaviour == "fight" and 10 or 0)

    nextId = nextId + 1
    return {
        id = nextId,
        board = boardKey,
        name = Config.FirstNames[math.random(#Config.FirstNames)] .. " " .. Config.LastNames[math.random(#Config.LastNames)],
        crime = Config.Crimes[math.random(#Config.Crimes)],
        tier = tier.label,
        reward = reward,
        deadReward = math.floor(reward * Config.DeadRewardFactor),
        gold = tier.gold or 0,
        hideout = hideout,
        gang = gang,
        behaviour = behaviour,
        model = Config.TargetModels[math.random(#Config.TargetModels)],
        seed = math.random(1, 999999),
    }
end

local function refreshBoard(boardKey)
    Posters[boardKey] = {}
    for _ = 1, Config.PostersPerBoard do
        local p = makePoster(boardKey)
        if p then Posters[boardKey][p.id] = p end
    end
end

local function refreshAll()
    for key in pairs(Config.Boards) do refreshBoard(key) end
end

CreateThread(function()
    math.randomseed(os.time())
    for key in pairs(Config.Boards) do HideoutCache[key] = hideoutsFor(key) end
    refreshAll()
    while true do
        Wait(Config.RefreshMinutes * 60000)
        refreshAll()
        TriggerClientEvent('sb_bounties:client:boardsRefreshed', -1)
    end
end)

local function playerNear(src, pos, dist)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    return #(GetEntityCoords(ped) - pos) <= dist
end

local function publicPoster(p)
    return { id = p.id, name = p.name, crime = p.crime, tier = p.tier, reward = p.reward, deadReward = p.deadReward, gang = p.gang }
end

local function notify(src, msg, ms)
    Core.NotifyRightTip(src, msg, ms or 4000)
end

---------------------------------------------------------------------------
-- hunting together
---------------------------------------------------------------------------
local function posseMembers(src)                          -- everyone who rides with src, src included
    if GetResourceState('sb_posse') == 'started' then
        local ok, list = pcall(function() return exports.sb_posse:GetMembers(src) end)
        if ok and type(list) == 'table' and #list > 0 then return list end
    end
    return { src }
end
local function riders(c) local t = {}; for s in pairs(c.riders) do t[#t + 1] = s end table.sort(t) return t end
local function sendAll(c, event, ...) for _, s in ipairs(riders(c)) do TriggerClientEvent(event, s, ...) end end
local function failOthers(c, src, reason) for _, s in ipairs(riders(c)) do if s ~= src then TriggerClientEvent('sb_bounties:client:failed', s, reason) end end end
local function tellCount(c) sendAll(c, 'sb_bounties:client:riders', #riders(c)) end
local function details(c, src)
    local h, p = Config.Hideouts[c.hideout], c.poster
    return { poster = publicPoster(p), board = p.board, boardLabel = Config.Boards[p.board].label, hideout = { x = h.x, y = h.y, z = h.z },
        search = { x = c.searchPos.x, y = c.searchPos.y, z = c.searchPos.z }, behaviour = c.behaviour, gang = c.gang, model = p.model, seed = p.seed,
        timeLimit = c.expires - os.time(), riders = #riders(c), host = c.host == src, stage = c.stage, dead = c.dead, target = c.targetNet, gangNet = c.gangNet, surrendered = c.surrendered }
end
local function targetPos(c)
    local e = c.targetNet and NetworkGetEntityFromNetworkId(c.targetNet)
    if e and e ~= 0 and DoesEntityExist(e) then return GetEntityCoords(e) end
end
-- another rider takes over running the target: the nearest living one. false = nobody is close enough
local function handOver(c, from)
    local at, best, bd = targetPos(c), nil, nil
    for _, s in ipairs(riders(c)) do
        local ped = s ~= from and GetPlayerPed(s)
        if ped and ped ~= 0 and (at or not c.targetNet) and GetEntityHealth(ped) > 0 then
            local d = at and #(GetEntityCoords(ped) - at) or 0.0
            if d <= Config.Posse.nearTarget and (not bd or d < bd) then best, bd = s, d end
        end
    end
    if not best then return false end
    c.host, c.hostSince = best, os.time()
    for _, s in ipairs(riders(c)) do TriggerClientEvent('sb_bounties:client:host', s, details(c, s)) end
    return true
end

-- open a board ------------------------------------------------------------
Core.Callback.Register('sb_bounties:getBoard', function(source, cb, boardKey)
    if not Config.Boards[boardKey] or not playerNear(source, boardVec(boardKey), Config.BoardDistance + 4.0) then
        return cb(false)
    end
    local list = {}
    for _, p in pairs(Posters[boardKey] or {}) do list[#list + 1] = publicPoster(p) end
    table.sort(list, function(a, b) return a.reward > b.reward end)
    cb({ board = Config.Boards[boardKey].label, posters = list, hasActive = Active[source] ~= nil })
end)

-- accept a poster ---------------------------------------------------------
Core.Callback.Register('sb_bounties:accept', function(source, cb, boardKey, posterId)
    local user = Core.getUser(source)
    if not user or not user.getUsedCharacter then return cb({ ok = false, msg = "No character loaded" }) end
    if Active[source] then return cb({ ok = false, msg = "You are already hunting a bounty" }) end
    if not Config.Boards[boardKey] or not playerNear(source, boardVec(boardKey), Config.BoardDistance + 4.0) then
        return cb({ ok = false, msg = "You are too far from the board" })
    end
    local p = Posters[boardKey] and Posters[boardKey][posterId]
    if not p then return cb({ ok = false, msg = "Someone already took that poster" }) end
    Posters[boardKey][posterId] = nil

    local h = Config.Hideouts[p.hideout]
    -- the search circle is centred off the real hideout so the target isn't sitting in the middle
    local ang = math.random() * math.pi * 2
    local off = math.random() * Config.SearchRadius * 0.6
    local party = {}                                      -- riders who already hunt someone else keep to that
    for _, s in ipairs(posseMembers(source)) do if not Active[s] and Core.getUser(s) then party[#party + 1] = s end end
    local contract = {
        poster = p,
        riders = {},
        shared = true,
        host = nil,                                       -- whose game runs the target: the first rider at the hideout
        stage = 'travel',
        behaviour = p.behaviour,
        gang = math.max(p.gang, math.min(Config.Posse.maxGang, p.gang + (#party - 1) * Config.Posse.extraGang)),
        hideout = p.hideout,
        hideoutPos = vector3(h.x, h.y, h.z),
        searchPos = vector3(h.x + math.cos(ang) * off, h.y + math.sin(ang) * off, h.z),
        expires = os.time() + Config.TimeLimitMinutes * 60,
        targetNet = nil,
        gangNet = {},
        charId = user.getUsedCharacter.charIdentifier,
    }
    for _, s in ipairs(party) do Active[s] = contract; contract.riders[s] = true end
    for _, s in ipairs(party) do
        if s ~= source then
            TriggerClientEvent('sb_bounties:client:join', s, details(contract, s))
            notify(s, GetPlayerName(source) and ((user.getUsedCharacter.firstname or 'Your partner') .. ' took a bounty for the posse: ' .. p.name) or p.name, 6000)
        end
    end

    cb({ ok = true, data = details(contract, source) })
end)

-- the first rider at the hideout asks to bring the target into the world; the others wait for them
Core.Callback.Register('sb_bounties:claimSpawn', function(source, cb)
    local c = Active[source]
    if not c or c.targetNet or not playerNear(source, c.hideoutPos, Config.SpawnDistance + 60.0) then return cb(false) end
    if c.host and c.host ~= source and c.riders[c.host] and os.time() - (c.hostSince or 0) < 30 then return cb(false) end
    c.host, c.hostSince = source, os.time()
    cb(true)
end)

-- client tells us which networked peds it spawned for this contract
RegisterNetEvent('sb_bounties:server:spawned', function(targetNet, gangNet)
    local src = source
    local c = Active[src]
    if not c or c.targetNet or c.host ~= src then return end
    if type(targetNet) ~= 'number' then return end
    -- the entity may not have synced to the server yet, so give it a few seconds before checking where it is
    local ent, t = 0, GetGameTimer() + 8000
    while GetGameTimer() < t do
        ent = NetworkGetEntityFromNetworkId(targetNet)
        if ent and ent ~= 0 and DoesEntityExist(ent) and #(GetEntityCoords(ent)) > 1.0 then break end
        Wait(250)
    end
    if not ent or ent == 0 or not DoesEntityExist(ent) then
        print(('[sb_bounties] spawn report from %s ignored: entity never synced'):format(src))
        return
    end
    if #(GetEntityCoords(ent) - c.hideoutPos) > 150.0 then
        print(('[sb_bounties] spawn report from %s ignored: target not at hideout'):format(src))
        return
    end
    if Active[src] ~= c or c.targetNet then return end    -- given up, or someone else's report came first
    c.targetNet = targetNet
    c.gangNet = {}
    for i, n in ipairs(type(gangNet) == 'table' and gangNet or {}) do if i <= Config.Posse.maxGang and math.type(n) == 'integer' then c.gangNet[#c.gangNet + 1] = n end end
    if c.stage == 'travel' then c.stage = 'search' end
    for s in pairs(c.riders) do if s ~= src then TriggerClientEvent('sb_bounties:client:host', s, details(c, s)) end end
end)

-- the host's game says how the hunt goes; the other riders follow
local STAGES = { search = true, chase = true, deliver = true }
RegisterNetEvent('sb_bounties:server:stage', function(stage, info)
    local src = source
    local c = Active[src]
    if not c or c.host ~= src or not c.targetNet or not STAGES[stage] or type(info) ~= 'table' then return end
    c.stage, c.dead, c.surrendered = stage, info.dead == true, info.surrendered == true
    if Config.Behaviours[info.behaviour] then c.behaviour = info.behaviour end
    for s in pairs(c.riders) do if s ~= src then TriggerClientEvent('sb_bounties:client:stage', s, details(c, s)) end end
end)
-- a rider was seen by the target (or shot at it): the host's game makes it react
RegisterNetEvent('sb_bounties:server:seen', function()
    local c = Active[source]
    if not c or (c.stage ~= 'search' and c.stage ~= 'chase') or not c.host or c.host == source then return end
    local at = targetPos(c)
    if at and playerNear(source, at, 160.0) then TriggerClientEvent('sb_bounties:client:seen', c.host, source) end
end)

-- ends the bounty for every rider on it
local function cleanupContract(src, deleteEntities)
    local c = Active[src]
    if not c then return end
    if deleteEntities then
        local nets = { c.targetNet }
        for _, n in ipairs(c.gangNet or {}) do nets[#nets + 1] = n end
        for _, n in ipairs(nets) do
            if n then
                local e = NetworkGetEntityFromNetworkId(n)
                if e and e ~= 0 and DoesEntityExist(e) then DeleteEntity(e) end
            end
        end
    end
    for s in pairs(c.riders) do if Active[s] == c then Active[s] = nil end end
end
-- one rider drops out; the bounty goes on as long as somebody is on it
local function dropRider(src, reason)
    local c = Active[src]
    if not c then return end
    if next(c.riders, next(c.riders)) == nil then return cleanupContract(src, true) end
    c.riders[src], Active[src] = nil, nil
    tellCount(c)
    if c.host == src then
        if not c.targetNet then c.host = nil
        elseif not handOver(c, src) then
            local left = riders(c)
            cleanupContract(left[1], true)
            for _, s in ipairs(left) do TriggerClientEvent('sb_bounties:client:failed', s, reason or 'The bounty got away') end
            return
        end
    end
    return true                                            -- the others ride on
end
-- the host died, fell behind or lost sight of the target
RegisterNetEvent('sb_bounties:server:relinquish', function(reason)
    local src = source
    local c = Active[src]
    if not c or c.host ~= src then return end
    if handOver(c, src) then return end
    local all = riders(c)
    cleanupContract(src, true)
    reason = type(reason) == 'string' and reason:sub(1, 80) or 'The bounty got away'
    for _, s in ipairs(all) do TriggerClientEvent('sb_bounties:client:failed', s, reason) end
end)

-- hand in -----------------------------------------------------------------
Core.Callback.Register('sb_bounties:handIn', function(source, cb)
    local c = Active[source]
    if not c then return cb({ ok = false, msg = "You have no bounty" }) end
    if os.time() > c.expires then
        failOthers(c, source, "The bounty expired")
        cleanupContract(source, true)
        return cb({ ok = false, msg = "The bounty expired", over = true })
    end
    if not c.targetNet then return cb({ ok = false, msg = "You haven't found the target yet" }) end

    local boardPos = boardVec(c.poster.board)
    if not playerNear(source, boardPos, Config.HandInDistance + 8.0) then
        return cb({ ok = false, msg = "Bring them to the " .. Config.Boards[c.poster.board].label .. " sheriff" })
    end
    local ent = NetworkGetEntityFromNetworkId(c.targetNet)
    if not ent or ent == 0 or not DoesEntityExist(ent) then
        failOthers(c, source, "The bounty's body was lost")
        cleanupContract(source, false)
        return cb({ ok = false, msg = "The bounty's body was lost", over = true })
    end
    if #(GetEntityCoords(ent) - boardPos) > Config.HandInDistance + 8.0 then
        return cb({ ok = false, msg = "The bounty needs to be here with you" })
    end

    local user = Core.getUser(source)
    local char = user and user.getUsedCharacter
    if not char then return cb({ ok = false, msg = "No character loaded" }) end

    local alive = GetEntityHealth(ent) > 0
    local paid, all = { source }, riders(c)
    for _, s in ipairs(all) do
        local u = s ~= source and playerNear(s, boardPos, Config.Posse.shareDistance) and Core.getUser(s)
        if u and u.getUsedCharacter then paid[#paid + 1] = s end
    end
    local total = (alive and c.poster.reward or c.poster.deadReward) * (1 + Config.Posse.bonusPerRider * (#paid - 1))
    local amount = #paid == 1 and math.floor(total) or math.floor(total / #paid * 100) / 100
    local goldAll = (c.poster.gold or 0) * (alive and 1 or Config.DeadRewardFactor) * (1 + Config.Posse.bonusPerRider * (#paid - 1))
    local gold = math.floor(goldAll / #paid * 100) / 100   -- each rider's share, in hundredths of a bar
    local name, got = c.poster.name, {}
    cleanupContract(source, true)                          -- first, so it can never be paid twice
    for _, s in ipairs(paid) do
        got[s] = true
        Core.getUser(s).getUsedCharacter.addCurrency(0, amount)
        if gold > 0 then Core.getUser(s).getUsedCharacter.addCurrency(1, gold) end
        if alive and c.poster.tier == 'Notorious' then if GetResourceState('sb_rol') == 'started' then pcall(function() exports.sb_rol:Give(s, 1, 'bringing in a Notorious outlaw alive') end) end end
        if s ~= source then TriggerClientEvent('sb_bounties:client:paid', s, { alive = alive, amount = amount, gold = gold, name = name }) end
    end
    for _, s in ipairs(all) do if not got[s] then TriggerClientEvent('sb_bounties:client:paid', s, { alive = alive, amount = 0, name = name }) end end
    print(('[sb_bounties] %s (char %s) handed in %s %s for $%.2f and %.2f gold each, %d paid'):format(GetPlayerName(source), tostring(char.charIdentifier), name, alive and "alive" or "dead", amount, gold, #paid))
    cb({ ok = true, data = { alive = alive, amount = amount, gold = gold, name = name } })
end)

-- give up / fail ----------------------------------------------------------
RegisterNetEvent('sb_bounties:server:fail', function()
    dropRider(source)
end)

AddEventHandler('playerDropped', function()
    dropRider(source)
end)
-- riding in and out of a posse while it hunts (events of sb_posse, sent on the server only)
AddEventHandler('sb_posse:left', function(src)
    local c = Active[src]
    if not c or next(c.riders, next(c.riders)) == nil then return end
    local goesOn = dropRider(src)
    TriggerClientEvent('sb_bounties:client:failed', src, 'You left the posse on the hunt', goesOn)
end)
AddEventHandler('sb_posse:joined', function(src)
    if Active[src] then return end
    for _, s in ipairs(posseMembers(src)) do
        local c = Active[s]
        if c and c.shared then
            Active[src], c.riders[src] = c, true
            tellCount(c)
            TriggerClientEvent('sb_bounties:client:join', src, details(c, src))
            return
        end
    end
end)

-- expiry sweep
CreateThread(function()
    while true do
        Wait(30000)
        local now = os.time()
        local late = {}
        for _, c in pairs(Active) do if now > c.expires then late[c] = true end end
        for c in pairs(late) do
            local all = riders(c)
            cleanupContract(all[1], true)
            for _, s in ipairs(all) do TriggerClientEvent('sb_bounties:client:failed', s, "The bounty expired") end
        end
    end
end)

RegisterCommand('bountycancel', function(src)
    if src == 0 then return end
    if Active[src] then
        local goesOn = dropRider(src)
        TriggerClientEvent('sb_bounties:client:failed', src, "You gave up the bounty", goesOn)
    else
        notify(src, "You are not hunting a bounty")
    end
end, false)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    while next(Active) do cleanupContract(next(Active), true) end
end)

-- riders who are far off still see where the target is
CreateThread(function()
    while true do
        Wait(3000)
        local done = {}
        for _, c in pairs(Active) do
            if not done[c] then
                done[c] = true
                local at = next(c.riders, next(c.riders)) ~= nil and targetPos(c)
                if at then for s in pairs(c.riders) do if s ~= c.host then TriggerClientEvent('sb_bounties:client:where', s, at.x, at.y, at.z) end end end
            end
        end
    end
end)

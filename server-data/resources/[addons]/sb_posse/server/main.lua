-- Posses and friends (server). Everything is decided here; clients only ask and show.
-- Characters are known by their character id (cid): a player's server id changes every time they join.
local Core = exports.vorp_core:GetCore()

local friends = {}      -- cid -> { [cid] = 'friend' | 'sent' | 'got' }, loaded when someone needs it
local names   = {}      -- cid -> name
local posses  = {}      -- id -> { id, name, leader = cid, members = { cid, ... } (in order of joining), gone = { [cid] = when } }
local posseOf = {}      -- cid -> posse id
local invites = {}      -- cid asked -> { [cid asking] = until }
local asked   = {}      -- 'a>b' -> when
local watching = {}     -- src -> true while the window is open
local lastAct = {}
local nextId, ready = 0, false

local function tell(src, msg) if src and msg then Core.NotifyRightTip(src, msg, 6000) end end

---------------------------------------------------------------------------
-- who is here
---------------------------------------------------------------------------
local function cidOf(src)
    local user = Core.getUser(src)
    local c = user and user.getUsedCharacter
    local id = c and tonumber(c.charIdentifier)
    if id then
        local n = ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
        names[id] = n ~= '' and n or ('Stranger ' .. id)
    end
    return id
end
local function online()                                 -- cid -> src of everyone with a character in the world
    local t = {}
    for _, s in ipairs(GetPlayers()) do s = tonumber(s); local id = cidOf(s); if id then t[id] = s end end
    return t
end

---------------------------------------------------------------------------
-- friends (saved)
---------------------------------------------------------------------------
local function loadFriends(cid)
    if friends[cid] then return friends[cid] end
    local rows = MySQL.query.await([[SELECT f.asker, f.asked, f.accepted, a.firstname af, a.lastname al, b.firstname bf, b.lastname bl FROM sb_posse_friends f
        LEFT JOIN characters a ON a.charidentifier = f.asker LEFT JOIN characters b ON b.charidentifier = f.asked WHERE f.asker = ? OR f.asked = ?]], { cid, cid }) or {}
    if friends[cid] then return friends[cid] end          -- someone else loaded them while we waited
    local t = {}
    for _, r in ipairs(rows) do
        local out = r.asker == cid
        local other = out and r.asked or r.asker
        t[other] = (r.accepted == 1 or r.accepted == true) and 'friend' or out and 'sent' or 'got'
        if not names[other] then names[other] = ((out and r.bf or r.af) or 'Someone') .. ' ' .. ((out and r.bl or r.al) or '') end
    end
    friends[cid] = t
    return t
end
local function setFriend(a, b, ab, ba)
    if friends[a] then friends[a][b] = ab end
    if friends[b] then friends[b][a] = ba end
end
local function countFriends(cid) local n = 0; for _ in pairs(loadFriends(cid)) do n = n + 1 end return n end

---------------------------------------------------------------------------
-- posses
---------------------------------------------------------------------------
local function indexOf(p, cid) for i, m in ipairs(p.members) do if m == cid then return i end end end
local function srcsOf(p, on)
    local t = {}
    for _, m in ipairs(p.members) do if on[m] then t[#t + 1] = on[m] end end
    return t
end
local function view(p, on)                                -- what other scripts and the members get to see
    local t = { id = p.id, name = p.name, leader = p.leader, leaderSrc = on[p.leader], members = {} }
    for _, m in ipairs(p.members) do t.members[#t.members + 1] = { cid = m, src = on[m], name = names[m], leader = m == p.leader, online = on[m] ~= nil } end
    return t
end
local function tellPosse(p, msg, except)
    for _, s in ipairs(srcsOf(p, online())) do if s ~= except then tell(s, msg) end end
end
local function sync(p)
    local on = online()
    local v = view(p, on)
    for _, s in ipairs(srcsOf(p, on)) do TriggerClientEvent('sb_posse:posse', s, v) end
    TriggerEvent('sb_posse:changed', v)
end
local refresh                                             -- (below) the open windows
local function drop(p, cid, why)                          -- someone leaves; the last one to leave ends it
    local i = indexOf(p, cid)
    if not i then return end
    table.remove(p.members, i)
    p.gone[cid], posseOf[cid] = nil, nil
    local on = online()
    if on[cid] then
        TriggerClientEvent('sb_posse:posse', on[cid], false)
        TriggerEvent('sb_posse:left', on[cid], p.id)
        if why == 'kick' then tell(on[cid], 'You were sent away from the posse.') end
    end
    if #p.members <= 1 then                               -- one rider is no posse
        local last = p.members[1]
        posses[p.id] = nil
        if last then
            posseOf[last] = nil
            if on[last] then TriggerClientEvent('sb_posse:posse', on[last], false); TriggerEvent('sb_posse:left', on[last], p.id); tell(on[last], 'The posse has broken up.') end
        end
        TriggerEvent('sb_posse:disbanded', p.id)
        return
    end
    if p.leader == cid then
        p.leader = p.members[1]
        for _, m in ipairs(p.members) do if on[m] then p.leader = m break end end
        tellPosse(p, names[p.leader] .. ' now leads the posse.')
    end
    sync(p)
end
local function mayInvite(cid)
    local p = posses[posseOf[cid]]
    return not p or p.leader == cid or not Config.LeaderInvites
end
local function join(cid, from, on)
    local p = posses[posseOf[from]]
    if not p then
        nextId = nextId + 1
        local last = names[from]:match('(%S+)$') or names[from]
        p = { id = nextId, name = 'The ' .. last .. ' Posse', leader = from, members = { from }, gone = {} }
        posses[p.id], posseOf[from] = p, p.id
        if on[from] then TriggerEvent('sb_posse:joined', on[from], p.id) end
    end
    p.members[#p.members + 1] = cid
    posseOf[cid], invites[cid] = p.id, nil
    sync(p)
    TriggerEvent('sb_posse:joined', on[cid], p.id)
    tellPosse(p, names[cid] .. ' rides with the posse now.', on[cid])
    tell(on[cid], 'You ride with ' .. p.name .. ' now. /' .. Config.ChatCommand .. ' talks to the posse.')
end
local function inviteFrom(cid, from)
    local t = invites[cid]
    if t and t[from] and t[from] > os.time() then return true end
    if t then t[from] = nil end
    return false
end

---------------------------------------------------------------------------
-- the window
---------------------------------------------------------------------------
local function state(src, cid, on)
    local mineF, p = loadFriends(cid), posses[posseOf[cid]]
    local s = { me = cid, players = {}, friends = {}, requests = {}, invites = {}, posse = p and view(p, on) or nil, max = Config.MaxMembers, mayInvite = mayInvite(cid), friendsOnly = Config.FriendsOnly }
    for id, o in pairs(on) do
        if id ~= cid then s.players[#s.players + 1] = { cid = id, id = o, name = names[id], rel = mineF[id], posse = posseOf[id] ~= nil, mine = p ~= nil and posseOf[id] == p.id } end
    end
    for id, rel in pairs(mineF) do
        local e = { cid = id, name = names[id], online = on[id] ~= nil, posse = posseOf[id] ~= nil, mine = p ~= nil and posseOf[id] == p.id, rel = rel }
        if rel == 'friend' then s.friends[#s.friends + 1] = e elseif rel == 'got' then s.requests[#s.requests + 1] = e end
    end
    for from in pairs(invites[cid] or {}) do
        if inviteFrom(cid, from) then s.invites[#s.invites + 1] = { cid = from, name = names[from], posse = posses[posseOf[from]] and posses[posseOf[from]].name or nil } end
    end
    local function byName(a, b) return a.name:lower() < b.name:lower() end
    table.sort(s.players, byName); table.sort(s.requests, byName); table.sort(s.invites, byName)
    table.sort(s.friends, function(a, b) if a.online ~= b.online then return a.online end return byName(a, b) end)
    return s
end
function refresh()
    local on
    for src in pairs(watching) do
        on = on or online()
        local cid = cidOf(src)
        if cid then TriggerClientEvent('sb_posse:state', src, state(src, cid, on)) else watching[src] = nil end
    end
end

local A = {}
function A.request(src, cid, to, on)
    local f = loadFriends(cid)
    loadFriends(to)
    if f[to] == 'friend' then return names[to] .. ' is already your friend.' end
    if f[to] == 'got' then return A.accept(src, cid, to, on) end
    if f[to] == 'sent' then return 'You already asked ' .. names[to] .. '.' end
    if not on[to] then return 'They are not in the territory right now.' end
    if countFriends(cid) >= Config.MaxFriends then return 'Your friends list is full.' end
    local k = cid .. '>' .. to
    if asked[k] and os.time() - asked[k] < Config.AskAgainSeconds then return 'Give them a little time before asking again.' end
    asked[k] = os.time()
    MySQL.insert('INSERT IGNORE INTO sb_posse_friends (asker, asked, accepted) VALUES (?, ?, 0)', { cid, to })
    setFriend(cid, to, 'sent', 'got')
    tell(on[to], names[cid] .. ' wants to be your friend. Answer in /' .. Config.Command .. '.')
    return 'Friend request sent to ' .. names[to] .. '.'
end
function A.accept(_, cid, to, on)
    if loadFriends(cid)[to] ~= 'got' then return 'That request is gone.' end
    MySQL.update('UPDATE sb_posse_friends SET accepted = 1 WHERE asker = ? AND asked = ?', { to, cid })
    setFriend(cid, to, 'friend', 'friend')
    tell(on[to], names[cid] .. ' is your friend now.')
    return names[to] .. ' is your friend now.'
end
local function forget(cid, to)
    MySQL.update('DELETE FROM sb_posse_friends WHERE (asker = ? AND asked = ?) OR (asker = ? AND asked = ?)', { cid, to, to, cid })
    setFriend(cid, to, nil, nil)
end
function A.decline(_, cid, to) if loadFriends(cid)[to] == 'got' then forget(cid, to); asked[to .. '>' .. cid] = os.time(); return 'Request turned down.' end end
function A.cancel(_, cid, to) if loadFriends(cid)[to] == 'sent' then forget(cid, to); return 'Request taken back.' end end
function A.unfriend(_, cid, to) if loadFriends(cid)[to] == 'friend' then forget(cid, to); return names[to] .. ' is off your friends list.' end end

function A.invite(_, cid, to, on)
    local p = posses[posseOf[cid]]
    if Config.FriendsOnly and loadFriends(cid)[to] ~= 'friend' then return 'You can only ask friends to ride with you.' end
    if not on[to] then return 'They are not in the territory right now.' end
    if posseOf[to] then return names[to] .. ' already rides with a posse.' end
    if not mayInvite(cid) then return 'Only the leader asks new riders.' end
    if p and #p.members >= Config.MaxMembers then return 'The posse is full.' end
    if inviteFrom(to, cid) then return 'You already asked ' .. names[to] .. '.' end
    invites[to] = invites[to] or {}
    invites[to][cid] = os.time() + Config.InviteMinutes * 60
    tell(on[to], names[cid] .. ' asks you to ride with their posse. Type /' .. Config.Command .. ' accept or /' .. Config.Command .. ' decline.')
    return names[to] .. ' was asked to ride with you.'
end
function A.join(_, cid, from, on)
    if posseOf[cid] then return 'You already ride with a posse. Leave it first.' end
    if not inviteFrom(cid, from) then return 'That invite has run out.' end
    invites[cid][from] = nil
    if not on[from] then return 'They are not in the territory anymore.' end
    if not mayInvite(from) then return 'They do not lead that posse anymore.' end
    local p = posses[posseOf[from]]
    if p and #p.members >= Config.MaxMembers then return 'The posse is full.' end
    join(cid, from, on)
end
function A.refuse(_, cid, from, on)
    if not inviteFrom(cid, from) then return end
    invites[cid][from] = nil
    tell(on[from], names[cid] .. ' will not ride with you right now.')
end
function A.leave(_, cid)
    local p = posses[posseOf[cid]]
    if not p then return 'You do not ride with a posse.' end
    tellPosse(p, names[cid] .. ' left the posse.', online()[cid])
    drop(p, cid)
    return 'You left the posse.'
end
local function led(cid) local p = posses[posseOf[cid]]; return p and p.leader == cid and p or nil end
function A.kick(_, cid, to)
    local p = led(cid)
    if not p or to == cid or not indexOf(p, to) then return end
    drop(p, to, 'kick')
    return names[to] .. ' was sent away.'
end
function A.lead(_, cid, to, on)
    local p = led(cid)
    if not p or to == cid or not indexOf(p, to) then return end
    if not on[to] then return 'They are not here right now.' end
    p.leader = to
    sync(p); tellPosse(p, names[to] .. ' now leads the posse.')
end
function A.disband(_, cid)
    local p = led(cid)
    if not p then return end
    local all = { table.unpack(p.members) }
    for i = #all, 2, -1 do if posses[p.id] then drop(p, all[i] ~= cid and all[i] or all[1]) end end
end
function A.rename(_, cid, _, _, text)
    local p = led(cid)
    if not p or type(text) ~= 'string' then return end
    text = text:gsub('[%c<>~^]', ''):gsub('%s+', ' '):gsub('^ ', ''):gsub(' $', '')
    if #text < 3 or #text > 32 or not utf8.len(text) then return 'A posse name has 3 to 32 letters.' end
    p.name = text
    sync(p)
end
local ALONE = { leave = true, disband = true, rename = true }

local function act(src, what, to, text)
    local f = type(what) == 'string' and A[what]
    if not f or not ready then return end
    local t = GetGameTimer()
    if lastAct[src] and t - lastAct[src] < 250 then return end
    lastAct[src] = t
    local cid = cidOf(src)
    if not cid then return end
    to = math.type(to) == 'integer' and to or (type(to) == 'number' and to == math.floor(to) and math.floor(to)) or nil
    if not ALONE[what] then
        if not to or to == cid then return end
        local on = online()
        if not names[to] and not loadFriends(cid)[to] then return end      -- nobody we ever saw
        tell(src, f(src, cid, to, on) or nil)
    else tell(src, f(src, cid, nil, nil, text)) end
    refresh()
end

RegisterNetEvent('sb_posse:act', function(what, to, text) act(source, what, to, text) end)
RegisterNetEvent('sb_posse:watch', function(open)
    local src = source
    if not open then watching[src] = nil return end
    local cid = ready and cidOf(src)
    if not cid then return end
    watching[src] = true
    loadFriends(cid)
    refresh()
end)
RegisterNetEvent('sb_posse:hello', function()             -- the script restarted or the character is ready
    local cid = cidOf(source)
    local p = cid and posses[posseOf[cid]]
    if p then p.gone[cid] = nil; sync(p) end
end)

RegisterCommand(Config.Command, function(src, args)
    if src == 0 then return end
    local cid = cidOf(src)
    if not cid then return end
    local word = (args[1] or ''):lower()
    if word == 'accept' or word == 'decline' then
        local from, till
        for f, t in pairs(invites[cid] or {}) do if inviteFrom(cid, f) and (not till or t > till) then from, till = f, t end end
        if not from then return tell(src, 'Nobody is asking you to ride with them right now.') end
        return act(src, word == 'accept' and 'join' or 'refuse', from)
    elseif word == 'leave' then return act(src, 'leave') end
    TriggerClientEvent('sb_posse:open', src)
end, false)
RegisterCommand(Config.ChatCommand, function(src, args)
    local cid = src ~= 0 and cidOf(src)
    if not cid then return end
    local p, msg = posses[posseOf[cid]], table.concat(args, ' '):gsub('%^%d', ''):sub(1, 200)
    if not p then return tell(src, 'You do not ride with a posse.') end
    if msg:gsub('%s', '') == '' then return end
    for _, s in ipairs(srcsOf(p, online())) do TriggerClientEvent('chat:addMessage', s, { color = { 214, 170, 92 }, multiline = true, args = { '[Posse] ' .. names[cid], msg } }) end
end, false)

---------------------------------------------------------------------------
-- coming and going
---------------------------------------------------------------------------
AddEventHandler('playerDropped', function()
    watching[source], lastAct[source] = nil, nil
end)
local seen = {}                                           -- cid -> src, as of the last look
CreateThread(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_posse_friends (asker INT NOT NULL, asked INT NOT NULL, accepted TINYINT NOT NULL DEFAULT 0,
        since TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP, PRIMARY KEY (asker, asked), KEY asked (asked))]])
    ready = true
    while true do
        Wait(3000)
        local on, changed = online(), {}
        for cid in pairs(posseOf) do
            local p = posses[posseOf[cid]]
            if p and on[cid] ~= seen[cid] then changed[p.id] = p end
            if p and not on[cid] then p.gone[cid] = p.gone[cid] or os.time() elseif p then p.gone[cid] = nil end
        end
        for cid, src in pairs(seen) do
            if on[cid] ~= src then
                if posseOf[cid] then TriggerEvent('sb_posse:left', src, posseOf[cid]) end
                friends[cid] = nil                        -- read again when needed
            end
        end
        local back = {}
        for cid, src in pairs(on) do if seen[cid] ~= src and posseOf[cid] then back[#back + 1] = { src, posseOf[cid] } end end
        seen = on
        for _, p in pairs(changed) do
            if not on[p.leader] then
                for _, m in ipairs(p.members) do if on[m] then p.leader = m; tellPosse(p, names[m] .. ' leads the posse for now.') break end end
            end
            sync(p)
        end
        for _, b in ipairs(back) do TriggerEvent('sb_posse:joined', b[1], b[2]) end
        for _, p in pairs(posses) do
            for cid, at in pairs(p.gone) do
                if os.time() - at > Config.SeatMinutes * 60 then tellPosse(p, (names[cid] or 'Someone') .. ' lost their place in the posse.'); drop(p, cid) break end
            end
        end
        refresh()
    end
end)
CreateThread(function()                                   -- where everyone is, for the map
    while Config.Blips do
        Wait(Config.BlipSeconds * 1000)
        if next(posses) then
            local on = online()
            for _, p in pairs(posses) do
                local srcs, list = srcsOf(p, on), {}
                if #srcs > 1 then
                    for _, m in ipairs(p.members) do
                        local ped = on[m] and GetPlayerPed(on[m])
                        if ped and ped ~= 0 then local c = GetEntityCoords(ped); list[#list + 1] = { on[m], math.floor(c.x * 10) / 10, math.floor(c.y * 10) / 10, math.floor(c.z * 10) / 10, names[m] } end
                    end
                    for _, s in ipairs(srcs) do TriggerClientEvent('sb_posse:where', s, list) end
                end
            end
        end
    end
end)

---------------------------------------------------------------------------
-- for other scripts (README.md)
---------------------------------------------------------------------------
local function posseFor(src) local cid = cidOf(tonumber(src)); return cid and posses[posseOf[cid]] or nil, cid end
local function GetPosse(src) local p = posseFor(src); return p and view(p, online()) or nil end
local function GetMembers(src) local p = posseFor(src); return p and srcsOf(p, online()) or { tonumber(src) } end
local function GetNearbyMembers(src, distance)
    local out, ped = {}, GetPlayerPed(src)
    if not ped or ped == 0 then return { tonumber(src) } end
    local at = GetEntityCoords(ped)
    for _, s in ipairs(GetMembers(src)) do
        local q = GetPlayerPed(s)
        if s == tonumber(src) or (q and q ~= 0 and #(GetEntityCoords(q) - at) <= (distance or 100.0)) then out[#out + 1] = s end
    end
    return out
end
local function InSamePosse(a, b) local p, q = posseFor(a), posseFor(b); return p ~= nil and p == q end
local function IsLeader(src) local p, cid = posseFor(src); return p ~= nil and p.leader == cid end
local function AreFriends(a, b) local x, y = cidOf(tonumber(a)), cidOf(tonumber(b)); return x ~= nil and y ~= nil and loadFriends(x)[y] == 'friend' end
local function Notify(src, msg, ms) for _, s in ipairs(GetMembers(src)) do Core.NotifyRightTip(s, msg, ms or 5000) end end
for name, f in pairs({ GetPosse = GetPosse, GetMembers = GetMembers, GetNearbyMembers = GetNearbyMembers, InSamePosse = InSamePosse, IsLeader = IsLeader, AreFriends = AreFriends, Notify = Notify }) do exports(name, f) end

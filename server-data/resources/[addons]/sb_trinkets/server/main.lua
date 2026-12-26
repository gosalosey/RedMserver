-- sb_trinkets (server): lost trinkets hidden around the map (new spots every day), and the travelling peddler who trades
-- them for custom curiosities and buys those back for gold. The client only sees trinkets close to it; every trade is checked here.
local Core = exports.vorp_core:GetCore()
local Inv = exports.vorp_inventory
local ready = false
local day, eggs = -1, {}             -- eggs[i] = { x, y, z, t (trinket index), found }
local peddler = { slot = -1 }
local credit = {}                    -- cid -> trade credit
local busy = {}

local function charOf(src) local u = Core.getUser(src) return u and u.getUsedCharacter or nil end
local function cidOf(src) local c = charOf(src) return c and tonumber(c.charIdentifier) or nil end
local function tell(src, msg, ms) Core.NotifyRightTip(src, msg, ms or 6000) end
local function isAdmin(src) if IsPlayerAceAllowed(src, 'group.admin') then return true end local u = Core.getUser(src) return u ~= nil and u.getGroup == 'admin' end
local function pos(src) local p = GetPlayerPed(src) if not p or p == 0 then return nil end return GetEntityCoords(p) end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local curioOf, trinketOf = {}, {}
for _, c in ipairs(Config.Curios) do curioOf[c.item] = c end
for i, t in ipairs(Config.Trinkets) do trinketOf[t.item] = t end

---------------------------------------------------------------------------
-- the day's trinkets: the same spots for everyone, picked from the day number (so a restart keeps them)
---------------------------------------------------------------------------
local spots = {}
CreateThread(function()   -- hiding places: round the real camps and shacks of the map (sb_bounties hideouts), and a few town edges
    local f = LoadResourceFile('sb_bounties', 'config.lua') or ''
    for x, y, z in f:gmatch('{%s*x%s*=%s*(%-?[%d%.]+),%s*y%s*=%s*(%-?[%d%.]+),%s*z%s*=%s*(%-?[%d%.]+)%s*}') do spots[#spots + 1] = vector3(tonumber(x), tonumber(y), tonumber(z)) end
    for _, s in ipairs(Config.PeddlerSpots) do spots[#spots + 1] = vector3(s.at.x, s.at.y, s.at.z) end
end)
local function rng(seed) local s = seed % 2147483647 if s <= 0 then s = s + 2147483646 end return function() s = (s * 16807) % 2147483647 return (s - 1) / 2147483646 end end
local function pickTrinket(r)
    local total = 0 for _, t in ipairs(Config.Trinkets) do total = total + t.weight end
    local x = r() * total
    for i, t in ipairs(Config.Trinkets) do x = x - t.weight if x <= 0 then return i end end
    return 1
end
local function hide(d)
    eggs = {}
    if #spots == 0 then return end
    local r = rng(d * 7919 + 104729)
    local used = {}
    for i = 1, Config.PerDay do
        local k, tries = math.floor(r() * #spots) + 1, 0
        while used[k] and tries < 20 do k, tries = math.floor(r() * #spots) + 1, tries + 1 end
        used[k] = true
        local c, a, dist = spots[k], r() * math.pi * 2, 6 + r() * 22
        eggs[i] = { x = c.x + math.cos(a) * dist, y = c.y + math.sin(a) * dist, z = c.z, t = pickTrinket(r), found = false }
    end
    for _, row in ipairs(MySQL.query.await('SELECT idx FROM sb_trinkets_found WHERE day = ?', { d }) or {}) do if eggs[row.idx] then eggs[row.idx].found = true end end
    MySQL.update('DELETE FROM sb_trinkets_found WHERE day < ?', { d - 2 })
    print(('[sb_trinkets] day %d: %d trinkets hidden'):format(d, #eggs))
end

-- each player hears only of the trinkets near them
local function nearList(src)
    local p = pos(src)
    local out = {}
    if not p then return out end
    for i, e in ipairs(eggs) do
        if not e.found and flat(p, e) < Config.SeeFrom then
            local t = Config.Trinkets[e.t]
            out[#out + 1] = { i = i, x = e.x, y = e.y, z = e.z, prop = t.prop }
        end
    end
    return out
end
CreateThread(function()
    while not ready do Wait(1000) end
    local sent = {}
    while true do
        local d = math.floor(os.time() / 86400)
        if d ~= day then day = d hide(d) sent = {} end
        for _, s in ipairs(GetPlayers()) do
            s = tonumber(s)
            local list = nearList(s)
            local key = json.encode(list)
            if sent[s] ~= key then sent[s] = key TriggerClientEvent('sb_trinkets:near', s, list) end
        end
        for s in pairs(sent) do if not GetPlayerName(s) then sent[s] = nil end end
        Wait(4000)
    end
end)

RegisterNetEvent('sb_trinkets:take', function(i)
    local src = source
    i = math.tointeger(tonumber(i))
    local e = i and eggs[i]
    local p = pos(src)
    if not ready or busy[src] or not e or e.found or not p or not cidOf(src) then return end
    if flat(p, e) > Config.Reach + 2.5 or math.abs(p.z - e.z) > 25 then return end
    local t = Config.Trinkets[e.t]
    if not Inv:canCarryItem(src, t.item, 1) then return tell(src, 'Your satchel is too full to take it.') end
    busy[src] = true
    e.found = true
    MySQL.insert('INSERT IGNORE INTO sb_trinkets_found (day, idx, cid) VALUES (?,?,?)', { day, i, cidOf(src) })
    Inv:addItem(src, t.item, 1)
    busy[src] = nil
    tell(src, ('You found a %s! The travelling peddler might be interested.'):format(t.label), 8000)
    print(('[sb_trinkets] char %s found %s (%d of today)'):format(cidOf(src), t.item, i))
end)

---------------------------------------------------------------------------
-- the travelling peddler
---------------------------------------------------------------------------
local function peddlerSlot() return math.floor(os.time() / (Config.Peddler.hours * 3600)) end
local function placePeddler(announce)
    local slot = peddlerSlot()
    if slot == peddler.slot then return end
    local r = rng(slot * 6271 + 31)
    local k = math.floor(r() * #Config.PeddlerSpots) + 1
    if peddler.k == k then k = k % #Config.PeddlerSpots + 1 end              -- never twice running in the same place
    peddler = { slot = slot, k = k, at = Config.PeddlerSpots[k].at, name = Config.PeddlerSpots[k].name }
    TriggerClientEvent('sb_trinkets:peddler', -1, { x = peddler.at.x, y = peddler.at.y, z = peddler.at.z, h = peddler.at.w })
    if announce then
        for _, s in ipairs(GetPlayers()) do tell(tonumber(s), ('Word around the territory: a travelling peddler of curiosities has set up near %s.'):format(peddler.name), 9000) end
    end
    print(('[sb_trinkets] the peddler is near %s'):format(peddler.name))
end
local function atPeddler(src) local p = pos(src) return p and peddler.at and #(p - vector3(peddler.at.x, peddler.at.y, peddler.at.z)) < Config.Peddler.reach + 2.5 end
local function creditOf(cid)
    if credit[cid] == nil then local r = MySQL.single.await('SELECT credit FROM sb_trinkets_credit WHERE cid = ?', { cid }) credit[cid] = r and r.credit or 0 end
    return credit[cid]
end
local function setCredit(cid, n) credit[cid] = n MySQL.insert('INSERT INTO sb_trinkets_credit (cid, credit) VALUES (?,?) ON DUPLICATE KEY UPDATE credit = VALUES(credit)', { cid, n }) end
local function view(src)
    local cid = cidOf(src)
    local have, curios = {}, {}
    for _, t in ipairs(Config.Trinkets) do
        local n = Inv:getItemCount(src, nil, t.item) or 0
        if n > 0 then have[#have + 1] = { item = t.item, label = t.label, n = n, value = t.value } end
    end
    for _, c in ipairs(Config.Curios) do curios[#curios + 1] = { item = c.item, label = c.label, cost = c.cost, gold = c.gold, n = Inv:getItemCount(src, nil, c.item) or 0 } end
    return { credit = creditOf(cid), have = have, curios = curios, where = peddler.name }
end
local function refresh(src) TriggerClientEvent('sb_trinkets:shop', src, view(src)) end
RegisterNetEvent('sb_trinkets:open', function() local src = source if ready and atPeddler(src) and cidOf(src) then refresh(src) end end)

RegisterNetEvent('sb_trinkets:trade', function(action, item)
    local src = source
    local cid = cidOf(src)
    if not ready or busy[src] or not cid or not atPeddler(src) or type(action) ~= 'string' or type(item) ~= 'string' then return end
    busy[src] = true
    local function done(msg) busy[src] = nil if msg then tell(src, msg, 7000) end refresh(src) end
    if action == 'give' then                              -- hand over every trinket of a kind for trade credit
        local t = trinketOf[item]
        local n = t and (Inv:getItemCount(src, nil, item) or 0) or 0
        if n < 1 then return done() end
        if Inv:subItem(src, item, n) == false then return done() end
        setCredit(cid, creditOf(cid) + n * t.value)
        print(('[sb_trinkets] char %s traded %d %s for %d credit'):format(cid, n, item, n * t.value))
        return done(('The peddler takes your %d %s: %d trade credit.'):format(n, t.label, n * t.value))
    elseif action == 'buy' then                           -- a curiosity for trade credit
        local c = curioOf[item]
        if not c then return done() end
        if creditOf(cid) < c.cost then return done(('That costs %d trade credit.'):format(c.cost)) end
        if not Inv:canCarryItem(src, item, 1) then return done('Your satchel is too full.') end
        setCredit(cid, creditOf(cid) - c.cost)
        Inv:addItem(src, item, 1)
        print(('[sb_trinkets] char %s got %s for %d credit'):format(cid, item, c.cost))
        return done(('The peddler hands you the %s.'):format(c.label))
    elseif action == 'cash' then                          -- sell a curiosity back for gold
        local c = curioOf[item]
        local ch = charOf(src)
        if not c or not ch or (Inv:getItemCount(src, nil, item) or 0) < 1 then return done() end
        if Inv:subItem(src, item, 1) == false then return done() end
        ch.addCurrency(1, c.gold)
        print(('[sb_trinkets] char %s cashed %s for %d gold'):format(cid, item, c.gold))
        return done(('The peddler pays you %d gold for the %s.'):format(c.gold, c.label))
    end
    done()
end)

RegisterNetEvent('sb_trinkets:hello', function()
    local src = source
    if peddler.at then
        TriggerClientEvent('sb_trinkets:peddler', src, { x = peddler.at.x, y = peddler.at.y, z = peddler.at.z, h = peddler.at.w })
        SetTimeout(20000, function() if GetPlayerName(src) then tell(src, ('Word around the territory: a travelling peddler of curiosities is near %s.'):format(peddler.name), 9000) end end)
    end
end)
AddEventHandler('playerDropped', function() busy[source] = nil end)

-- admins: /trinkets  (where today's are, and the peddler)  |  /trinkets move (send the peddler on)
RegisterCommand('trinkets', function(src, args)
    if src ~= 0 and not isAdmin(src) then return end
    local function say(m) if src == 0 then print(m) else tell(src, m, 10000) end end
    if args[1] == 'move' then peddler.slot = -1 placePeddler(true) return say('The peddler moved to ' .. peddler.name .. '.') end
    local left = 0 for _, e in ipairs(eggs) do if not e.found then left = left + 1 end end
    say(('%d of %d trinkets still hidden today. The peddler is near %s.'):format(left, #eggs, peddler.name or '?'))
    if src ~= 0 then
        local p = pos(src)
        local best, bd for _, e in ipairs(eggs) do if not e.found then local d = flat(p, e) if not bd or d < bd then best, bd = e, d end end end
        if best then say(('The nearest hidden one is %d m away.'):format(math.floor(bd))) end
    end
end, false)

MySQL.ready(function()
    MySQL.query.await('CREATE TABLE IF NOT EXISTS sb_trinkets_found (day INT NOT NULL, idx INT NOT NULL, cid INT NOT NULL, PRIMARY KEY (day, idx))')
    MySQL.query.await('CREATE TABLE IF NOT EXISTS sb_trinkets_credit (cid INT PRIMARY KEY, credit INT NOT NULL DEFAULT 0)')
    while #spots == 0 do Wait(200) end
    ready = true
    placePeddler(false)
    print(('[sb_trinkets] ready: %d hiding places, %d trinkets a day, %d curiosities, peddler moves every %d hours'):format(#spots, Config.PerDay, #Config.Curios, Config.Peddler.hours))
    while true do Wait(60000) placePeddler(true) end
end)

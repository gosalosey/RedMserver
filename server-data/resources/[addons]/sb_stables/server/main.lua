-- Stables (server). Every price, every horse and every step of the bond is decided here; clients only ask.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory

local owned   = {}      -- cid -> { [id] = ride }
local tack    = {}      -- cid -> { [hash] = true }
local out     = {}      -- src -> { horse = {...}, wagon = {...} }: what stands in the world
local offers  = {}      -- ride id -> { from = cid, to = cid, price, till, name, toName }
local busy, last = {}, {}
local openBy  = {}      -- src -> inventory id
local ready   = false

local function tell(src, msg) if src and msg then Core.NotifyRightTip(src, msg, 5000) end end
local function charOf(src) local u = Core.getUser(src); return u and u.getUsedCharacter or nil end
local function cidOf(src) local c = charOf(src); return c and tonumber(c.charIdentifier) or nil end
local function srcOf(cid) for _, s in ipairs(GetPlayers()) do s = tonumber(s); if cidOf(s) == cid then return s end end end
local function nameOf(src) local c = charOf(src); return c and ((c.firstname or '') .. ' ' .. (c.lastname or '')) or 'Someone' end
local function whole(v) v = tonumber(v); return v and v == math.floor(v) and v > -2 ^ 53 and v < 2 ^ 53 and math.tointeger(v) or nil end
local function posOf(src) local p = GetPlayerPed(src); return p and p ~= 0 and GetEntityCoords(p) or nil end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function dollars(v) return ('$%.2f'):format(v) end
local function kindOf(r) return Rules.isWagon(r.type) and 'wagon' or 'horse' end

---------------------------------------------------------------------------
-- what people own (the old `stables` table, with a few more columns)
---------------------------------------------------------------------------
local function decode(s) local ok, v = pcall(json.decode, s or ''); return ok and type(v) == 'table' and v or {} end
local function cleanGear(g)                              -- only tack that exists, one of each kind
    local t = {}
    for _, hash in pairs(g) do
        hash = whole(hash)
        local e = hash and Rules.tack[hash]
        if e then t[e.cat] = hash end
    end
    return t
end
local function read(row)
    return { id = row.id, name = row.name, model = row.modelname, type = row.type, xp = math.max(0, row.xp or 0), gear = cleanGear(decode(row.gear)),
        active = row.isDefault == 1 or row.isDefault == true, gender = row.gender == 'mare' and 'mare' or 'stallion', paid = row.paid,
        health = row.health or 100, stamina = row.stamina or 100, rest = row.rest_until or 0, stored = row.stored_at or 0, metres = 0 }
end
local SAVE = 'UPDATE stables SET xp = ?, health = ?, stamina = ?, rest_until = ?, stored_at = ? WHERE id = ?'
local function values(r) return { r.xp, r.health, r.stamina, r.rest, r.stored, r.id } end
local function save(r) r.dirty = nil; MySQL.update(SAVE, values(r)) end
local KEEP = { 'metres', 'brushAt', 'feedAt' }           -- known only here, not in the database
local function load(cid, fresh)
    if owned[cid] and not fresh then return owned[cid] end
    local old = owned[cid] or {}
    for _, r in pairs(old) do if r.dirty then r.dirty = nil; MySQL.update.await(SAVE, values(r)) end end
    local rows = MySQL.query.await('SELECT * FROM stables WHERE charidentifier = ?', { cid }) or {}
    local mine = MySQL.query.await('SELECT complements FROM horse_complements WHERE charidentifier = ?', { cid }) or {}
    local t = {}
    for _, row in ipairs(rows) do
        local r, was = read(row), old[row.id]
        if was then                                      -- keep the same table: the horse may be out in the world
            if was.dirty then r.xp, r.health, r.stamina = was.xp, was.health, was.stamina end      -- it moved on while we were reading
            for _, k in ipairs(KEEP) do r[k] = was[k] end
            r.dirty = was.dirty
            for k in pairs(was) do was[k] = nil end
            for k, v in pairs(r) do was[k] = v end
            r = was
        end
        t[r.id] = r
    end
    local own = {}
    for _, hash in pairs(decode(mine[1] and mine[1].complements)) do hash = whole(hash); if hash and Rules.tack[hash] then own[hash] = true end end
    for _, r in pairs(t) do for _, hash in pairs(r.gear) do own[hash] = true end end
    owned[cid], tack[cid] = t, own
    return t
end
local function saveTack(cid)
    local l = {}
    for hash in pairs(tack[cid]) do l[#l + 1] = hash end
    table.sort(l)
    MySQL.query.await('INSERT INTO horse_complements (identifier, charidentifier, complements) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE complements = VALUES(complements)', { tostring(cid), cid, json.encode(l) })
end
local function count(cid, kind) local n = 0; for _, r in pairs(load(cid)) do if kindOf(r) == kind then n = n + 1 end end return n end
local function activeOf(cid, kind)
    local first
    for _, r in pairs(load(cid)) do
        if kindOf(r) == kind then
            if r.active then return r end
            if not first or r.id < first.id then first = r end
        end
    end
    return first                                         -- none chosen yet (one given by an admin): the first
end
local function setActive(cid, ride)
    for _, r in pairs(owned[cid]) do
        if kindOf(r) == kindOf(ride) and r.active ~= (r.id == ride.id) then
            r.active = r.id == ride.id
            MySQL.update.await('UPDATE stables SET isDefault = ? WHERE id = ?', { r.active and 1 or 0, r.id })
        end
    end
end

---------------------------------------------------------------------------
-- saddlebags and wagon boxes
---------------------------------------------------------------------------
local function invId(r) return 'sb_ride_' .. r.id end
local function ensureInv(r)
    local id, room = invId(r), Rules.cargo(r.type, r.model, r.xp)
    if Inv:isCustomInventoryRegistered(id) then Inv:updateCustomInventorySlots(id, room)
    else
        Inv:registerInventory({ id = id, name = r.name, limit = room, acceptWeapons = true, shared = true, ignoreItemStackLimit = true,
            whitelistItems = false, UsePermissions = false, UseBlackList = false, whitelistWeapons = false })
    end
    return id
end
local function loaded(r)                                 -- anything in it? asks the inventory and the database
    local id = invId(r)
    if GetResourceState('sb_wagonwork') == 'started' and (tonumber(exports.sb_wagonwork:HuntLoad(r.id)) or 0) > 0 then return true end      -- game on the hunting wagon
    for _, v in pairs(openBy) do if v == id then return true end end
    if Inv:isCustomInventoryRegistered(id) then
        local i, w = Inv:getCustomInventoryItems(id), Inv:getCustomInventoryWeapons(id)
        if (type(i) == 'table' and next(i)) or (type(w) == 'table' and next(w)) then return true end
    end
    local n = MySQL.scalar.await('SELECT (SELECT COUNT(*) FROM character_inventories WHERE inventory_type = ?) + (SELECT COUNT(*) FROM loadout WHERE curr_inv = ?)', { id, id })
    return (tonumber(n) or 0) > 0
end

---------------------------------------------------------------------------
-- out in the world
---------------------------------------------------------------------------
local function entityOf(o)
    if not o or not o.net then return nil end
    local e = NetworkGetEntityFromNetworkId(o.net)
    return e and e ~= 0 and DoesEntityExist(e) and e or nil
end
local function putAway(src, kind)                        -- back to the stable
    local o = out[src] and out[src][kind]
    if not o then return end
    out[src][kind] = nil
    local e = entityOf(o)
    if e then DeleteEntity(e) end
    o.ride.stored = os.time()
    save(o.ride)
    TriggerClientEvent('sb_stables:gone', src, kind, o.ride.id)
end
local function isOut(id) for src, o in pairs(out) do for kind, v in pairs(o) do if v.ride.id == id then return src, kind end end end end
local function recall(id) local s, k = isOut(id); if s then putAway(s, k) end end

local function view(r)
    local l, into, need = Rules.level(r.xp)
    local t, c = Rules.worth(r.type, r.model, r.xp, r.paid)
    local e = Rules.entry(r.type, r.model)
    return { id = r.id, kind = kindOf(r), name = r.name, model = r.model, breed = e and (e.breedName or e.name) or 'Unknown breed', coat = e and e.coat or nil, class = e and e.kind or nil,
        gender = r.gender, gear = r.gear, active = r.active, xp = r.xp, level = l, into = into, need = need, trade = t, cash = c, rest = math.max(0, r.rest - os.time()),
        out = isOut(r.id) ~= nil, health = r.health, stamina = r.stamina, cargo = Rules.cargo(r.type, r.model, r.xp) }
end
local function addXp(src, r, n, why)
    local before = Rules.level(r.xp)
    r.xp, r.dirty = math.min(r.xp + n, Config.Levels[#Config.Levels].xp), true
    local up = Rules.level(r.xp) > before
    if up then
        save(r)
        if Inv:isCustomInventoryRegistered(invId(r)) then Inv:updateCustomInventorySlots(invId(r), Rules.cargo(r.type, r.model, r.xp)) end
    end
    if up or why then TriggerClientEvent('sb_stables:bond', src, view(r), up, why and n or 0) end
end

-- distance together, measured on the server: rider and horse side by side and moving
local STEP = 5
CreateThread(function()
    local n = 0
    while true do
        Wait(STEP * 1000)
        n = n + 1
        for src, o in pairs(out) do
            local h = o.horse
            local e, me = entityOf(h), h and posOf(src)
            if e and me and not h.down then
                local at = GetEntityCoords(e)
                if h.last and flat(at, me) < 4.0 then
                    local d = flat(at, h.last)
                    if d > 1.0 and d < 28.0 * STEP then  -- faster than any horse: it was moved, not ridden
                        local r = h.ride
                        r.metres = r.metres + d
                        local xp = math.floor(r.metres / Config.Bond.metresPerXp)
                        if xp > 0 then
                            r.metres = r.metres - xp * Config.Bond.metresPerXp
                            addXp(src, r, xp)
                        end
                    end
                end
                h.last = at
            end
            if n % 12 == 0 then for _, v in pairs(o) do if v.ride.dirty then save(v.ride) end end end
        end
    end
end)

---------------------------------------------------------------------------
-- at the stable
---------------------------------------------------------------------------
local function stableAt(src)
    local me = posOf(src)
    for i, s in ipairs(Config.Stables) do if s.open ~= false and me and flat(me, { x = s.door[1], y = s.door[2] }) < 14.0 then return s, i end end
end
local function state(src)
    local cid, char = cidOf(src), charOf(src)
    local s = { money = char.money, rides = {}, tack = {}, offers = {}, sent = {}, near = {} }
    for _, r in pairs(load(cid)) do s.rides[#s.rides + 1] = view(r) end
    table.sort(s.rides, function(a, b) return a.id < b.id end)
    for hash in pairs(tack[cid]) do s.tack[#s.tack + 1] = hash end
    for id, o in pairs(offers) do
        local r = owned[o.from] and owned[o.from][id]
        if os.time() > o.till or not r then offers[id] = nil
        elseif o.to == cid then local v = view(r); v.price, v.from = o.price, o.name; s.offers[#s.offers + 1] = v
        elseif o.from == cid then s.sent[#s.sent + 1] = { id = id, price = o.price, to = o.toName } end
    end
    local me = posOf(src)
    for _, p in ipairs(GetPlayers()) do
        p = tonumber(p)
        local at = p ~= src and cidOf(p) and posOf(p)
        if at and flat(me, at) < 25.0 then s.near[#s.near + 1] = { id = p, name = nameOf(p) } end
    end
    return s
end
local function pay(src, price)                           -- less than nothing: the player gets it
    local c = charOf(src)
    if not c then return false end
    if price > 0 then
        if (c.money or 0) + 1e-6 < price then return false end
        c.removeCurrency(0, price)
        if GetResourceState('sb_business') == 'started' then pcall(function() exports.sb_business:NpcSaleAt('stable', src, price) end) end
    elseif price < 0 then c.addCurrency(0, -price) end
    return true
end
local function mine(cid, id, kind)
    id = whole(id)
    local r = id and load(cid)[id]
    if r and (not kind or kindOf(r) == kind) then return r end
end
local FULL = ' is still carrying your things. Empty it first.'

local act = {}                                           -- each: function(src, cid, data, stable) -> ok, message, id
function act.buy(src, cid, d, stable)
    local kind = d.kind == 'wagon' and 'wagon' or 'horse'
    local e = type(d.model) == 'string' and Rules.sold(stable, kind, d.model)
    if not e then return false, 'That is not for sale here.' end
    local name = Rules.name(d.name)
    if not name then return false, 'Please give it a name of at least 2 letters.' end
    local old = d.trade and mine(cid, d.trade, kind) or nil
    if d.trade and not old then return false, 'You cannot trade that in.' end
    local have, max = count(cid, kind), kind == 'horse' and Config.MaxHorses or Config.MaxWagons
    if not old and have >= max then return false, ('You already own %d. Trade one in, or sell one first.'):format(max) end
    if old and loaded(old) then return false, old.name .. FULL end
    local due = old and Rules.difference(e.price, (Rules.worth(old.type, old.model, old.xp, old.paid))) or e.price
    if due > 0 and not pay(src, due) then return false, ('You need %s for that.'):format(dollars(due)) end
    if old then recall(old.id) end
    local ok, id = pcall(MySQL.insert.await, 'INSERT INTO stables (identifier, charidentifier, name, modelname, type, gear, isDefault, gender, paid, xp) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, 0)',
        { charOf(src).identifier or '', cid, name, e.model, kind == 'horse' and 'horse' or 'cart', '{}', d.gender == 'mare' and 'mare' or 'stallion', e.price })
    if not ok or not id then
        if due > 0 then pay(src, -due) end
        return false, 'That could not be written down. Nothing was paid.'
    end
    if old then
        if MySQL.update.await('DELETE FROM stables WHERE id = ? AND charidentifier = ?', { old.id, cid }) ~= 1 then
            MySQL.update.await('DELETE FROM stables WHERE id = ?', { id })
            if due > 0 then pay(src, -due) end
            load(cid, true)
            return false, 'That trade did not work out. Nothing was paid.'
        end
        owned[cid][old.id], offers[old.id] = nil, nil
        if due < 0 then pay(src, due) end
    end
    load(cid, true)
    if owned[cid][id] and (have == 0 or (old and (old.active or have == 1))) then setActive(cid, owned[cid][id]) end
    if kind == 'horse' and have == 0 then
        for _, k in ipairs(Config.FirstHorseKit) do if Inv:canCarryItem(src, k[1], k[2]) then Inv:addItem(src, k[1], k[2]) end end
    end
    return true, old and ('%s is yours. %s stays here.'):format(name, old.name) or ('%s is yours!'):format(name), id
end
function act.sell(src, cid, d)
    local r = mine(cid, d.id)
    if not r then return false end
    if loaded(r) then return false, r.name .. FULL end
    local _, cash = Rules.worth(r.type, r.model, r.xp, r.paid)
    recall(r.id)
    if MySQL.update.await('DELETE FROM stables WHERE id = ? AND charidentifier = ?', { r.id, cid }) ~= 1 then return false, 'That did not work out.' end
    owned[cid][r.id], offers[r.id] = nil, nil
    pay(src, -cash)
    local nxt = r.active and activeOf(cid, kindOf(r))
    if nxt then setActive(cid, nxt) end
    return true, ('You sold %s for %s.'):format(r.name, dollars(cash))
end
function act.active(src, cid, d)
    local r = mine(cid, d.id)
    if not r then return false end
    local kind = kindOf(r)
    local o = out[src] and out[src][kind]
    if o and o.ride.id ~= r.id then putAway(src, kind) end
    setActive(cid, r)
    return true, r.name .. (kind == 'horse' and ' will come when you whistle (H).' or ' comes when you send for it (J).')
end
function act.rename(_, cid, d)
    local r, name = mine(cid, d.id), Rules.name(d.name)
    if not r then return false end
    if not name then return false, 'Please use at least 2 letters.' end
    MySQL.update.await('UPDATE stables SET name = ? WHERE id = ? AND charidentifier = ?', { name, r.id, cid })
    r.name = name
    return true, 'From now on: ' .. name .. '.'
end
function act.vet(src, cid, d)
    local r = mine(cid, d.id, 'horse')
    if not r or r.rest <= os.time() then return false end
    if not pay(src, Config.VetPrice) then return false, ('The vet asks %s.'):format(dollars(Config.VetPrice)) end
    r.rest, r.health, r.stamina = 0, 100, 100
    save(r)
    return true, r.name .. ' is back on its feet.'
end
local function saveGear(src, r)
    MySQL.update.await('UPDATE stables SET gear = ? WHERE id = ?', { next(r.gear) and json.encode(r.gear) or '{}', r.id })
    if isOut(r.id) == src then TriggerClientEvent('sb_stables:gear', src, r.id, r.gear) end
end
function act.fit(src, cid, d)                            -- put tack on, paying for it once
    local r, hash = mine(cid, d.id, 'horse'), whole(d.hash)
    local e = hash and Rules.tack[hash]
    if not r or not e then return false end
    local msg = 'Fitted.'
    if not tack[cid][hash] then
        if not pay(src, e.price) then return false, ('That costs %s.'):format(dollars(e.price)) end
        tack[cid][hash] = true
        if not pcall(saveTack, cid) then
            tack[cid][hash] = nil
            pay(src, -e.price)
            return false, 'That could not be written down. Nothing was paid.'
        end
        msg = ('%s bought for %s. You can use it on any of your horses.'):format(e.name, dollars(e.price))
    end
    r.gear[e.cat] = hash
    saveGear(src, r)
    return true, msg
end
function act.strip(src, cid, d)
    local r = mine(cid, d.id, 'horse')
    if not r or type(d.cat) ~= 'string' or not r.gear[d.cat] then return false end
    r.gear[d.cat] = nil
    saveGear(src, r)
    return true, 'Taken off. It stays in your tack room.'
end
function act.supply(src, _, d)
    local n, item = whole(d.count), nil
    for _, s in ipairs(Config.Supplies) do if s.item == d.item then item = s end end
    if not item or not n or n < 1 or n > 20 then return false end
    if not Inv:canCarryItem(src, item.item, n) then return false, 'Your satchel is full.' end
    local price = item.price * n
    if not pay(src, price) then return false, ('That costs %s.'):format(dollars(price)) end
    if Inv:addItem(src, item.item, n) == false then pay(src, -price); return false, 'That did not work out. Nothing was paid.' end
    return true, ('%d x %s for %s.'):format(n, item.label, dollars(price))
end
-- between players: both at the stable
function act.offer(src, cid, d)
    local r, to, price = mine(cid, d.id), whole(d.to), whole(d.price)
    local other = to and to ~= src and cidOf(to)
    if not r or not other or not price or price < 0 or price > Config.MaxAsk then return false, 'Pick someone nearby and a price in whole dollars.' end
    local a, b = posOf(src), posOf(to)
    if not a or not b or flat(a, b) > 30.0 then return false, 'They are too far away.' end
    if loaded(r) then return false, r.name .. FULL end
    offers[r.id] = { from = cid, to = other, price = price, till = os.time() + 600, name = nameOf(src), toName = nameOf(to) }
    tell(to, ('%s offers you %s for %s. Open the stable and look under Offers.'):format(nameOf(src), r.name, dollars(price)))
    TriggerClientEvent('sb_stables:refresh', to)
    return true, ('Offered to %s.'):format(nameOf(to))
end
function act.withdraw(_, cid, d)
    local id = whole(d.id)
    local o = id and offers[id]
    if not o or o.from ~= cid then return false end
    offers[id] = nil
    return true, 'Offer taken back.'
end
function act.decline(_, cid, d)
    local id = whole(d.id)
    local o = id and offers[id]
    if not o or o.to ~= cid then return false end
    offers[id] = nil
    local s = srcOf(o.from)
    if s then tell(s, 'Your offer was turned down.'); TriggerClientEvent('sb_stables:refresh', s) end
    return true, 'Turned down.'
end
function act.accept(src, cid, d)
    local id = whole(d.id)
    local o = id and offers[id]
    local r = o and owned[o.from] and owned[o.from][id]
    if not o or o.to ~= cid or not r or os.time() > o.till then return false, 'That offer is gone.' end
    if whole(d.price) ~= o.price then return false, 'The price has changed. Look again.' end
    local seller, kind = srcOf(o.from), kindOf(r)
    if not seller or busy[seller] then return false, 'The seller is not here right now.' end
    if count(cid, kind) >= (kind == 'horse' and Config.MaxHorses or Config.MaxWagons) then return false, 'You have no room for another one.' end
    busy[seller] = true                                  -- nothing else happens to it meanwhile
    local good, ok, msg = pcall(function()
        if loaded(r) then return false, 'It is still carrying the seller\'s things.' end
        if not pay(src, o.price) then return false, ('You need %s for that.'):format(dollars(o.price)) end
        offers[id] = nil
        recall(id)
        if r.dirty then r.dirty = nil; MySQL.update.await(SAVE, values(r)) end
        if MySQL.update.await('UPDATE stables SET charidentifier = ?, identifier = ?, isDefault = 0 WHERE id = ? AND charidentifier = ?', { cid, charOf(src).identifier or '', id, o.from }) ~= 1 then
            pay(src, -o.price)
            return false, 'That did not work out. Nothing was paid.'
        end
        owned[o.from][id] = nil
        pay(seller, -o.price)
        local nxt = r.active and activeOf(o.from, kind)
        if nxt then setActive(o.from, nxt) end
        load(cid, true)
        if count(cid, kind) == 1 and owned[cid][id] then setActive(cid, owned[cid][id]) end
        return true, r.name .. ' is yours.'
    end)
    busy[seller] = nil
    if not good then error(ok) end
    if ok then
        tell(seller, ('%s bought %s for %s.'):format(nameOf(src), r.name, dollars(o.price)))
        TriggerClientEvent('sb_stables:refresh', seller)
    end
    return ok, msg, ok and id or nil
end

-- one thing at a time for each player
local function tooSoon(src, what, gap)                   -- each kind of thing has its own pause
    local now, t = GetGameTimer(), last[src] or {}
    last[src] = t
    if (t[what] or -1e9) + gap > now then return true end
    t[what] = now
end
local function guarded(src, what, gap, f)
    if not ready or busy[src] or tooSoon(src, what, gap) then return false end
    busy[src] = true
    local ok, err = pcall(f)
    busy[src] = nil
    if not ok then print('^1[sb_stables] ' .. tostring(err) .. '^0') end
    return ok
end
RegisterNetEvent('sb_stables:do', function(what, d, req)
    local src = source
    local f = type(what) == 'string' and act[what]
    local ok, msg, id
    d = type(d) == 'table' and d or {}
    local ran = guarded(src, 'do', 250, function()
        local cid, stable = cidOf(src), stableAt(src)
        if not cid then return end
        if not stable then msg = 'You are too far from the stable.'; return end
        load(cid, what == 'open')
        if what == 'open' then ok = true elseif f then ok, msg, id = f(src, cid, d, stable) end
    end)
    local s = ran and cidOf(src) and posOf(src) and state(src) or nil
    TriggerClientEvent('sb_stables:done', src, req, ok == true, not ran and 'One moment, then try again.' or msg, s, id)
end)

---------------------------------------------------------------------------
-- calling, riding, caring
---------------------------------------------------------------------------
-- J with more than one wagon: the player picks which one comes
RegisterNetEvent('sb_stables:wagonList', function()
    local src = source
    local cid = cidOf(src)
    if not cid then return end
    local list = {}
    for _, r in pairs(load(cid)) do
        if kindOf(r) == 'wagon' then
            local e = Rules.entry('cart', r.model)
            list[#list + 1] = { id = r.id, name = r.name, kind = e and e.name or r.model, active = r.active == true }
        end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    TriggerClientEvent('sb_stables:wagonList', src, list)
end)
RegisterNetEvent('sb_stables:call', function(kind, pick)
    local src = source
    kind = kind == 'wagon' and 'wagon' or 'horse'
    pick = whole(pick)
    guarded(src, 'call', 1500, function()
        local cid = cidOf(src)
        if not cid then return end
        if kind == 'wagon' and pick then                  -- the one picked, if it really is one of theirs
            local w = load(cid)[pick]
            if w and kindOf(w) == 'wagon' then setActive(cid, w) end
        end
        local r = activeOf(cid, kind)
        if not r then return tell(src, kind == 'horse' and 'You do not own a horse yet. Visit a stable.' or 'You do not own a wagon yet. Visit a stable.') end
        local left = r.rest - os.time()
        if left > 0 then return tell(src, ('%s is hurt and needs %d more seconds of rest.'):format(r.name, left)) end
        putAway(src, kind)
        if r.rest > 0 then r.rest, r.health, r.stamina = 0, 60, 60
        elseif r.stored > 0 and os.time() - r.stored > Config.RefreshMinutes * 60 then r.health, r.stamina = 100, 100 end
        out[src] = out[src] or {}
        out[src][kind] = { ride = r }
        TriggerClientEvent('sb_stables:spawn', src, view(r))
    end)
end)
RegisterNetEvent('sb_stables:spawned', function(id, net)
    local src = source
    id, net = whole(id), whole(net)
    if not id or not net then return end
    for _ = 1, 20 do                                     -- it takes a moment until the server knows it
        local o
        for _, v in pairs(out[src] or {}) do if v.ride.id == id then o = v end end
        if not o or o.net then return end
        local e = NetworkGetEntityFromNetworkId(net)
        if e and e ~= 0 and DoesEntityExist(e) then
            if (GetEntityModel(e) & 0xFFFFFFFF) ~= (joaat(o.ride.model) & 0xFFFFFFFF) or NetworkGetEntityOwner(e) ~= src then return end
            for _, t in pairs(out) do for _, v in pairs(t) do if v.net == net then return end end end
            o.net = net
            if kindOf(o.ride) == 'wagon' then Entity(e).state:set('fksOwner', src, true); Entity(e).state:set('fksWagon', true, true) end      -- freight jobs accept it
            return
        end
        Wait(250)
    end
end)
RegisterNetEvent('sb_stables:home', function(kind) local src = source; if kind == 'horse' or kind == 'wagon' then putAway(src, kind) end end)
RegisterNetEvent('sb_stables:cores', function(h, s)      -- how it feels; only ever matters to its owner
    local o = out[source] and out[source].horse
    h, s = whole(h), whole(s)
    if not o or not h or not s then return end
    o.ride.health, o.ride.stamina, o.ride.dirty = math.max(5, math.min(100, h)), math.max(5, math.min(100, s)), true
end)
RegisterNetEvent('sb_stables:down', function()
    local src = source
    local o = out[src] and out[src].horse
    if not o or o.down then return end
    o.down = true
    local r, secs = o.ride, Config.RestSeconds
    if Rules.perks((Rules.level(r.xp))).tough then secs = secs // 2 end
    r.rest = os.time() + secs
    save(r)
    tell(src, ('%s is hurt! It needs %d seconds of rest, or a vet at the stable (%s).'):format(r.name, secs, dollars(Config.VetPrice)))
    SetTimeout(15000, function() if out[src] and out[src].horse == o then putAway(src, 'horse') end end)
end)
local function beside(src, o, reach)
    local e, me = entityOf(o), posOf(src)
    return e ~= nil and me ~= nil and flat(GetEntityCoords(e), me) < reach
end
RegisterNetEvent('sb_stables:care', function(what)
    local src = source
    if what ~= 'brush' and what ~= 'feed' then return end
    guarded(src, 'care', 1000, function()
        local o = out[src] and out[src].horse
        if not o or o.down or not beside(src, o, 6.0) then return end
        local r, feed = o.ride, nil
        if what == 'brush' then
            if (Inv:getItemCount(src, nil, Config.BrushItem) or 0) < 1 then return tell(src, 'You need a horse brush. Stables sell them under Supplies.') end
        else
            for _, f in ipairs(Config.Feed) do if (Inv:getItemCount(src, nil, f.item) or 0) > 0 then feed = f; break end end
            if not feed then return tell(src, 'You have nothing to feed it. Stables sell feed under Supplies.') end
            if Inv:subItem(src, feed.item, 1) == false then return end
        end
        local b, key, h, s = Config.Bond[what], what .. 'At', feed and feed.health or 5, feed and feed.stamina or 5
        r.health, r.stamina, r.dirty = math.min(100, r.health + h), math.min(100, r.stamina + s), true
        TriggerClientEvent('sb_stables:care', src, what, h, s)
        if (r[key] or 0) + b.everyMinutes * 60 <= os.time() then r[key] = os.time(); addXp(src, r, b.xp, what) end
    end)
end)
RegisterNetEvent('sb_stables:cargo', function(kind)
    local src = source
    local o = out[src] and (kind == 'wagon' and out[src].wagon or kind == 'horse' and out[src].horse)
    if not o or not beside(src, o, 8.0) then return end
    guarded(src, 'cargo', 700, function()
        local id = ensureInv(o.ride)
        openBy[src] = id
        Inv:openInventory(src, id)
    end)
end)
RegisterNetEvent('vorp_inventory:Server:CloseCustomInventory', function() openBy[source] = nil end)
RegisterNetEvent('sb_stables:card', function()
    local src = source
    local cid = ready and cidOf(src)
    if not cid or tooSoon(src, 'card', 400) then return end
    local r = activeOf(cid, 'horse')
    if r then TriggerClientEvent('sb_stables:showCard', src, view(r)) else tell(src, 'You do not own a horse yet. Visit a stable.') end
end)

---------------------------------------------------------------------------
-- coming and going
---------------------------------------------------------------------------
local function leave(src)
    for _, kind in ipairs({ 'horse', 'wagon' }) do putAway(src, kind) end
    out[src], busy[src], last[src], openBy[src] = nil, nil, nil, nil
end
AddEventHandler('playerDropped', function() leave(source) end)
AddEventHandler('vorp:SelectedCharacter', function(src) src = tonumber(src); if src then leave(src) end end)      -- another character: the horse goes home
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for _, o in pairs(out) do for _, v in pairs(o) do local e = entityOf(v); if e then DeleteEntity(e) end; save(v.ride) end end
end)

CreateThread(function()
    for _, c in ipairs({ 'gender VARCHAR(10) DEFAULT NULL', 'paid INT DEFAULT NULL', 'health INT NOT NULL DEFAULT 100', 'stamina INT NOT NULL DEFAULT 100',
        'rest_until BIGINT NOT NULL DEFAULT 0', 'stored_at BIGINT NOT NULL DEFAULT 0' }) do
        MySQL.query.await('ALTER TABLE stables ADD COLUMN IF NOT EXISTS ' .. c)
    end
    -- what vorp_stables kept in saddlebags ("model_character") goes to the first such horse
    local rows, done = MySQL.query.await('SELECT id, modelname, charidentifier FROM stables ORDER BY id') or {}, {}
    for _, r in ipairs(rows) do
        local old = r.modelname .. '_' .. r.charidentifier
        if not done[old] then
            done[old] = true
            MySQL.update.await('UPDATE character_inventories SET inventory_type = ? WHERE inventory_type = ?', { 'sb_ride_' .. r.id, old })
            MySQL.update.await('UPDATE loadout SET curr_inv = ? WHERE curr_inv = ?', { 'sb_ride_' .. r.id, old })
        end
    end
    ready = true
    print(('[sb_stables] ready: %d horses and wagons in the stables'):format(#rows))
end)

exports('GetActiveHorse', function(src) local cid = cidOf(src); local r = cid and activeOf(cid, 'horse'); return r and view(r) or nil end)

-- for sb_wagonwork and sb_freight
exports('ActiveWagon', function(src)                     -- the wagon this player has out: { id, model, name, entity }
    local o = out[src] and out[src].wagon
    local e = entityOf(o)
    return e and { id = o.ride.id, model = o.ride.model:lower(), name = o.ride.name, entity = e } or nil
end)
exports('WagonBox', function(src)                        -- inventory id of its box; nil while somebody has it open
    local o = out[src] and out[src].wagon
    if not entityOf(o) then return nil end
    for s, v in pairs(openBy) do if v == invId(o.ride) and GetPlayerName(s) then return nil end end
    return ensureInv(o.ride)
end)
exports('Grant', function(src, kind, model, name)        -- a prize: goes to the stable even when that is full. Returns true when it is written down
    local cid, e = cidOf(src), Rules.entry(kind == 'wagon' and 'cart' or 'horse', model)
    if not ready or not cid or not e then return false end
    load(cid)
    local ok, id = pcall(MySQL.insert.await, 'INSERT INTO stables (identifier, charidentifier, name, modelname, type, gear, isDefault, gender, paid, xp) VALUES (?, ?, ?, ?, ?, ?, 0, ?, ?, 0)',
        { charOf(src).identifier or '', cid, name, e.model, kind == 'wagon' and 'cart' or 'horse', '{}', 'stallion', 0 })
    if not ok or not id then return false end
    load(cid, true)
    return true
end)

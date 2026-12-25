-- sb_business (server): deeds, business accounts, staff, wages, upkeep and history. Every sum is decided here.
local Core = exports.vorp_core:GetCore()
local RES = GetCurrentResourceName()
local biz, ready = {}, false            -- id -> owned business; unowned ones have no entry
local duty = {}                          -- src -> { id, cid }
local busy, offers, pendingCut = {}, {}, {}
local clerkAt = {}                       -- clerk key -> vector4 (config, or moved by an admin)

local function round(x) return math.floor(x * 100 + 0.5) / 100 end
local function money(x) return ('$%.2f'):format(x) end
local function tell(src, msg, ms) Core.NotifyRightTip(src, msg, ms or 5000) end
local function charOf(src) local u = Core.getUser(src) return u and u.getUsedCharacter or nil end
local function cidOf(src) local c = charOf(src) return c and tonumber(c.charIdentifier) or nil end
local function nameOf(src) local c = charOf(src) return c and ((c.firstname or '') .. ' ' .. (c.lastname or '')) or ('#' .. tostring(src)) end
local function pos(src) local p = GetPlayerPed(src) if not p or p == 0 then return nil end return GetEntityCoords(p) end
local function near(src, at, r) local p = pos(src) return p ~= nil and #(p - vector3(at.x, at.y, at.z)) <= r end
local function isAdmin(src) if IsPlayerAceAllowed(src, 'group.admin') then return true end local u = Core.getUser(src) return u ~= nil and u.getGroup == 'admin' end
local function online(s) return s ~= nil and GetPlayerName(s) ~= nil end
local function srcOfCid(cid) for _, s in ipairs(GetPlayers()) do s = tonumber(s) if cidOf(s) == cid then return s end end end
local function conf(id) return Config.Businesses[id] end
local function upkeepWeek(id) local c = conf(id) return round(c.price * (Config.Kinds[c.kind].upkeep or 0)) end
local function ownedBy(cid) if not cid then return nil end for id, b in pairs(biz) do if b.owner == cid then return id end end end

local function log(id, kind, amount, note, who)
    MySQL.insert('INSERT INTO sb_business_log (biz, at, kind, amount, note, who) VALUES (?,?,?,?,?,?)', { id, os.time(), kind, amount or 0, note or '', who or '' })
end
local function saveBiz(b) MySQL.update('UPDATE sb_business SET balance = ?, counter = ?, owed = ?, upkeep_at = ? WHERE id = ?', { b.balance, b.counter and 1 or 0, b.owed, b.upkeepAt, b.id }) end

-- what a player is at a business: 'owner', a role key, or nil
local function roleOf(cid, b) if not b or not cid then return nil end if b.owner == cid then return 'owner' end local s = b.staff[cid] return s and s.role or nil end
local function can(cid, b, what) local r = roleOf(cid, b) if r == 'owner' then return true end return r ~= nil and Config.Roles[r] ~= nil and Config.Roles[r].can[what] == true end

-- every business a character belongs to, for their client (where the book opens)
local function memberships(cid)
    local out = {}
    for id, b in pairs(biz) do
        local r = roleOf(cid, b)
        if r then local c = conf(id) out[#out + 1] = { id = id, label = c.label, x = c.at.x, y = c.at.y, z = c.at.z, role = r } end
    end
    return out
end
local function pushMine(src) local cid = cidOf(src) if cid then TriggerClientEvent('sb_business:mine', src, memberships(cid), duty[src] and duty[src].id or nil) end end
local function pushBiz(b)                -- everyone online who belongs to it gets their list again
    for _, s in ipairs(GetPlayers()) do s = tonumber(s) local cid = cidOf(s) if cid and roleOf(cid, b) then pushMine(s) end end
end
RegisterNetEvent('sb_business:hello', function() pushMine(source) end)

local function clockOut(src, why)
    local d = duty[src]
    if not d then return end
    duty[src] = nil
    if biz[d.id] then log(d.id, 'duty', 0, 'clocked out' .. (why and (' (' .. why .. ')') or ''), nameOf(src)) end
    if online(src) then tell(src, 'You are off duty at ' .. conf(d.id).label .. '.' .. (why and (' ' .. why) or '')) pushMine(src) end
end
local function onDutyAt(id) local n = 0 for _, d in pairs(duty) do if d.id == id then n = n + 1 end end return n end
-- for other resources (stage 2 counters): is the player side of this business being worked right now?
exports('IsOperating', function(id) local b = biz[id] return b ~= nil and b.counter and onDutyAt(id) > 0 end)

---------------------------------------------------------------------------
-- deed office (at the banks)
---------------------------------------------------------------------------
local function atClerk(src) for k, v in pairs(clerkAt) do if near(src, v, Config.Clerk.reach + 1.5) then return k end end end
local function deedList(src)
    local cid = cidOf(src)
    local mine = ownedBy(cid)
    local list = {}
    for id, c in pairs(Config.Businesses) do
        local b = biz[id]
        list[#list + 1] = { id = id, label = c.label, kind = Config.Kinds[c.kind].label, town = c.town, price = c.price, upkeep = upkeepWeek(id),
            owner = b and b.ownerName or nil, mine = b ~= nil and b.owner == cid }
    end
    table.sort(list, function(a, b2) if a.town ~= b2.town then return a.town < b2.town end return a.label < b2.label end)
    local ch = charOf(src)
    return { list = list, mine = mine, mineLabel = mine and conf(mine).label or nil, sellBack = mine and round(conf(mine).price * Config.SellBack) or nil,
        balance = mine and math.max(0, biz[mine].balance - biz[mine].owed) or nil, cash = ch and ch.money or 0, cut = Config.NpcCut * 100, back = Config.SellBack * 100 }
end
local function sendDeed(src, k) local v = deedList(src) v.office = Config.Clerks[k] and Config.Clerks[k].label or 'Land Office' TriggerClientEvent('sb_business:deed', src, v) end
RegisterNetEvent('sb_business:deedOpen', function()
    local src = source
    local k = atClerk(src)
    if ready and k then sendDeed(src, k) end
end)

RegisterNetEvent('sb_business:deedBuy', function(id)
    local src = source
    local c, cid, ch, k = conf(id), cidOf(src), charOf(src), atClerk(src)
    if not ready or busy[src] or not c or not cid or not ch or not k then return end
    busy[src] = true
    local function done(msg) busy[src] = nil if msg then tell(src, msg, 8000) end sendDeed(src, k) end
    if biz[id] then return done('That business already has an owner.') end
    local mine = ownedBy(cid)
    if mine then return done(('You already own %s. Sell it first: one business to a person.'):format(conf(mine).label)) end
    if (ch.money or 0) < c.price then return done(('The deed costs %s. You carry %s.'):format(money(c.price), money(ch.money or 0))) end
    ch.removeCurrency(0, c.price)
    local now, nm = os.time(), nameOf(src)
    local ok = pcall(MySQL.insert.await, 'INSERT INTO sb_business (id, owner, owner_name, balance, counter, bought, owed, upkeep_at) VALUES (?,?,?,0,1,?,0,?)', { id, cid, nm, now, now })
    if not ok then ch.addCurrency(0, c.price) return done('The land office could not record that. Your money is back.') end
    biz[id] = { id = id, owner = cid, ownerName = nm, balance = 0, counter = true, bought = now, owed = 0, upkeepAt = now, staff = {} }
    log(id, 'deed', -c.price, 'bought the deed', nm)
    pushMine(src)
    done(('You now own %s. Near it, press U for the business book. Upkeep is %s a week, paid from the business account.'):format(c.label, money(upkeepWeek(id))))
end)

local function endOwnership(id, why)
    local b = biz[id]
    if not b then return end
    for s, d in pairs(duty) do if d.id == id then clockOut(s, why) end end
    local members = {}
    for _, s in ipairs(GetPlayers()) do s = tonumber(s) if roleOf(cidOf(s), b) then members[#members + 1] = s end end
    biz[id] = nil
    if BIZ_ONEND then BIZ_ONEND(id) end
    MySQL.update('DELETE FROM sb_business WHERE id = ?', { id })
    MySQL.update('DELETE FROM sb_business_staff WHERE biz = ?', { id })
    for _, s in ipairs(members) do pushMine(s) end
end

RegisterNetEvent('sb_business:deedSell', function()
    local src = source
    local cid, ch, k = cidOf(src), charOf(src), atClerk(src)
    if not ready or busy[src] or not cid or not ch or not k then return end
    local id = ownedBy(cid)
    if not id then return end
    if BIZ_STOCK and BIZ_STOCK(id) > 0 then tell(src, 'Take your goods off the shelf first (business book, Shelf tab): the town does not buy them.', 8000) return end
    busy[src] = true
    local b = biz[id]
    local back = round(conf(id).price * Config.SellBack)
    local bal = round(math.max(0, b.balance - b.owed))
    log(id, 'deed', back, 'sold back to the town', nameOf(src))
    endOwnership(id, 'The business was sold.')
    ch.addCurrency(0, back + bal)
    busy[src] = nil
    tell(src, ('The town bought back %s for %s%s.'):format(conf(id).label, money(back), bal > 0 and (', and you took the %s left in its account'):format(money(bal)) or ''), 9000)
    sendDeed(src, k)
end)

---------------------------------------------------------------------------
-- the business book
---------------------------------------------------------------------------
local PERMS = { 'deposit', 'withdraw', 'staff', 'counter', 'stock', 'prices', 'history' }
local function bookView(src, id)
    local cid = cidOf(src)
    local b, c = biz[id], conf(id)
    local perms = {}
    for _, k in ipairs(PERMS) do perms[k] = can(cid, b, k) end
    local staff = {}
    for scid, s in pairs(b.staff) do
        local on = srcOfCid(scid)
        staff[#staff + 1] = { cid = scid, name = s.name, role = s.role, wage = s.wage, online = on ~= nil, duty = on ~= nil and duty[on] ~= nil and duty[on].id == id }
    end
    table.sort(staff, function(x, y) return x.name < y.name end)
    local roles = {}
    for k, v in pairs(Config.Roles) do roles[#roles + 1] = { key = k, label = v.label } end
    table.sort(roles, function(x, y) return x.label < y.label end)
    local v = { id = id, label = c.label, kind = Config.Kinds[c.kind].label, town = c.town, balance = b.balance, owed = b.owed, upkeep = upkeepWeek(id),
        owner = b.ownerName, role = roleOf(cid, b), perms = perms, staff = staff, roles = roles, maxWage = Config.MaxWage, maxStaff = Config.MaxStaff,
        counter = b.counter, onDuty = duty[src] ~= nil and duty[src].id == id, dutyCount = onDutyAt(id), cut = Config.NpcCut * 100,
        price = c.price, transferFee = Config.TransferFee * 100, repossess = Config.Repossess }
    if BIZ_EXTEND then BIZ_EXTEND(v, src, id, cid) end
    return v
end
local function sendBook(src, id) TriggerClientEvent('sb_business:book', src, bookView(src, id)) end
local function bookFor(src, id)
    local b, c, cid = biz[id], conf(id), cidOf(src)
    if not b or not c or not cid or not roleOf(cid, b) then return nil end
    if not near(src, c.at, Config.Reach + 2) then tell(src, 'Go to the business to use its book.') return nil end
    return b, cid
end
RegisterNetEvent('sb_business:bookOpen', function(id)
    local src = source
    if ready and type(id) == 'string' and bookFor(src, id) then sendBook(src, id) end
end)
RegisterNetEvent('sb_business:history', function(id)
    local src = source
    if type(id) ~= 'string' then return end
    local b, cid = bookFor(src, id)
    if not b or not can(cid, b, 'history') then return end
    local rows = MySQL.query.await('SELECT at, kind, amount, note, who FROM sb_business_log WHERE biz = ? AND at >= ? ORDER BY id DESC LIMIT 200', { id, b.bought }) or {}
    TriggerClientEvent('sb_business:historyRows', src, id, rows)
end)

local function nearbyTarget(src, target)
    target = math.tointeger(tonumber(target))
    if not target or target == src or not online(target) or not cidOf(target) then return nil end
    local a, t = pos(src), pos(target)
    if not a or not t or #(a - t) > 6.0 then return nil end
    return target
end

RegisterNetEvent('sb_business:act', function(id, action, a1, a2, a3)
    local src = source
    if not ready or busy[src] or type(id) ~= 'string' or type(action) ~= 'string' then return end
    local b, cid = bookFor(src, id)
    if not b then return end
    busy[src] = true
    local ch = charOf(src)
    local function fin(msg) busy[src] = nil if msg then tell(src, msg, 6000) end if biz[id] then sendBook(src, id) end end

    if action == 'duty' then
        if duty[src] and duty[src].id == id then clockOut(src) return fin() end
        if duty[src] then clockOut(src) end
        duty[src] = { id = id, cid = cid }
        log(id, 'duty', 0, 'clocked in', nameOf(src))
        pushMine(src)
        return fin(('You are on duty at %s. Stay close by: walk away or log off and you clock out.'):format(conf(id).label))

    elseif action == 'deposit' then
        local amt = round(tonumber(a1) or 0)
        if not can(cid, b, 'deposit') or amt <= 0 or amt > 100000 then return fin() end
        if (ch.money or 0) < amt then return fin('You do not carry that much.') end
        ch.removeCurrency(0, amt)
        b.balance = round(b.balance + amt)
        log(id, 'deposit', amt, '', nameOf(src))
        if b.owed > 0 then
            local pay = math.min(b.owed, b.balance)
            b.owed, b.balance = round(b.owed - pay), round(b.balance - pay)
            if pay > 0 then log(id, 'upkeep', -pay, 'overdue upkeep paid', '') end
        end
        saveBiz(b)
        return fin(('Deposited %s.'):format(money(amt)))

    elseif action == 'withdraw' then
        local amt = round(tonumber(a1) or 0)
        if not can(cid, b, 'withdraw') or amt <= 0 then return fin() end
        if amt > b.balance then return fin('The account does not hold that much.') end
        b.balance = round(b.balance - amt)
        saveBiz(b)
        ch.addCurrency(0, amt)
        log(id, 'withdraw', -amt, '', nameOf(src))
        return fin(('Withdrew %s.'):format(money(amt)))

    elseif action == 'counter' then
        if not can(cid, b, 'counter') then return fin() end
        b.counter = not b.counter
        saveBiz(b)
        log(id, 'counter', 0, b.counter and 'counter opened' or 'counter closed', nameOf(src))
        return fin(b.counter and 'Your counter opens whenever someone is on duty.' or 'Your counter stays closed. The NPC keeps serving as always.')

    elseif action == 'hire' then
        local t = nearbyTarget(src, a1)
        local role, wage = tostring(a2 or ''), round(tonumber(a3) or -1)
        if not can(cid, b, 'staff') or not Config.Roles[role] then return fin() end
        if wage < 0 or wage > Config.MaxWage then return fin(('Wages run from $0 to %s an hour.'):format(money(Config.MaxWage))) end
        if role == 'manager' and roleOf(cid, b) ~= 'owner' then return fin('Only the owner can hire a manager.') end
        if not t then return fin('Stand next to the person you want to hire.') end
        local tcid = cidOf(t)
        if tcid == b.owner or b.staff[tcid] then return fin('They already work here.') end
        local n = 0 for _ in pairs(b.staff) do n = n + 1 end
        if n >= Config.MaxStaff then return fin(('A business can have %d staff.'):format(Config.MaxStaff)) end
        offers[t] = { kind = 'hire', id = id, from = src, role = role, wage = wage, till = os.time() + 60 }
        TriggerClientEvent('sb_business:offer', t, { kind = 'hire', label = conf(id).label, role = Config.Roles[role].label, wage = wage, from = nameOf(src) })
        return fin(('Offer sent to %s.'):format(nameOf(t)))

    elseif action == 'fire' or action == 'role' or action == 'wage' then
        local tcid = math.tointeger(tonumber(a1))
        local s = tcid and b.staff[tcid]
        if not can(cid, b, 'staff') or not s then return fin() end
        if s.role == 'manager' and roleOf(cid, b) ~= 'owner' then return fin('Only the owner can change a manager.') end
        if action == 'fire' then
            b.staff[tcid] = nil
            MySQL.update('DELETE FROM sb_business_staff WHERE biz = ? AND cid = ?', { id, tcid })
            local ts = srcOfCid(tcid)
            if ts then if duty[ts] and duty[ts].id == id then clockOut(ts) end tell(ts, 'You no longer work at ' .. conf(id).label .. '.') pushMine(ts) end
            log(id, 'staff', 0, s.name .. ' let go', nameOf(src))
            return fin(s.name .. ' no longer works here.')
        elseif action == 'role' then
            local role = tostring(a2 or '')
            if not Config.Roles[role] then return fin() end
            if role == 'manager' and roleOf(cid, b) ~= 'owner' then return fin('Only the owner can make someone a manager.') end
            s.role = role
        else
            local wage = round(tonumber(a2) or -1)
            if wage < 0 or wage > Config.MaxWage then return fin(('Wages run from $0 to %s an hour.'):format(money(Config.MaxWage))) end
            s.wage = wage
        end
        MySQL.update('UPDATE sb_business_staff SET role = ?, wage = ? WHERE biz = ? AND cid = ?', { s.role, s.wage, id, tcid })
        log(id, 'staff', 0, ('%s: %s, %s an hour'):format(s.name, Config.Roles[s.role].label, money(s.wage)), nameOf(src))
        local ts = srcOfCid(tcid) if ts then pushMine(ts) end
        return fin()

    elseif action == 'sell' then
        if roleOf(cid, b) ~= 'owner' then return fin() end
        local t = nearbyTarget(src, a1)
        local price = round(tonumber(a2) or -1)
        if not t then return fin('Stand next to the buyer.') end
        if price < 0 or price > 1000000 then return fin() end
        if ownedBy(cidOf(t)) then return fin('They already own a business. They must sell theirs first.') end
        offers[t] = { kind = 'sell', id = id, from = src, price = price, till = os.time() + 60 }
        TriggerClientEvent('sb_business:offer', t, { kind = 'sell', label = conf(id).label, price = price, from = nameOf(src), fee = Config.TransferFee * 100 })
        return fin(('Offer sent to %s.'):format(nameOf(t)))
    end
    fin()
end)

-- answers to offers (a job, or buying a business from its owner)
RegisterNetEvent('sb_business:answer', function(yes)
    local src = source
    local o = offers[src]
    offers[src] = nil
    if not o or o.till < os.time() then return end
    local b = biz[o.id]
    if not b then return end
    if yes ~= true then if online(o.from) then tell(o.from, nameOf(src) .. ' said no.') end return end
    local cid = cidOf(src)
    if not cid then return end
    if o.kind == 'hire' then
        if b.staff[cid] or b.owner == cid then return end
        local nm = nameOf(src)
        b.staff[cid] = { name = nm, role = o.role, wage = o.wage }
        MySQL.insert('INSERT INTO sb_business_staff (biz, cid, name, role, wage) VALUES (?,?,?,?,?) ON DUPLICATE KEY UPDATE role = VALUES(role), wage = VALUES(wage), name = VALUES(name)', { o.id, cid, nm, o.role, o.wage })
        log(o.id, 'staff', 0, ('%s hired as %s, %s an hour'):format(nm, Config.Roles[o.role].label, money(o.wage)), online(o.from) and nameOf(o.from) or '')
        tell(src, ('You work at %s now. Press U near it for the business book, and clock in there.'):format(conf(o.id).label), 8000)
        if online(o.from) then tell(o.from, nm .. ' accepted the job.') sendBook(o.from, o.id) end
        pushMine(src)
    elseif o.kind == 'sell' then
        if busy[src] then return end
        if not online(o.from) or cidOf(o.from) ~= b.owner then return tell(src, 'The seller is gone.') end
        if ownedBy(cid) then return tell(src, 'You already own a business. Sell it first.') end
        local ch, sch = charOf(src), charOf(o.from)
        if not ch or not sch then return end
        if (ch.money or 0) < o.price then return tell(src, ('You need %s in cash.'):format(money(o.price))) end
        busy[src] = true
        ch.removeCurrency(0, o.price)
        local fee = round(o.price * Config.TransferFee)
        sch.addCurrency(0, o.price - fee)
        for s, d in pairs(duty) do if d.id == o.id then clockOut(s, 'The business changed hands.') end end
        local seller = nameOf(o.from)
        b.owner, b.ownerName, b.bought = cid, nameOf(src), os.time()
        if b.staff[cid] then b.staff[cid] = nil MySQL.update('DELETE FROM sb_business_staff WHERE biz = ? AND cid = ?', { o.id, cid }) end
        MySQL.update('UPDATE sb_business SET owner = ?, owner_name = ?, bought = ? WHERE id = ?', { cid, b.ownerName, b.bought, o.id })
        log(o.id, 'deed', 0, ('sold by %s to %s for %s'):format(seller, b.ownerName, money(o.price)), '')
        tell(src, ('You bought %s for %s.'):format(conf(o.id).label, money(o.price)), 8000)
        tell(o.from, ('You sold %s for %s (the land office kept %s).'):format(conf(o.id).label, money(o.price), money(fee)), 8000)
        pushMine(src) pushMine(o.from)
        pushBiz(b)
        TriggerClientEvent('sb_business:closeBook', o.from)
        busy[src] = nil
    end
end)

---------------------------------------------------------------------------
-- a share of NPC sales goes to the business at that NPC (called by vorp_stores and others, server side only)
---------------------------------------------------------------------------
local linkIndex = {}
for id, c in pairs(Config.Businesses) do linkIndex[c.link[1] .. ':' .. c.link[2]] = id end
exports('NpcSale', function(kind, linkId, amount)
    local id = linkIndex[tostring(kind) .. ':' .. tostring(linkId)]
    amount = tonumber(amount)
    if not id or not biz[id] or not amount or amount <= 0 then return end
    pendingCut[id] = (pendingCut[id] or 0) + amount * Config.NpcCut
end)
-- the same, for town services that do not know which business they are (clothing, stables, butchers' pelt buying):
-- the nearest business of that kind within 40 m of the paying player gets the cut
exports('NpcSaleAt', function(kind, src, amount)
    amount = tonumber(amount)
    local p = tonumber(src) and pos(tonumber(src))
    if not p or not amount or amount <= 0 then return end
    local best, bd
    for id, c in pairs(Config.Businesses) do
        if c.kind == kind and biz[id] then
            local d = #(p - c.at)
            if d < 40.0 and (not bd or d < bd) then best, bd = id, d end
        end
    end
    if best then pendingCut[best] = (pendingCut[best] or 0) + amount * Config.NpcCut end
end)

---------------------------------------------------------------------------
-- the rounds: duty checks and wages every minute; every 10 minutes the book is written and upkeep charged by the day
---------------------------------------------------------------------------
CreateThread(function()
    while not ready do Wait(1000) end
    local lastBook = os.time()
    while true do
        Wait(60000)
        for src, d in pairs(duty) do
            local b = biz[d.id]
            if not b or not online(src) or not roleOf(d.cid, b) then duty[src] = nil
            elseif not near(src, conf(d.id).at, Config.DutyLeave) then clockOut(src, 'You left the business.')
            else
                local s = b.staff[d.cid]                     -- the owner draws no wage
                local pay = s and round(s.wage / 60) or 0
                if pay > 0 then
                    if b.balance >= pay then
                        b.balance = round(b.balance - pay)
                        b.wagesDue = round((b.wagesDue or 0) + pay)
                        b.dirty = true
                        local ch = charOf(src)
                        if ch then ch.addCurrency(0, pay) end
                        d.warned = nil
                    elseif not d.warned then
                        d.warned = true
                        tell(src, 'The business account is empty: no wages until the owner puts money in.', 8000)
                    end
                end
            end
        end
        for id, b in pairs(biz) do
            local cut = pendingCut[id]
            if cut and cut >= 0.01 then
                pendingCut[id] = nil
                cut = round(cut)
                b.balance = round(b.balance + cut)
                b.cutDue = round((b.cutDue or 0) + cut)
                b.dirty = true
            end
        end
        local now = os.time()
        if now - lastBook >= 600 then
            lastBook = now
            for id, b in pairs(biz) do
                if (b.wagesDue or 0) > 0 then log(id, 'wages', -b.wagesDue, 'wages paid', '') b.wagesDue = 0 end
                if (b.cutDue or 0) > 0 then log(id, 'npc', b.cutDue, ('%d%% of what customers spent at the NPC'):format(math.floor(Config.NpcCut * 100 + 0.5)), '') b.cutDue = 0 end
                local days = math.floor((now - b.upkeepAt) / 86400)
                if days >= 1 then
                    local due = round(upkeepWeek(id) / 7 * days)
                    b.upkeepAt = b.upkeepAt + days * 86400
                    local pay = math.min(due, b.balance)
                    b.balance = round(b.balance - pay)
                    b.owed = round(b.owed + due - pay)
                    b.dirty = true
                    if pay > 0 then log(id, 'upkeep', -pay, ('upkeep for %d day%s'):format(days, days > 1 and 's' or ''), '') end
                    if b.owed > 0 then
                        log(id, 'upkeep', 0, ('upkeep overdue: %s'):format(money(b.owed)), '')
                        local s = srcOfCid(b.owner)
                        if b.owed >= upkeepWeek(id) / 7 * Config.Repossess - 0.005 then
                            log(id, 'deed', 0, 'taken back by the town for unpaid upkeep', '')
                            endOwnership(id, 'The town took the business back.')
                            if s then tell(s, ('The town took back %s for unpaid upkeep.'):format(conf(id).label), 10000) end
                        elseif s then
                            tell(s, ('%s owes %s upkeep. Put money in its account, or the town takes it back.'):format(conf(id).label, money(b.owed)), 10000)
                        end
                    end
                end
            end
            MySQL.update('DELETE FROM sb_business_log WHERE at < ?', { now - Config.HistoryKeep * 86400 })
        end
        for _, b in pairs(biz) do if b.dirty then b.dirty = nil saveBiz(b) end end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    if duty[src] then clockOut(src, 'logged off') end
    busy[src], offers[src] = nil, nil
end)

---------------------------------------------------------------------------
-- deed clerks: where they stand, and admins moving one
---------------------------------------------------------------------------
local function loadClerks()
    for k, v in pairs(Config.Clerks) do clerkAt[k] = v.at end
    local raw = LoadResourceFile(RES, 'clerks.json')
    local ok, t = pcall(json.decode, raw or '')
    if ok and type(t) == 'table' then for k, v in pairs(t) do if clerkAt[k] and type(v) == 'table' then clerkAt[k] = vector4(v[1], v[2], v[3], v[4]) end end end
end
local function sendClerks(target)
    local out = {}
    for k, v in pairs(clerkAt) do out[#out + 1] = { key = k, label = Config.Clerks[k].label, x = v.x, y = v.y, z = v.z, h = v.w } end
    TriggerClientEvent('sb_business:clerks', target or -1, out)
end
RegisterNetEvent('sb_business:clerksPlease', function() sendClerks(source) end)
RegisterCommand('deedclerk', function(src)
    if src == 0 or not isAdmin(src) then return end
    local p = pos(src)
    if not p then return end
    local best, bd
    for k, v in pairs(clerkAt) do local d = #(p - vector3(v.x, v.y, v.z)) if not bd or d < bd then best, bd = k, d end end
    clerkAt[best] = vector4(p.x, p.y, p.z - 1.0, GetEntityHeading(GetPlayerPed(src)))
    local save = {}
    for k, v in pairs(clerkAt) do save[k] = { v.x, v.y, v.z, v.w } end
    SaveResourceFile(RES, 'clerks.json', json.encode(save), -1)
    sendClerks()
    tell(src, ('Moved the %s clerk here.'):format(Config.Clerks[best].label))
end, false)

-- admins: /bizadmin give <business id> <player id>  |  /bizadmin take <business id>  |  /bizadmin list
RegisterCommand('bizadmin', function(src, args)
    if src ~= 0 and not isAdmin(src) then return end
    local what, id, t = args[1], args[2], tonumber(args[3])
    local function say(m) if src == 0 then print(m) else tell(src, m, 8000) end end
    if what == 'list' then
        local parts = {}
        for bid, b in pairs(biz) do parts[#parts + 1] = ('%s: %s (%s)'):format(bid, b.ownerName, money(b.balance)) end
        return say(#parts > 0 and table.concat(parts, ' | ') or 'No business is owned.')
    end
    if not id or not conf(id) then return say('Usage: /bizadmin give <business id> <player id>  |  /bizadmin take <business id>  |  /bizadmin list') end
    if what == 'take' then
        if not biz[id] then return say('Nobody owns it.') end
        log(id, 'deed', 0, 'taken back by an admin', src == 0 and 'console' or nameOf(src))
        endOwnership(id, 'An admin took the business back.')
        return say(conf(id).label .. ' belongs to the town again.')
    elseif what == 'give' then
        local cid = t and cidOf(t)
        if not cid then return say('No such player.') end
        if biz[id] then return say('Someone owns it: take it first.') end
        if ownedBy(cid) then return say('They own a business already.') end
        local now, nm = os.time(), nameOf(t)
        MySQL.insert.await('INSERT INTO sb_business (id, owner, owner_name, balance, counter, bought, owed, upkeep_at) VALUES (?,?,?,0,1,?,0,?)', { id, cid, nm, now, now })
        biz[id] = { id = id, owner = cid, ownerName = nm, balance = 0, counter = true, bought = now, owed = 0, upkeepAt = now, staff = {} }
        log(id, 'deed', 0, 'given by an admin', src == 0 and 'console' or nameOf(src))
        pushMine(t)
        tell(t, ('You now own %s. Press U near it for the business book.'):format(conf(id).label), 8000)
        return say(('Gave %s to %s.'):format(conf(id).label, nm))
    end
    say('Usage: /bizadmin give <business id> <player id>  |  /bizadmin take <business id>  |  /bizadmin list')
end, false)

-- shared with server/counter.lua (the owner's counter)
BIZ = { biz = biz, duty = duty, busy = busy, conf = conf, can = can, roleOf = roleOf, cidOf = cidOf, charOf = charOf, nameOf = nameOf,
    near = near, tell = tell, round = round, money = money, log = log, saveBiz = saveBiz, sendBook = sendBook, bookFor = bookFor, online = online,
    onDutyAt = onDutyAt, isReady = function() return ready end }

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business (id VARCHAR(40) PRIMARY KEY, owner INT NOT NULL, owner_name VARCHAR(80) NOT NULL,
        balance DOUBLE NOT NULL DEFAULT 0, counter TINYINT NOT NULL DEFAULT 1, bought BIGINT NOT NULL, owed DOUBLE NOT NULL DEFAULT 0, upkeep_at BIGINT NOT NULL,
        UNIQUE KEY owner (owner))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business_staff (biz VARCHAR(40) NOT NULL, cid INT NOT NULL, name VARCHAR(80) NOT NULL,
        role VARCHAR(16) NOT NULL, wage DOUBLE NOT NULL DEFAULT 0, PRIMARY KEY (biz, cid))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business_log (id INT AUTO_INCREMENT PRIMARY KEY, biz VARCHAR(40) NOT NULL, at BIGINT NOT NULL,
        kind VARCHAR(16) NOT NULL, amount DOUBLE NOT NULL DEFAULT 0, note VARCHAR(160) NOT NULL DEFAULT '', who VARCHAR(80) NOT NULL DEFAULT '', KEY biz (biz, at))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_business') or {}) do
        if conf(r.id) then
            biz[r.id] = { id = r.id, owner = r.owner, ownerName = r.owner_name, balance = r.balance, counter = r.counter == 1, bought = r.bought, owed = r.owed, upkeepAt = r.upkeep_at, staff = {} }
        end
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_business_staff') or {}) do
        if biz[r.biz] and Config.Roles[r.role] then biz[r.biz].staff[r.cid] = { name = r.name, role = r.role, wage = r.wage } end
    end
    loadClerks()
    ready = true
    local n, total = 0, 0
    for _ in pairs(biz) do n = n + 1 end
    for _ in pairs(Config.Businesses) do total = total + 1 end
    print(('[sb_business] ready: %d of %d businesses owned, %d deed clerks'):format(n, total, (function() local k = 0 for _ in pairs(clerkAt) do k = k + 1 end return k end)()))
    sendClerks()
end)

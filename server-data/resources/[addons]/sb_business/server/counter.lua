-- sb_business (server): the owner's counter. A shelf the staff stock from their own pockets, a wanted list of goods the
-- business buys from players, price limits, sales tax and sales records. The NPC keeps serving no matter what happens here.
-- Every count, price and sum is checked here; the client only says what it would like.
local Inv = exports.vorp_inventory
local C = Config.Counter
local shelf, wanted = {}, {}             -- id -> item -> { label, qty, price }
local labels = {}                        -- item -> label, from the items table
local priceCache = {}                    -- item -> { buy, sell, at }
local lastOpen = ''

local function B() return BIZ end
local function int(x) x = math.tointeger(tonumber(x)) return x end
local function lines(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
local function labelOf(item) return labels[item] or item end
local function validItem(item) return type(item) == 'string' and #item > 0 and #item <= 60 and not C.Blocked[item] and labels[item] ~= nil end

-- what a town store charges and pays for an item (cached; vorp_stores may be off)
local function base(item)
    local c = priceCache[item]
    if c and os.time() - c.at < 300 then return c.buy, c.sell end
    local buy, sell
    if GetResourceState('vorp_stores') == 'started' then
        local ok, a, b = pcall(function() return exports.vorp_stores:BasePrice(item) end)
        if ok then buy, sell = tonumber(a), tonumber(b) end
    end
    priceCache[item] = { buy = buy, sell = sell, at = os.time() }
    return buy, sell
end
-- the price limits for an item: shelf min and max, and the most the business may pay on its wanted list
local function bounds(item)
    local r = B().round
    local buy, sell = base(item)
    if buy and buy > 0 then
        return math.max(0.01, r(buy * C.MinMul)), math.max(0.01, r(buy * C.MaxMul)), math.max(0.01, r(buy * C.WantMul))
    elseif sell and sell > 0 then
        return r(sell), r(math.max(sell * 3, C.FreeMin)), r(sell * 1.5)
    end
    return C.FreeMin, C.FreeMax, C.FreeMax
end

-- plain stacks only (no wear, no special metadata): the same item, whoever made it
local function pocket(src)
    local out = {}
    local ok, items = pcall(function() return Inv:getUserInventoryItems(src) end)
    if not ok or type(items) ~= 'table' then return out end
    for _, it in ipairs(items) do
        local plain = not it.isDegradable and (type(it.metadata) ~= 'table' or next(it.metadata) == nil)
        if plain and it.name and validItem(it.name) and (it.type == nil or it.type == 'item_standard') then
            out[it.name] = (out[it.name] or 0) + (tonumber(it.count) or 0)
        end
    end
    return out
end
local function take(src, item, n) local ok, r = pcall(function() return Inv:subItem(src, item, n) end) return ok and r ~= false end
local function give(src, item, n)
    local ok, can = pcall(function() return Inv:canCarryItem(src, item, n) end)
    if not ok or not can then return false end
    local ok2, r = pcall(function() return Inv:addItem(src, item, n) end)
    return ok2 and r ~= false
end

local function saveShelf(id, item)
    local l = shelf[id] and shelf[id][item]
    if not l then MySQL.update('DELETE FROM sb_business_shelf WHERE biz = ? AND item = ?', { id, item }) return end
    MySQL.insert('INSERT INTO sb_business_shelf (biz, item, label, qty, price) VALUES (?,?,?,?,?) ON DUPLICATE KEY UPDATE qty = VALUES(qty), price = VALUES(price), label = VALUES(label)', { id, item, l.label, l.qty, l.price })
end
local function saveWanted(id, item)
    local l = wanted[id] and wanted[id][item]
    if not l then MySQL.update('DELETE FROM sb_business_wanted WHERE biz = ? AND item = ?', { id, item }) return end
    MySQL.insert('INSERT INTO sb_business_wanted (biz, item, label, qty, price) VALUES (?,?,?,?,?) ON DUPLICATE KEY UPDATE qty = VALUES(qty), price = VALUES(price), label = VALUES(label)', { id, item, l.label, l.qty, l.price })
end
local function record(id, kind, item, qty, total, tax, who)
    MySQL.insert('INSERT INTO sb_business_sales (biz, at, kind, item, label, qty, total, tax, who) VALUES (?,?,?,?,?,?,?,?,?)', { id, os.time(), kind, item, labelOf(item), qty, total, tax, who })
end

local function operating(id) local b = B().biz[id] return b ~= nil and b.counter and B().onDutyAt(id) > 0 end
local function hasGoods(id)
    for _, l in pairs(shelf[id] or {}) do if l.qty > 0 then return true end end
    for _, l in pairs(wanted[id] or {}) do if l.qty > 0 then return true end end
    return false
end

---------------------------------------------------------------------------
-- wholesale (stage 3): stores, gunsmiths and butchers order their town store's goods for the shelf
---------------------------------------------------------------------------
local W = Config.Wholesale
local ordered = {}                       -- id -> { day = n, spent = $ }
local function wholesaleList(id)
    local c = B().conf(id)
    if not W.Kinds[c.kind] or c.link[1] ~= 'store' or GetResourceState('vorp_stores') ~= 'started' then return {} end
    local ok, list = pcall(function() return exports.vorp_stores:StoreItems(c.link[2]) end)
    local out, seen = {}, {}
    if not ok or type(list) ~= 'table' then return out end
    for _, it in ipairs(list) do
        if validItem(it.item) and not seen[it.item] and not tostring(it.item):upper():find('^WEAPON_') then
            seen[it.item] = true
            local _, sell = base(it.item)
            local price = B().round(math.max(it.buy * W.Mul, (sell or 0) * W.SellGuard, 0.01))
            out[#out + 1] = { item = it.item, label = labelOf(it.item), price = price, store = it.buy }
        end
    end
    table.sort(out, function(x, y) return x.label < y.label end)
    return out
end
local function spentToday(id)
    local day = math.floor(os.time() / 86400)
    local o = ordered[id]
    if not o or o.day ~= day then
        local r = MySQL.query.await("SELECT SUM(total) AS t FROM sb_business_sales WHERE biz = ? AND kind = 'order' AND at >= ?", { id, day * 86400 }) or {}
        o = { day = day, spent = tonumber(r[1] and r[1].t) or 0 }
        ordered[id] = o
    end
    return o
end

---------------------------------------------------------------------------
-- hooks for server/main.lua
---------------------------------------------------------------------------
BIZ_STOCK = function(id) local n = 0 for _, l in pairs(shelf[id] or {}) do n = n + l.qty end return n end
BIZ_ONEND = function(id)
    shelf[id], wanted[id] = nil, nil
    MySQL.update('DELETE FROM sb_business_shelf WHERE biz = ?', { id })
    MySQL.update('DELETE FROM sb_business_wanted WHERE biz = ?', { id })
end
BIZ_EXTEND = function(v, src, id, cid)
    local b = B().biz[id]
    v.shelf, v.wanted, v.pocket = {}, {}, {}
    for item, l in pairs(shelf[id] or {}) do
        local mn, mx = bounds(item)
        v.shelf[#v.shelf + 1] = { item = item, label = l.label, qty = l.qty, price = l.price, min = mn, max = mx }
    end
    for item, l in pairs(wanted[id] or {}) do
        local _, _, wm = bounds(item)
        v.wanted[#v.wanted + 1] = { item = item, label = l.label, qty = l.qty, price = l.price, max = wm }
    end
    table.sort(v.shelf, function(x, y) return x.label < y.label end)
    table.sort(v.wanted, function(x, y) return x.label < y.label end)
    if B().can(cid, b, 'stock') then
        for item, n in pairs(pocket(src)) do
            local mn, mx = bounds(item)
            v.pocket[#v.pocket + 1] = { item = item, label = labelOf(item), count = n, min = mn, max = mx }
        end
        table.sort(v.pocket, function(x, y) return x.label < y.label end)
    end
    v.tax, v.maxLines, v.operating, v.goods = C.SalesTax * 100, C.MaxLines, operating(id), hasGoods(id)
    local kind = B().conf(id).kind
    v.extra = kind
    if W.Kinds[kind] and B().can(cid, b, 'prices') then
        v.wholesale = wholesaleList(id)
        v.orderLeft = B().round(math.max(0, W.DailyCap - spentToday(id).spent))
        v.orderCap, v.orderMul = W.DailyCap, W.Mul * 100
    end
    if B().can(cid, b, 'history') then
        local now = os.time()
        local day0 = now - 86400
        local week0 = now - 7 * 86400
        local s = MySQL.query.await([[SELECT
              SUM(CASE WHEN kind = 'sold' AND at >= ? THEN total ELSE 0 END) AS dayIn,
              SUM(CASE WHEN kind = 'sold' THEN total ELSE 0 END) AS weekIn,
              SUM(CASE WHEN kind = 'sold' THEN tax ELSE 0 END) AS weekTax,
              SUM(CASE WHEN kind = 'bought' THEN total ELSE 0 END) AS weekOut
            FROM sb_business_sales WHERE biz = ? AND at >= ? AND at >= ?]], { day0, id, week0, b.bought }) or {}
        s = s[1] or {}
        v.sales = { dayIn = tonumber(s.dayIn) or 0, weekIn = tonumber(s.weekIn) or 0, weekTax = tonumber(s.weekTax) or 0, weekOut = tonumber(s.weekOut) or 0 }
        v.top = MySQL.query.await([[SELECT label, kind, SUM(qty) AS qty, SUM(total) AS total FROM sb_business_sales
            WHERE biz = ? AND at >= ? AND at >= ? GROUP BY item, label, kind ORDER BY total DESC LIMIT 20]], { id, week0, b.bought }) or {}
        v.recent = MySQL.query.await([[SELECT at, kind, label, qty, total, tax, who FROM sb_business_sales
            WHERE biz = ? AND at >= ? ORDER BY id DESC LIMIT 50]], { id, b.bought }) or {}
    end
end

---------------------------------------------------------------------------
-- staff: stocking the shelf, prices, the wanted list (from the business book)
---------------------------------------------------------------------------
RegisterNetEvent('sb_business:stock', function(id, action, item, a1, a2)
    local src = source
    local X = B()
    if not X or not X.isReady() or X.busy[src] or type(id) ~= 'string' or type(action) ~= 'string' or not validItem(item) then return end
    local b, cid = X.bookFor(src, id)
    if not b then return end
    X.busy[src] = true
    local function fin(msg) X.busy[src] = nil if msg then X.tell(src, msg, 6000) end if X.biz[id] then X.sendBook(src, id) end end
    shelf[id] = shelf[id] or {}
    wanted[id] = wanted[id] or {}
    local mn, mx, wm = bounds(item)
    local who = X.nameOf(src)

    if action == 'put' then                                  -- from your pocket onto the shelf
        local n = int(a1)
        if not X.can(cid, b, 'stock') or not n or n < 1 then return fin() end
        local l = shelf[id][item]
        if not l and lines(shelf[id]) >= C.MaxLines then return fin(('The shelf holds %d different goods.'):format(C.MaxLines)) end
        if (l and l.qty or 0) + n > C.MaxQty then return fin(('The shelf holds up to %d of one good.'):format(C.MaxQty)) end
        if (pocket(src)[item] or 0) < n then return fin('You do not carry that many (worn or special items cannot be shelved).') end
        if not take(src, item, n) then return fin('Could not take that from your pockets.') end
        if not l then
            local p = X.round(tonumber(a2) or 0)
            if p < mn or p > mx or not X.can(cid, b, 'prices') then p = X.round(math.max(mn, math.min(mx, (base(item)) or mn))) end
            l = { label = labelOf(item), qty = 0, price = p }
            shelf[id][item] = l
        end
        l.qty = l.qty + n
        saveShelf(id, item)
        X.log(id, 'stock', 0, ('%d x %s put on the shelf'):format(n, l.label), who)
        return fin(('Put %d %s on the shelf at %s each.'):format(n, l.label, X.money(l.price)))

    elseif action == 'take' then                             -- off the shelf, back to your pocket (managers and the owner)
        local n = int(a1)
        local l = shelf[id][item]
        if not X.can(cid, b, 'prices') or not l or not n or n < 1 or n > l.qty then return fin() end
        if not give(src, item, n) then return fin('You cannot carry that many.') end
        l.qty = l.qty - n
        if l.qty <= 0 then shelf[id][item] = nil end
        saveShelf(id, item)
        X.log(id, 'stock', 0, ('%d x %s taken off the shelf'):format(n, l.label), who)
        return fin(('Took %d %s off the shelf.'):format(n, l.label))

    elseif action == 'price' then
        local l = shelf[id][item]
        local p = X.round(tonumber(a1) or -1)
        if not X.can(cid, b, 'prices') or not l then return fin() end
        if p < mn or p > mx then return fin(('%s sells for %s to %s here.'):format(l.label, X.money(mn), X.money(mx))) end
        l.price = p
        saveShelf(id, item)
        X.log(id, 'price', 0, ('%s now %s'):format(l.label, X.money(p)), who)
        return fin()

    elseif action == 'want' then                             -- put on (or change) the wanted list
        local n, p = int(a1), X.round(tonumber(a2) or -1)
        if not X.can(cid, b, 'prices') or not n or n < 0 or n > C.MaxQty then return fin() end
        if n == 0 then
            if wanted[id][item] then wanted[id][item] = nil saveWanted(id, item) X.log(id, 'wanted', 0, labelOf(item) .. ' taken off the wanted list', who) end
            return fin()
        end
        if p < 0.01 or p > wm then return fin(('You can offer up to %s each for %s.'):format(X.money(wm), labelOf(item))) end
        if not wanted[id][item] and lines(wanted[id]) >= C.MaxLines then return fin(('The wanted list holds %d goods.'):format(C.MaxLines)) end
        wanted[id][item] = { label = labelOf(item), qty = n, price = p }
        saveWanted(id, item)
        X.log(id, 'wanted', 0, ('wanted: %d x %s at %s'):format(n, labelOf(item), X.money(p)), who)
        return fin()
    end
    fin()
end)

RegisterNetEvent('sb_business:order', function(id, item, n)
    local src = source
    local X = B()
    if not X or not X.isReady() or X.busy[src] or type(id) ~= 'string' or not validItem(item) then return end
    local b, cid = X.bookFor(src, id)
    if not b then return end
    X.busy[src] = true
    local function fin(msg) X.busy[src] = nil if msg then X.tell(src, msg, 6000) end if X.biz[id] then X.sendBook(src, id) end end
    n = int(n)
    if not X.can(cid, b, 'prices') or not n or n < 1 or n > C.MaxQty then return fin() end
    local line
    for _, it in ipairs(wholesaleList(id)) do if it.item == item then line = it break end end
    if not line then return fin() end
    shelf[id] = shelf[id] or {}
    local l = shelf[id][item]
    if not l and lines(shelf[id]) >= C.MaxLines then return fin(('The shelf holds %d different goods.'):format(C.MaxLines)) end
    if (l and l.qty or 0) + n > C.MaxQty then return fin(('The shelf holds up to %d of one good.'):format(C.MaxQty)) end
    local total = X.round(line.price * n)
    local o = spentToday(id)
    if o.spent + total > W.DailyCap + 0.001 then return fin(('Wholesale is limited to %s a day; %s left today.'):format(X.money(W.DailyCap), X.money(math.max(0, W.DailyCap - o.spent)))) end
    if total > b.balance then return fin(('That order costs %s; the account holds %s.'):format(X.money(total), X.money(b.balance))) end
    b.balance = X.round(b.balance - total)
    X.saveBiz(b)
    o.spent = X.round(o.spent + total)
    if not l then
        local mn, mx = bounds(item)
        l = { label = labelOf(item), qty = 0, price = X.round(math.max(mn, math.min(mx, line.store))) }
        shelf[id][item] = l
    end
    l.qty = l.qty + n
    saveShelf(id, item)
    local who = X.nameOf(src)
    record(id, 'order', item, n, total, 0, who)
    X.log(id, 'order', -total, ('wholesale: %d x %s'):format(n, l.label), who)
    return fin(('Ordered %d %s for %s. It is on the shelf at %s each.'):format(n, l.label, X.money(total), X.money(l.price)))
end)

-- items a manager can put on the wanted list: everything the server knows, searched by name
RegisterNetEvent('sb_business:itemSearch', function(id, q)
    local src = source
    local X = B()
    if not X or type(id) ~= 'string' or type(q) ~= 'string' then return end
    local b, cid = X.bookFor(src, id)
    if not b or not X.can(cid, b, 'prices') then return end
    q = q:lower():sub(1, 30)
    if #q < 2 then return end
    local out = {}
    for item, label in pairs(labels) do
        if not C.Blocked[item] and (label:lower():find(q, 1, true) or item:lower():find(q, 1, true)) then
            local _, _, wm = bounds(item)
            out[#out + 1] = { item = item, label = label, max = wm }
            if #out >= 25 then break end
        end
    end
    table.sort(out, function(x, y) return x.label < y.label end)
    TriggerClientEvent('sb_business:itemResults', src, id, out)
end)

---------------------------------------------------------------------------
-- customers at the counter
---------------------------------------------------------------------------
local function counterView(src, id)
    local b = B().biz[id]
    local conf = B().conf(id)
    local mine = pocket(src)
    local v = { id = id, label = conf.label, owner = b.ownerName, shelf = {}, wanted = {}, cash = (B().charOf(src) or {}).money or 0,
        member = B().roleOf(B().cidOf(src), b) ~= nil }
    for item, l in pairs(shelf[id] or {}) do if l.qty > 0 then v.shelf[#v.shelf + 1] = { item = item, label = l.label, qty = l.qty, price = l.price } end end
    for item, l in pairs(wanted[id] or {}) do
        if l.qty > 0 then v.wanted[#v.wanted + 1] = { item = item, label = l.label, qty = l.qty, price = l.price, have = mine[item] or 0 } end
    end
    table.sort(v.shelf, function(x, y) return x.label < y.label end)
    table.sort(v.wanted, function(x, y) return x.label < y.label end)
    return v
end
local function atCounter(src, id)
    local X = B()
    local conf, b = X.conf(id), X.biz[id]
    if not conf or not b or not X.near(src, conf.at, Config.Reach + 2) then return nil end
    if not operating(id) then X.tell(src, 'Nobody is working the counter right now. The town clerk is still serving.') return nil end
    return b
end
RegisterNetEvent('sb_business:counterOpen', function(id)
    local src = source
    if type(id) ~= 'string' or not B() or not B().isReady() then return end
    if atCounter(src, id) then TriggerClientEvent('sb_business:counter', src, counterView(src, id)) end
end)

RegisterNetEvent('sb_business:counterBuy', function(id, item, n, price)
    local src = source
    local X = B()
    if not X or not X.isReady() or X.busy[src] or type(id) ~= 'string' or not validItem(item) then return end
    local b = atCounter(src, id)
    if not b then return end
    X.busy[src] = true
    local function fin(msg) X.busy[src] = nil if msg then X.tell(src, msg, 6000) end if X.biz[id] then TriggerClientEvent('sb_business:counter', src, counterView(src, id)) end end
    n = int(n)
    local l = shelf[id] and shelf[id][item]
    if not l or not n or n < 1 then return fin() end
    if n > l.qty then return fin('There are not that many on the shelf.') end
    if X.round(tonumber(price) or -1) ~= l.price then return fin(('The price changed: %s each now.'):format(X.money(l.price))) end
    local total = X.round(l.price * n)
    local ch = X.charOf(src)
    if not ch or (ch.money or 0) < total then return fin(('That comes to %s.'):format(X.money(total))) end
    if not give(src, item, n) then return fin('You cannot carry that many.') end
    ch.removeCurrency(0, total)
    local tax = X.round(total * C.SalesTax)
    l.qty = l.qty - n
    if l.qty <= 0 then shelf[id][item] = nil end
    saveShelf(id, item)
    b.balance = X.round(b.balance + total - tax)
    X.saveBiz(b)
    local who = X.nameOf(src)
    record(id, 'sold', item, n, total, tax, who)
    X.log(id, 'sale', total - tax, ('%d x %s sold for %s (town tax %s)'):format(n, labelOf(item), X.money(total), X.money(tax)), who)
    return fin(('You bought %d %s for %s.'):format(n, labelOf(item), X.money(total)))
end)

RegisterNetEvent('sb_business:counterSell', function(id, item, n, price)
    local src = source
    local X = B()
    if not X or not X.isReady() or X.busy[src] or type(id) ~= 'string' or not validItem(item) then return end
    local b = atCounter(src, id)
    if not b then return end
    X.busy[src] = true
    local function fin(msg) X.busy[src] = nil if msg then X.tell(src, msg, 6000) end if X.biz[id] then TriggerClientEvent('sb_business:counter', src, counterView(src, id)) end end
    if X.roleOf(X.cidOf(src), b) then return fin('You work here: put your goods on the shelf from the business book instead.') end
    n = int(n)
    local l = wanted[id] and wanted[id][item]
    if not l or not n or n < 1 then return fin() end
    if n > l.qty then return fin(('They only want %d.'):format(l.qty)) end
    if X.round(tonumber(price) or -1) ~= l.price then return fin(('The price changed: %s each now.'):format(X.money(l.price))) end
    local total = X.round(l.price * n)
    if total > b.balance then return fin('The business cannot pay for that many right now.') end
    if (pocket(src)[item] or 0) < n then return fin('You do not carry that many (worn or special items are not bought).') end
    local ch = X.charOf(src)
    if not ch or not take(src, item, n) then return fin() end
    b.balance = X.round(b.balance - total)
    X.saveBiz(b)
    ch.addCurrency(0, total)
    l.qty = l.qty - n
    if l.qty <= 0 then wanted[id][item] = nil end
    saveWanted(id, item)
    -- what the business buys goes straight onto its shelf (at the shelf price if it has one, else the town price)
    shelf[id] = shelf[id] or {}
    local s = shelf[id][item]
    if not s then
        local mn, mx = bounds(item)
        s = { label = labelOf(item), qty = 0, price = X.round(math.max(mn, math.min(mx, (base(item)) or mn))) }
        shelf[id][item] = s
    end
    s.qty = math.min(C.MaxQty, s.qty + n)
    saveShelf(id, item)
    local who = X.nameOf(src)
    record(id, 'bought', item, n, total, 0, who)
    X.log(id, 'bought', -total, ('%d x %s bought from a customer'):format(n, labelOf(item)), who)
    return fin(('You sold %d %s for %s.'):format(n, labelOf(item), X.money(total)))
end)

---------------------------------------------------------------------------
-- which counters are open, for everyone's client (the U prompt for customers)
---------------------------------------------------------------------------
local function openList()
    local out = {}
    for id in pairs(B().biz) do
        if operating(id) and hasGoods(id) then local c = B().conf(id) out[#out + 1] = { id = id, label = c.label, x = c.at.x, y = c.at.y, z = c.at.z } end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
RegisterNetEvent('sb_business:hello', function() local src = source if BIZ and BIZ.isReady() then TriggerClientEvent('sb_business:open', src, openList()) end end)

CreateThread(function()
    while not (BIZ and BIZ.isReady()) do Wait(1000) end
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business_shelf (biz VARCHAR(40) NOT NULL, item VARCHAR(64) NOT NULL, label VARCHAR(80) NOT NULL,
        qty INT NOT NULL DEFAULT 0, price DOUBLE NOT NULL DEFAULT 0, PRIMARY KEY (biz, item))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business_wanted (biz VARCHAR(40) NOT NULL, item VARCHAR(64) NOT NULL, label VARCHAR(80) NOT NULL,
        qty INT NOT NULL DEFAULT 0, price DOUBLE NOT NULL DEFAULT 0, PRIMARY KEY (biz, item))]])
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_business_sales (id INT AUTO_INCREMENT PRIMARY KEY, biz VARCHAR(40) NOT NULL, at BIGINT NOT NULL,
        kind VARCHAR(8) NOT NULL, item VARCHAR(64) NOT NULL, label VARCHAR(80) NOT NULL, qty INT NOT NULL, total DOUBLE NOT NULL, tax DOUBLE NOT NULL DEFAULT 0,
        who VARCHAR(80) NOT NULL DEFAULT '', KEY biz (biz, at))]])
    for _, r in ipairs(MySQL.query.await('SELECT item, label FROM items') or {}) do labels[r.item] = r.label end
    local n = 0
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_business_shelf') or {}) do
        if BIZ.biz[r.biz] then shelf[r.biz] = shelf[r.biz] or {} shelf[r.biz][r.item] = { label = r.label, qty = r.qty, price = r.price } n = n + 1 end
    end
    for _, r in ipairs(MySQL.query.await('SELECT * FROM sb_business_wanted') or {}) do
        if BIZ.biz[r.biz] then wanted[r.biz] = wanted[r.biz] or {} wanted[r.biz][r.item] = { label = r.label, qty = r.qty, price = r.price } end
    end
    print(('[sb_business] counters ready: %d shelf lines, %d known items'):format(n, lines(labels)))
    local lastPrune = 0
    while true do
        local list = openList()
        local key = json.encode(list)
        if key ~= lastOpen then lastOpen = key TriggerClientEvent('sb_business:open', -1, list) end
        if os.time() - lastPrune > 3600 then
            lastPrune = os.time()
            MySQL.update('DELETE FROM sb_business_sales WHERE at < ?', { os.time() - C.SalesKeep * 86400 })
        end
        Wait(5000)
    end
end)

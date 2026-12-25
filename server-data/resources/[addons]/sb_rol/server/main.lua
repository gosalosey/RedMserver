-- sb_rol (server): earning Rol (with a daily cap), the curiosity dealers, and buying from them. Every sum is decided here.
local Core = exports.vorp_core:GetCore()
local Inv = exports.vorp_inventory
local RES = GetCurrentResourceName()
local ready = false
local daily = {}                 -- cid -> { day, n }
local busy = {}
local dealerAt = {}              -- key -> vector4
local goods = {}
for _, g in ipairs(Config.Goods) do goods[g.id] = g end

local function today() return math.floor(os.time() / 86400) end
local function charOf(src) local u = Core.getUser(src) return u and u.getUsedCharacter or nil end
local function cidOf(src) local c = charOf(src) return c and tonumber(c.charIdentifier) or nil end
local function tell(src, msg, ms) Core.NotifyRightTip(src, msg, ms or 6000) end
local function isAdmin(src) if IsPlayerAceAllowed(src, 'group.admin') then return true end local u = Core.getUser(src) return u ~= nil and u.getGroup == 'admin' end
local function pos(src) local p = GetPlayerPed(src) if not p or p == 0 then return nil end return GetEntityCoords(p) end

local function dayOf(cid)
    local d = daily[cid]
    if not d or d.day ~= today() then
        local r = MySQL.single.await('SELECT day, n FROM sb_rol_daily WHERE cid = ?', { cid })
        d = (r and r.day == today()) and { day = r.day, n = r.n } or { day = today(), n = 0 }
        daily[cid] = d
    end
    return d
end

-- for other scripts (server side only): Give(src, amount, why, noCap) -> how much was given
local function give(src, amount, why, noCap)
    amount = math.floor(tonumber(amount) or 0)
    local c, cid = charOf(src), cidOf(src)
    if not ready or amount <= 0 or not c or not cid then return 0 end
    if not noCap then
        local d = dayOf(cid)
        local left = Config.DailyCap - d.n
        if left <= 0 then
            tell(src, ('You would have earned %d Rol for %s, but you have reached today\'s limit of %d.'):format(amount, why or 'that', Config.DailyCap))
            return 0
        end
        amount = math.min(amount, left)
        d.n = d.n + amount
        MySQL.insert('INSERT INTO sb_rol_daily (cid, day, n) VALUES (?,?,?) ON DUPLICATE KEY UPDATE day = VALUES(day), n = VALUES(n)', { cid, d.day, d.n })
    end
    c.addCurrency(2, amount)
    tell(src, ('You earned %d Rol for %s.'):format(amount, why or 'that'), 7000)
    print(('[sb_rol] char %s earned %d Rol: %s'):format(cid, amount, why or '?'))
    return amount
end
exports('Give', give)

-- the hunting hook: a perfect rare pelt or any legendary
exports('Hunted', function(src, name, perfect)
    if type(name) ~= 'string' then return end
    local n = name:lower()
    if n:find('legendary', 1, true) then return give(src, Config.Earn.legendary, 'a legendary ' .. name:gsub('^Legendary ', ''), true) end
    if not perfect or n:find('small', 1, true) then return end
    for _, w in ipairs(Config.RarePelts) do
        if n:find(w, 1, true) then return give(src, Config.Earn.rarePelt, 'a perfect ' .. name .. ' pelt') end
    end
end)

---------------------------------------------------------------------------
-- the dealers
---------------------------------------------------------------------------
local function atDealer(src)
    local p = pos(src)
    if not p then return nil end
    for k, v in pairs(dealerAt) do if #(p - vector3(v.x, v.y, v.z)) < Config.Dealer.reach + 2.5 then return k end end
end
local function view(src)
    local c, cid = charOf(src), cidOf(src)
    local d = dayOf(cid)
    local list = {}
    for _, g in ipairs(Config.Goods) do list[#list + 1] = { id = g.id, kind = g.kind, label = g.label, price = g.price, note = g.note } end
    return { rol = c.rol or 0, earned = d.n, cap = Config.DailyCap, goods = list, earn = Config.Earn }
end
RegisterNetEvent('sb_rol:open', function()
    local src = source
    if ready and atDealer(src) and cidOf(src) then TriggerClientEvent('sb_rol:shop', src, view(src)) end
end)

RegisterNetEvent('sb_rol:buy', function(id)
    local src = source
    local g = type(id) == 'string' and goods[id]
    local c = charOf(src)
    if not ready or busy[src] or not g or not c or not atDealer(src) then return end
    busy[src] = true
    local function done(msg) busy[src] = nil if msg then tell(src, msg, 7000) end if charOf(src) then TriggerClientEvent('sb_rol:shop', src, view(src)) end end
    if (c.rol or 0) < g.price then return done(('That costs %d Rol. You have %d.'):format(g.price, c.rol or 0)) end
    if g.kind == 'kit' then
        if not Inv:canCarryItem(src, g.item, 1) then return done('Your satchel is too full.') end
        c.removeCurrency(2, g.price)
        if Inv:addItem(src, g.item, 1) == false then c.addCurrency(2, g.price) return done('Something went wrong; your Rol is back.') end
        print(('[sb_rol] char %s bought %s for %d Rol'):format(cidOf(src), g.id, g.price))
        return done(('You bought the %s. Build it from the Curiosities page of your building book.'):format(g.label))
    elseif g.kind == 'horse' then
        if GetResourceState('sb_stables') ~= 'started' then return done('The stables are closed right now.') end
        c.removeCurrency(2, g.price)
        local ok, given = pcall(function() return exports.sb_stables:Grant(src, 'horse', g.model, g.label) end)
        if not ok or not given then c.addCurrency(2, g.price) return done('The stable could not take the horse just now; your Rol is back.') end
        print(('[sb_rol] char %s bought %s for %d Rol'):format(cidOf(src), g.id, g.price))
        return done(('The %s is waiting for you at any stable.'):format(g.label))
    end
    done()
end)

AddEventHandler('playerDropped', function() busy[source] = nil end)

local function loadDealers()
    for k, v in pairs(Config.Dealers) do dealerAt[k] = v.at end
    local ok, t = pcall(json.decode, LoadResourceFile(RES, 'dealers.json') or '')
    if ok and type(t) == 'table' then for k, v in pairs(t) do if dealerAt[k] and type(v) == 'table' then dealerAt[k] = vector4(v[1], v[2], v[3], v[4]) end end end
end
local function sendDealers(target)
    local out = {}
    for k, v in pairs(dealerAt) do out[#out + 1] = { key = k, x = v.x, y = v.y, z = v.z, h = v.w } end
    TriggerClientEvent('sb_rol:dealers', target or -1, out)
end
RegisterNetEvent('sb_rol:dealersPlease', function() sendDealers(source) end)
RegisterCommand('roldealer', function(src)
    if src == 0 or not isAdmin(src) then return end
    local p = pos(src)
    if not p then return end
    local best, bd
    for k, v in pairs(dealerAt) do local d = #(p - vector3(v.x, v.y, v.z)) if not bd or d < bd then best, bd = k, d end end
    dealerAt[best] = vector4(p.x, p.y, p.z - 1.0, GetEntityHeading(GetPlayerPed(src)))
    local save = {}
    for k, v in pairs(dealerAt) do save[k] = { v.x, v.y, v.z, v.w } end
    SaveResourceFile(RES, 'dealers.json', json.encode(save), -1)
    sendDealers()
    tell(src, ('Moved the %s curiosity dealer here.'):format(Config.Dealers[best].label))
end, false)

MySQL.ready(function()
    MySQL.query.await('CREATE TABLE IF NOT EXISTS sb_rol_daily (cid INT PRIMARY KEY, day INT NOT NULL, n INT NOT NULL DEFAULT 0)')
    loadDealers()
    ready = true
    sendDealers()
    local n = 0 for _ in pairs(dealerAt) do n = n + 1 end
    print(('[sb_rol] ready: %d curiosity dealers, %d goods, %d Rol a day'):format(n, #Config.Goods, Config.DailyCap))
end)

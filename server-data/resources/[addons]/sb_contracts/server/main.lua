-- Haul contracts (server): chooses the order and the drop-off, prices it by distance, checks and takes the goods, pays.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local rest, earned, busy = {}, {}, {}   -- charid -> time a new order is allowed; charid -> { hour, sum }; src -> lock

local function tell(src, msg) Core.NotifyRightTip(src, msg, 5000) end
local function character(src)                     -- nil until a character is chosen
    local u = Core.getUser(src)
    local c = u and u.getUsedCharacter
    return c and c.charIdentifier and c or nil
end
local function where(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    return GetEntityCoords(ped)
end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function close(p, at, r) return dist(p, at) < r and math.abs(p.z - at.z) < 8.0 end
local function now() return os.time() end
local function money(v) return math.floor(v * 100 + .5) / 100 end

-- the order is kept per character, so it survives a relog or a server restart
local function load(id) local s = GetResourceKvpString('c:' .. id) return s and json.decode(s) or nil end
local function save(id, c) if c then SetResourceKvp('c:' .. id, json.encode(c)) else DeleteResourceKvp('c:' .. id) end end
local function current(id)
    local c = load(id)
    if c and c.till < now() then save(id, nil) return nil, true end
    return c
end

local function send(src, c)
    TriggerClientEvent('sb_contracts:order', src, c and { label = c.label, count = c.count, pay = c.pay, store = c.store, drop = c.drop,
        km = c.km, till = c.till - now() } or nil)
end

function Price(store, drop, worth)                       -- dollars for hauling from the store to the drop-off
    local km = dist(Config.Stores[store].at, Config.Drops[drop].at) / 1000
    return money(math.min(Config.MaxPay, (Config.Base + Config.PerKm * km) * worth)), km
end

RegisterNetEvent('sb_contracts:hello', function()
    local src = source
    local c = character(src)
    if not c then return end
    local o, gone = current(c.charIdentifier)
    if gone then tell(src, 'Your haul order ran out of time and was called off.') end
    send(src, o)
end)

RegisterNetEvent('sb_contracts:take', function(store, kind)
    local src = source
    local s = math.type(store) == 'integer' and Config.Stores[store]
    local list = (kind == 'timber' or kind == 'stone') and Config.Orders[kind]
    local p, c = where(src), character(src)
    if not s or not list or not p or not c or not close(p, s.at, Config.Reach + 1.0) then return end
    local id = c.charIdentifier
    local o = current(id)
    if o then
        if o.store == store then                         -- asking again at the same counter calls it off
            save(id, nil)
            rest[id] = now() + Config.Rest
            tell(src, 'Order called off.')
            return send(src, nil)
        end
        return tell(src, 'You already have a haul order. Finish it first.')
    end
    if (rest[id] or 0) > now() then return tell(src, 'No orders right now. Come back in a minute.') end
    local e = earned[id]
    if e and e.hour == now() // 3600 and e.sum >= Config.HourCap then return tell(src, "That's all the hauling work for this hour.") end
    local drops = {}
    for i, d in ipairs(Config.Drops) do if dist(d.at, s.at) >= Config.MinTrip then drops[#drops + 1] = i end end
    if #drops == 0 then return end
    local pick, drop = list[math.random(#list)], drops[math.random(#drops)]
    local pay, km = Price(store, drop, pick.worth)
    o = { item = pick.item, label = pick.label, count = math.random(pick.from, pick.to), store = store, drop = drop,
        pay = pay, km = math.floor(km * 10 + .5) / 10, till = now() + Config.TimeLimit * 60 }
    save(id, o)
    tell(src, ('Bring %d %s to %s. Pays $%.2f.'):format(o.count, o.label, Config.Drops[drop].name, pay))
    send(src, o)
end)

RegisterNetEvent('sb_contracts:deliver', function()
    local src = source
    if busy[src] then return end
    local p, c = where(src), character(src)
    if not p or not c then return end
    local id = c.charIdentifier
    local o, gone = current(id)
    if gone then tell(src, 'Your haul order ran out of time and was called off.') return send(src, nil) end
    if not o or not close(p, Config.Drops[o.drop].at, Config.DropReach + 1.0) then return end
    busy[src] = true
    local have = tonumber(Inv:getItemCount(src, nil, o.item)) or 0
    if have < o.count then
        busy[src] = nil
        return tell(src, ('You have %d of the %d %s they want.'):format(have, o.count, o.label))
    end
    if Inv:subItem(src, o.item, o.count) == false then busy[src] = nil return end
    save(id, nil)
    rest[id] = now() + Config.Rest
    local hour = now() // 3600
    local e = earned[id]
    if not e or e.hour ~= hour then e = { hour = hour, sum = 0 } earned[id] = e end
    local pay = money(math.max(0, math.min(o.pay, Config.HourCap - e.sum)))
    e.sum = e.sum + pay
    if pay > 0 then c.addCurrency(0, pay) end
    tell(src, pay > 0 and ('Delivered. You got $%.2f.'):format(pay) or 'Delivered, but you have earned all you can from hauling this hour.')
    busy[src] = nil
    send(src, nil)
end)

AddEventHandler('playerDropped', function() busy[source] = nil end)

-- Mail job (server): draws the addresses, checks that the parcel really went there, pays.
local Core = exports.vorp_core:GetCore()
local rounds, rest, earned, last = {}, {}, {}, {}          -- by player; rest and earned by character

local function tell(src, m) Core.NotifyRightTip(src, m, 6000) end
local function character(src) local u = Core.getUser(src); local c = u and u.getUsedCharacter; return c and c.charIdentifier and c or nil end
local function where(src) local p = GetPlayerPed(src); return p and p ~= 0 and GetEntityCoords(p) or nil end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function near(p, at, r) return dist(p, at) < r and math.abs(p.z - at.z) < 6.0 end
local function cents(v) return math.floor(v * 100 + .5) / 100 end
local function often(src) local t = GetGameTimer(); if t < (last[src] or 0) then return true end last[src] = t + 500 end

local function room(id)
    local h, e = os.time() // 3600, earned[id]
    if not e or e.hour ~= h then e = { hour = h, sum = 0 }; earned[id] = e end
    return math.max(0, Config.HourCap - e.sum), e
end
local function pay(c, v)                                   -- -> what was really paid
    local left, e = room(c.charIdentifier)
    v = cents(math.min(v, left))
    if v > 0 then e.sum = e.sum + v; c.addCurrency(0, v) end
    return v
end
local function view(src)
    local r = rounds[src]
    TriggerClientEvent('sb_mail:round', src, r and { office = r.office, stop = r.list[r.n], n = r.n, of = #r.list, secs = r.till - os.time() } or nil)
end
local function finish(src, msg)
    local r = rounds[src]
    if not r then return end
    rounds[src] = nil
    rest[r.char] = os.time() + Config.Rest
    view(src)
    if msg then tell(src, msg) end
end
local function current(src)                                -- the player's round, if it is still theirs and in time
    local r, c = rounds[src], character(src)
    if not r then return end
    if not c or c.charIdentifier ~= r.char then return finish(src) end
    if r.till < os.time() then return finish(src, 'You took too long. The post office gave your round to somebody else.') end
    return r, c
end

RegisterNetEvent('sb_mail:start', function(i)
    local src = source
    if often(src) then return end
    local o, p, c = math.type(i) == 'integer' and Config.Offices[i], where(src), character(src)
    if not o or not p or not c or rounds[src] or not near(p, o.at, Config.Reach + 2.0) then return end
    local id = c.charIdentifier
    if (rest[id] or 0) > os.time() then return tell(src, 'The next bags are still being sorted. Come back in a minute.') end
    if room(id) <= 0 then return tell(src, 'You have earned all you can from the mail this hour.') end
    local list = {}
    for n = 1, #o.stops do list[n] = n end
    for n = #list, 2, -1 do local m = math.random(n); list[n], list[m] = list[m], list[n] end
    for n = #list, Config.Parcels + 1, -1 do list[n] = nil end
    rounds[src] = { char = id, office = i, list = list, n = 1, from = o.at, since = GetGameTimer(), till = os.time() + Config.Minutes * 60 }
    view(src)
    tell(src, ('%d parcels are on the cart outside. Carry each one to its door.'):format(#list))
end)

RegisterNetEvent('sb_mail:deliver', function()
    local src = source
    if often(src) then return end
    local r, c = current(src)
    local p = where(src)
    local s = r and r.list[r.n] and Config.Offices[r.office].stops[r.list[r.n]]
    if not s or not p or not near(p, s.at, Config.Reach + 2.0) then return end
    local far, took = dist(r.from, s.at), (GetGameTimer() - r.since) / 1000
    local v = took >= far / Config.TopSpeed and pay(c, math.min(Config.MaxPay, Config.Base + Config.PerKm * far / 1000)) or 0
    r.n, r.from, r.since = r.n + 1, s.at, GetGameTimer()
    local money = v > 0 and ('You got $%.2f.'):format(v) or 'No pay for this one.'
    view(src)
    tell(src, r.list[r.n] and 'Parcel delivered. ' .. money or ('Last parcel delivered. %s Bring the cart back to the post office.'):format(money))
end)

local function isBack(src, net, office)                    -- is that really a mail cart, theirs, and standing at the office?
    if math.type(net) ~= 'integer' then return false end
    local e = NetworkGetEntityFromNetworkId(net)
    return e and e ~= 0 and DoesEntityExist(e) and NetworkGetEntityOwner(e) == src
        and (GetEntityModel(e) & 0xFFFFFFFF) == (joaat(Config.Cart) & 0xFFFFFFFF) and dist(GetEntityCoords(e), office.at) < 60.0
end
RegisterNetEvent('sb_mail:finish', function(net)           -- at the counter: hand in the round, or give up
    local src = source
    if often(src) then return end
    local r, c = current(src)
    local p = where(src)
    local office = r and Config.Offices[r.office]
    if not r or not p or not near(p, office.at, Config.Reach + 2.0) then return end
    if r.list[r.n] then return finish(src, 'You handed the rest of the parcels back.') end
    local v = isBack(src, net, office) and pay(c, Config.Return) or 0
    finish(src, v > 0 and ('Round finished. You got $%.2f for bringing the cart back.'):format(v) or 'Round finished. Thank you.')
end)

AddEventHandler('playerDropped', function()
    local src = source
    rounds[src], last[src] = nil, nil
end)
print('[sb_mail] ready: ' .. #Config.Offices .. ' post offices')

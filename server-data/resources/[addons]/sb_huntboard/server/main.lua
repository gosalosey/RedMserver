-- Hunting contracts (server). vorp_hunting tells us about each sale with: TriggerEvent('sb_huntboard:sold', src, name, tier, context)
-- tier: 1 poor, 2 good, 3 perfect pelt; nil for a whole carcass.
local Core = exports.vorp_core:GetCore()
local rest, earned = {}, {}

local function tell(src, msg) Core.NotifyRightTip(src, msg, 5000) end
local function character(src)
    local u = Core.getUser(src)
    local c = u and u.getUsedCharacter
    return c and c.charIdentifier and c or nil
end
local function where(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    return GetEntityCoords(ped)
end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function atButcher(p, reach)
    for i, b in ipairs(Config.Butchers) do if dist(p, b.at) < reach then return i end end
end
local function now() return os.time() end
local function load(id) local s = GetResourceKvpString('h:' .. id) return s and json.decode(s) or nil end
local function save(id, c) if c then SetResourceKvp('h:' .. id, json.encode(c)) else DeleteResourceKvp('h:' .. id) end end
local function current(id)
    local c = load(id)
    if c and c.till < now() then save(id, nil) return nil, true end
    return c
end
local function send(src, c)
    TriggerClientEvent('sb_huntboard:contract', src, c and { name = c.name, need = c.need, got = c.got, good = c.good, bonus = c.bonus,
        left = c.till - now() } or nil)
end
local function skillAdd(src, n)
    if GetResourceState('sb_skills') == 'started' then pcall(function() exports.sb_skills:Add(src, 'hunting', n) end) end
end

RegisterNetEvent('sb_huntboard:hello', function()
    local src = source
    local c = character(src)
    if not c then return end
    local o, gone = current(c.charIdentifier)
    if gone then tell(src, 'Your hunting contract ran out of time.') end
    send(src, o)
end)

RegisterNetEvent('sb_huntboard:take', function()
    local src = source
    local p, c = where(src), character(src)
    if not p or not c or not atButcher(p, Config.Reach + 1.0) then return end
    local id = c.charIdentifier
    local o = current(id)
    if o then
        save(id, nil)
        rest[id] = now() + Config.Rest
        tell(src, 'Contract dropped.')
        return send(src, nil)
    end
    if (rest[id] or 0) > now() then return tell(src, 'No new contracts yet. Check back in a couple of minutes.') end
    local k = Config.Contracts[math.random(#Config.Contracts)]
    o = { name = k.name, need = math.random(k.from, k.to), got = 0, good = k.good == true, bonus = k.bonus, xp = k.xp, till = now() + Config.TimeLimit * 60 }
    save(id, o)
    tell(src, ('Contract: bring %d %s%s to any butcher. Bonus $%d.'):format(o.need, o.name, o.good and ' (good or perfect pelts, or whole)' or '', o.bonus))
    send(src, o)
end)

AddEventHandler('sb_huntboard:sold', function(src, name, tier, context)
    if type(src) ~= 'number' or type(name) ~= 'string' then return end
    local c = character(src)
    if not c then return end
    local id = c.charIdentifier
    local o = current(id)
    if not o or o.name ~= name then return end
    local p = where(src)
    if not p or not atButcher(p, Config.SellReach) then return end            -- only a real sale at a butcher counts
    if context == 'skinned' then return end
    if o.good and context == 'pelt' and (tonumber(tier) or 0) < 2 then
        return tell(src, 'That pelt is too poor for your contract.')
    end
    o.got = o.got + 1
    if o.got < o.need then
        save(id, o)
        tell(src, ('Contract: %d of %d %s.'):format(o.got, o.need, o.name))
        return send(src, o)
    end
    save(id, nil)
    rest[id] = now() + Config.Rest
    local hour = now() // 3600
    local e = earned[id]
    if not e or e.hour ~= hour then e = { hour = hour, sum = 0 } earned[id] = e end
    local pay = math.max(0, math.min(o.bonus, Config.HourCap - e.sum))
    e.sum = e.sum + pay
    if pay > 0 then c.addCurrency(0, pay) end
    skillAdd(src, o.xp)
    if math.random() < 0.10 and GetResourceState('sb_treasure') == 'started' then
        pcall(function() exports.sb_treasure:GiveMap(src) end)
    end
    tell(src, pay > 0 and ('Contract done! Bonus $%d.'):format(pay) or 'Contract done, but you have earned all the bonuses you can this hour.')
    send(src, nil)
end)

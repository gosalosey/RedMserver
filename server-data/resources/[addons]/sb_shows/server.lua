-- Picture shows and the stage (server): sells tickets (the server checks the money and that you stand at the ticket man),
-- picks the film on the bill, and keeps moved ticket-man spots in spots.json (never touched by updates).
local Core = exports.vorp_core:GetCore()
local tickets = {}   -- [src] = { [houseId] = expires (os.time) }
local spots = json.decode(LoadResourceFile(GetCurrentResourceName(), 'spots.json') or '') or {}

local function house(id) for _, h in ipairs(Config.Houses) do if h.id == id then return h end end end
local function sellerAt(h)
    local s = spots[h.id]
    if s then return vector4(s.x, s.y, s.z, s.h) end
    return h.seller
end
local function film(now)
    return (math.floor((now or os.time()) / Config.FilmEvery) % #Config.Films) + 1
end
local function sendSpots(to)
    local out = {}
    for _, h in ipairs(Config.Houses) do local s = sellerAt(h); out[h.id] = { x = s.x, y = s.y, z = s.z, h = s.w } end
    TriggerClientEvent('sb_shows:spots', to, out)
end

RegisterNetEvent('sb_shows:hello', function() sendSpots(source) end)

RegisterNetEvent('sb_shows:buy', function(id)
    local src = source
    local h = type(id) == 'string' and house(id)
    if not h then return end
    local s = sellerAt(h)
    local ped = GetPlayerPed(src)
    if ped == 0 or #(GetEntityCoords(ped) - vector3(s.x, s.y, s.z)) > 4.0 then return end      -- must be standing at the ticket man
    local mine = tickets[src] or {}
    if (mine[h.id] or 0) > os.time() then
        return TriggerClientEvent('vorp:TipRight', src, 'You already have a ticket. Go on in.', 3000)
    end
    local user = Core.getUser(src)
    local char = user and user.getUsedCharacter
    if not char then return end
    if (tonumber(char.money) or 0) < h.price then
        return TriggerClientEvent('vorp:TipRight', src, ('A ticket costs $%.2f. You do not have enough.'):format(h.price), 3500)
    end
    char.removeCurrency(0, h.price)
    mine[h.id] = os.time() + Config.TicketFor
    tickets[src] = mine
    local f = film()
    TriggerClientEvent('sb_shows:ticket', src, h.id, Config.TicketFor, f)
    local what = h.kind == 'film' and ('Today: ' .. Config.Films[f].name) or 'Tonight: the cancan dancers'
    TriggerClientEvent('vorp:TipRight', src, ('Ticket bought for $%.2f. %s. Go on in.'):format(h.price, what), 5000)
end)

-- the client says the ticket is used up (walked out after the show started)
RegisterNetEvent('sb_shows:used', function(id)
    local src = source
    if tickets[src] and type(id) == 'string' then tickets[src][id] = nil end
end)

AddEventHandler('playerDropped', function() tickets[source] = nil end)

local function isAdmin(src)
    if IsPlayerAceAllowed(src, 'group.admin') then return true end
    local user = Core.getUser(src)
    return user ~= nil and user.getGroup == 'admin'
end

-- /showseller: an admin standing where the ticket man should be moves the nearest one there (facing where you face)
RegisterCommand('showseller', function(src)
    if src == 0 or not isAdmin(src) then return end
    local ped = GetPlayerPed(src)
    local at = GetEntityCoords(ped)
    local best, bd
    for _, h in ipairs(Config.Houses) do
        local d = #(at - h.hall)
        if not bd or d < bd then best, bd = h, d end
    end
    if not best or bd > 60.0 then
        return TriggerClientEvent('vorp:TipRight', src, 'No theatre near here.', 3000)
    end
    spots[best.id] = { x = at.x, y = at.y, z = at.z - 1.0, h = GetEntityHeading(ped) }
    SaveResourceFile(GetCurrentResourceName(), 'spots.json', json.encode(spots), -1)
    sendSpots(-1)
    TriggerClientEvent('vorp:TipRight', src, 'The ticket man for ' .. best.name .. ' now stands here.', 4000)
end, false)

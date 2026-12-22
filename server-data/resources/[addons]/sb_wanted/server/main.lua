-- Wanted record (server). Others call: exports.sb_wanted:Add(src, points, 'what'), :Tier(src), :PriceFactor(src)
local Core = exports.vorp_core:GetCore()
local cache, lastKill, busy = {}, {}, {}

local function tell(src, msg) Core.NotifyRightTip(src, msg, 6000) end
local function character(src) local u = Core.getUser(src) local c = u and u.getUsedCharacter return c and c.charIdentifier and c or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end return GetEntityCoords(ped) end
local function load(id)
    if not cache[id] then
        local s = GetResourceKvpString('w:' .. id)
        cache[id] = s and json.decode(s) or { points = 0, crimes = {} }
        cache[id].crimes = cache[id].crimes or {}
    end
    return cache[id]
end
local function save(id) SetResourceKvp('w:' .. id, json.encode(cache[id])) end
function TierOf(points)
    local t = Config.Tiers[1]
    for _, x in ipairs(Config.Tiers) do if points >= x[1] then t = x end end
    return t
end
local function send(src, r) TriggerClientEvent('sb_wanted:record', src, math.floor(r.points), TierOf(r.points)[2], TierOf(r.points)[4]) end

function Add(src, points, what)
    local c = character(src)
    if not c or type(points) ~= 'number' or points <= 0 or points ~= points then return end
    local id = c.charIdentifier
    local r = load(id)
    local before = TierOf(r.points)[2]
    r.points = math.min(Config.Max, r.points + points)
    if type(what) == 'string' then r.crimes[what] = (r.crimes[what] or 0) + 1 end
    save(id)
    local after = TierOf(r.points)[2]
    if after ~= before then tell(src, ('Your reputation has spread: you are now known as %s.'):format(after)) end
    send(src, r)
end
function Tier(src) local c = character(src) return c and TierOf(load(c.charIdentifier).points)[2] or 'Clean' end
function PriceFactor(src) local c = character(src) return c and TierOf(load(c.charIdentifier).points)[3] or 1 end
exports('Add', Add)
exports('Tier', Tier)
exports('PriceFactor', PriceFactor)

-- the game reports a killing it saw you do (only ever raises your own record)
RegisterNetEvent('sb_wanted:kill', function(lawman)
    local src = source
    local t = GetGameTimer()
    if (lastKill[src] or 0) + 2500 > t then return end
    lastKill[src] = t
    if lawman == true then Add(src, Config.Points.lawman, 'killing a lawman') else Add(src, Config.Points.civilian, 'murder') end
end)

RegisterNetEvent('sb_wanted:hello', function()
    local src = source
    local c = character(src)
    if c then send(src, load(c.charIdentifier)) end
end)

RegisterCommand('record', function(src)
    local c = character(src)
    if not c then return end
    local r = load(c.charIdentifier)
    local t = TierOf(r.points)
    local list = {}
    for what, n in pairs(r.crimes) do list[#list + 1] = ('%s x%d'):format(what, n) end
    tell(src, ('Record: %s (%d points). %s%s'):format(t[2], math.floor(r.points), #list > 0 and ('On file: ' .. table.concat(list, ', ') .. '. ') or 'Nothing on file. ',
        r.points >= 1 and ('Fine to clear it: $%.2f at any sheriff\'s office.'):format(math.floor(r.points) * Config.FinePerPoint) or ''))
end, false)

RegisterNetEvent('sb_wanted:pay', function()
    local src = source
    if busy[src] then return end
    local c, p = character(src), where(src)
    if not c or not p then return end
    local near = false
    for _, o in ipairs(Config.Offices) do if #(p - o.at) < Config.OfficeReach + 1.5 then near = true end end
    if not near then return end
    local r = load(c.charIdentifier)
    local fine = math.floor(r.points) * Config.FinePerPoint
    if fine <= 0 then return tell(src, '"Your record\'s clean. Go on."') end
    busy[src] = true
    if (tonumber(c.money) or 0) < fine then busy[src] = nil return tell(src, ('Your fine is $%.2f. Come back when you have it.'):format(fine)) end
    c.removeCurrency(0, fine)
    r.points, r.crimes = 0, {}
    save(c.charIdentifier)
    send(src, r)
    busy[src] = nil
    tell(src, ('You paid $%.2f. Your record is clean.'):format(fine))
end)

CreateThread(function()                                  -- records fade while you are online
    while true do
        Wait(60000)
        for _, s in ipairs(GetPlayers()) do
            local src = tonumber(s)
            local c = character(src)
            if c then
                local r = load(c.charIdentifier)
                if r.points > 0 then
                    local before = math.floor(r.points)
                    r.points = math.max(0, r.points - 1 / Config.FadeMinutes)
                    save(c.charIdentifier)
                    if math.floor(r.points) ~= before then send(src, r) end
                end
            end
        end
    end
end)
AddEventHandler('playerDropped', function()
    local c = character(source)
    if c then cache[c.charIdentifier] = nil end
    lastKill[source], busy[source] = nil, nil
end)

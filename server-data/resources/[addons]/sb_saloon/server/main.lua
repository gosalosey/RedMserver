-- Saloon company (server): opening hours, the money, and who is upstairs.
local Core = exports.vorp_core:GetCore()
local busy, last = {}, {}            -- saloon -> { src, at }; src -> when they last went
local moved = json.decode(LoadResourceFile(GetCurrentResourceName(), 'spots.json') or '') or {}
local LONGEST = 60                   -- seconds; after that she is free again whatever happened

local function tell(src, m) Core.NotifyRightTip(src, m, 4000) end
local function night()
    local ok, t = pcall(function() return exports.weathersync:getTime() end)
    local h = ok and t and t.hour or 12
    return h >= Config.From or h < Config.Till
end
local function at(id) local m = moved[id]; return m and vector3(m.x, m.y, m.z) or Config.Saloons[id].seed end
local function near(src, p, reach)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return false end
    local c = GetEntityCoords(ped)
    return (c.x - p.x) ^ 2 + (c.y - p.y) ^ 2 + (c.z - p.z) ^ 2 < reach * reach
end
local function free(id, src)
    if busy[id] and (not src or busy[id].src == src) then busy[id] = nil; TriggerClientEvent('sb_saloon:busy', -1, id, nil) end
end

CreateThread(function()
    while true do
        local n = night()
        if GlobalState.saloonNight ~= n then GlobalState.saloonNight = n end
        for id, b in pairs(busy) do if os.time() - b.at > LONGEST then free(id) end end
        Wait(5000)
    end
end)

RegisterNetEvent('sb_saloon:hello', function()
    local who = {}
    for id, b in pairs(busy) do who[id] = b.src end
    TriggerClientEvent('sb_saloon:state', source, moved, who)
end)
RegisterNetEvent('sb_saloon:start', function(id)
    local src = source
    local s = type(id) == 'string' and Config.Saloons[id]
    local function no(m) if m then tell(src, m) end TriggerClientEvent('sb_saloon:no', src) end
    if not s or not near(src, at(id), 12.0) then return no() end
    if not night() then return no('Come back after dark.') end
    if busy[id] then return no('She is with somebody else. Try again in a minute.') end
    for _, b in pairs(busy) do if b.src == src then return no() end end
    if last[src] and os.time() - last[src] < Config.Cooldown then return no('"Catch your breath first, honey."') end
    local user = Core.getUser(src)
    local c = user and user.getUsedCharacter
    if not c then return no() end
    if (tonumber(c.money) or 0) < s.price then return no(('"That will be $%d, honey. Come back when you have it."'):format(s.price)) end
    busy[id], last[src] = { src = src, at = os.time() }, os.time()
    c.removeCurrency(0, s.price)
    TriggerClientEvent('sb_saloon:busy', -1, id, src)
    TriggerClientEvent('sb_saloon:go', src, s.price, math.random(#s.doors))
end)
RegisterNetEvent('sb_saloon:finish', function(id) if type(id) == 'string' then free(id, source) end end)
AddEventHandler('playerDropped', function()
    last[source] = nil
    for id, b in pairs(busy) do if b.src == source then free(id) end end
end)

RegisterCommand('saloonspot', function(src)              -- admins: she stands where you stand, facing the way you face
    if src == 0 then return end
    if not (IsPlayerAceAllowed(src, 'group.admin') or IsPlayerAceAllowed(src, 'command')) then return tell(src, 'Admins only.') end
    for id in pairs(Config.Saloons) do
        if near(src, Config.Saloons[id].seed, 30.0) then
            local ped = GetPlayerPed(src)
            local p = GetEntityCoords(ped)
            moved[id] = { x = p.x, y = p.y, z = p.z, h = GetEntityHeading(ped) }
            SaveResourceFile(GetCurrentResourceName(), 'spots.json', json.encode(moved), -1)
            TriggerClientEvent('sb_saloon:state', -1, moved)
            return tell(src, 'She now stands here: ' .. Config.Saloons[id].label)
        end
    end
    tell(src, 'You are not in one of the saloons.')
end, false)
print('[sb_saloon] ready')

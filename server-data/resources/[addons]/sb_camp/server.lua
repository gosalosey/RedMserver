-- Tents and bedrolls (server): the item leaves the satchel when it is put down and comes back when it is packed up.
-- What stands outside is written down per character, so after a crash or a restart it is handed back at the next login.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local asked, busy, props = {}, {}, {}

local function tell(src, m) Core.NotifyRightTip(src, m, 5000) end
local function id(src) local u = Core.getUser(src); local c = u and u.getUsedCharacter; return c and c.charIdentifier or nil end
local function key(c) return 'out:' .. c end
local function locked(src, f) if busy[src] then return end busy[src] = true; local ok, e = pcall(f); busy[src] = nil; if not ok then print('[sb_camp] ' .. tostring(e)) end end
local function tidy(src)                                   -- takes away what this player put in the world
    for _, net in ipairs(props[src] or {}) do local e = NetworkGetEntityFromNetworkId(net); if e and e ~= 0 and DoesEntityExist(e) then DeleteEntity(e) end end
    props[src] = nil
end
local function giveBack(src, c)
    local item = GetResourceKvpString(key(c))
    if not item or not Config.Things[item] then return end
    DeleteResourceKvp(key(c))                              -- first, so it can never be handed out twice
    if Inv:addItem(src, item, 1) == false then SetResourceKvp(key(c), item) return end
    return item
end

for item in pairs(Config.Things) do
    Inv:registerUsableItem(item, function(data)
        local src = data.source
        local c = id(src)
        if not c then return end
        Inv:closeInventory(src)
        if GetResourceKvpString(key(c)) then return tell(src, 'Pack up your other camp first.') end
        asked[src] = { item = item, till = GetGameTimer() + 15000 }
        TriggerClientEvent('sb_camp:try', src, item)
    end, GetCurrentResourceName())
end

RegisterNetEvent('sb_camp:place', function()               -- the client found a place for what was just used
    local src = source
    local a, c = asked[src], id(src)
    if not a or not c or a.till < GetGameTimer() then return end
    asked[src] = nil
    locked(src, function()
        if GetResourceKvpString(key(c)) or (tonumber(Inv:getItemCount(src, nil, a.item)) or 0) < 1 then return end
        if Inv:subItem(src, a.item, 1) == false then return end
        SetResourceKvp(key(c), a.item)
        TriggerClientEvent('sb_camp:placed', src, a.item)
    end)
end)
RegisterNetEvent('sb_camp:props', function(list)           -- remembered so they go away with their owner
    local src = source
    local c = id(src)
    if type(list) ~= 'table' or not c or not GetResourceKvpString(key(c)) then return end
    local good = {}
    for i = 1, 2 do
        local net = math.type(list[i]) == 'integer' and list[i]
        local e = net and NetworkGetEntityFromNetworkId(net)
        if e and e ~= 0 and DoesEntityExist(e) and GetEntityType(e) == 3 and NetworkGetEntityOwner(e) == src then good[#good + 1] = net end
    end
    props[src] = good
end)
RegisterNetEvent('sb_camp:pack', function()
    local src = source
    local c = id(src)
    if not c then return end
    locked(src, function()
        local item = giveBack(src, c)
        tidy(src)
        TriggerClientEvent('sb_camp:packed', src)
        if item then tell(src, ('Your %s is back in your satchel.'):format(Config.Things[item].label)) end
    end)
end)

AddEventHandler('playerDropped', function() local src = source; tidy(src); asked[src], busy[src] = nil, nil end)

local Lib <const> = Import "/config"
local Config <const> = Lib.Config --[[@as vorp_herbs_config]]
local Core <const> = exports.vorp_core:GetCore()
local CoordsLooted <const> = {}
local PropsLooted <const> = {}

local function coordsKey(coords)
    return string.format("%.1f_%.1f_%.1f", coords.x, coords.y, coords.z) -- the same as in client.lua
end

-- (added) everybody sees which plants were just picked (no specks on them)
local Until, LastPick = {}, {}
local function tellPicked(key, minutes)
    Until[key] = os.time() + math.floor(minutes * 60)
    TriggerClientEvent("vorp_herbs:picked", -1, { [key] = minutes * 60 })
end
RegisterNetEvent("vorp_herbs:whatIsPicked", function()
    local list = {}
    for key, at in pairs(Until) do
        if at > os.time() then list[key] = at - os.time() else Until[key] = nil end
    end
    TriggerClientEvent("vorp_herbs:picked", source, list)
end)
AddEventHandler("playerDropped", function() LastPick[source] = nil end)

-- (added) herbs are worth money now: the player must stand at the plant, and picking takes its time
local function maySearch(src, value, coords, isProp)
    if (value.islocation == true) == (isProp == true) then return false end
    local spot = value.islocation and value.coords or coords
    if type(spot) ~= "vector3" and type(spot) ~= "table" then return false end
    local x, y, z = tonumber(spot.x), tonumber(spot.y), tonumber(spot.z)
    if not x or not y or not z then return false end
    local me = GetEntityCoords(GetPlayerPed(src))
    if not ((me.x - x) ^ 2 + (me.y - y) ^ 2 + (me.z - z) ^ 2 < 64.0) then return false end
    local now = GetGameTimer()
    if LastPick[src] and now - LastPick[src] < 3000 then return false end
    LastPick[src] = now
    return true
end

Core.Callback.Register("vorp_herbs:CheckItemsCapacity", function(source, callback, key, plantCoords, isProp)
    local _source = source
    local itemsToGive <const> = {}

    local value <const> = Config.Plants[key]
    if not value then
        return callback(false)
    end

    if not maySearch(_source, value, plantCoords, isProp) then
        return callback(false)
    end

    if isProp then
        local propKey <const> = coordsKey(plantCoords)
        if PropsLooted[propKey] then
            return callback(false, true)
        end
    else
        if CoordsLooted[key] then
            return callback(false, true)
        end
    end

    local rewardAmount <const> = math.random(value.minReward, value.maxReward)
    for _, rewardItem in ipairs(value.reward) do
        local canCarryItem <const> = exports.vorp_inventory:canCarryItem(_source, rewardItem, rewardAmount)
        if canCarryItem then
            local iteminfo <const> = exports.vorp_inventory:getItemDB(rewardItem)
            if iteminfo then
                table.insert(itemsToGive, { name = rewardItem, count = rewardAmount, label = iteminfo.label })
            end
        end
    end

    if #itemsToGive > 0 then
        for _, item in ipairs(itemsToGive) do
            local canCarryItem <const> = exports.vorp_inventory:canCarryItem(_source, item.name, item.count)
            if canCarryItem then
                exports.vorp_inventory:addItem(_source, item.name, item.count)
                Core.NotifyRightTip(_source, Config.Language.yougot .. item.count .. "x " .. item.label, 4000)
            else
                Core.NotifyRightTip(_source, Config.Language.noenoughspace, 4000)
            end
        end
        table.wipe(itemsToGive)
        if isProp then
            local propKey <const> = coordsKey(plantCoords)
            PropsLooted[propKey] = true
            tellPicked(propKey, value.cooldown)
            SetTimeout(value.cooldown * 60000, function()
                PropsLooted[propKey] = nil
            end)
        else
            CoordsLooted[key] = true
            tellPicked("spot" .. key, value.cooldown)
            SetTimeout(value.cooldown * 60000, function()
                CoordsLooted[key] = nil
            end)
        end
        return callback(true)
    end

    return callback(false)
end)

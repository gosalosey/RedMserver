-- Treasure maps (server): each map remembers its own spot (item metadata), so maps can be traded.
-- Other resources hand out maps with: exports.sb_treasure:GiveMap(src)
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local reading, digging = {}, {}   -- src -> map item id being followed; src -> dig started

local function tell(src, msg) Core.NotifyRightTip(src, msg, 6000) end
local function where(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    return GetEntityCoords(ped)
end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local DIRS = { 'east', 'north-east', 'north', 'north-west', 'west', 'south-west', 'south', 'south-east' }
local function dir(from, to)
    local a = math.deg(math.atan(to.y - from.y, to.x - from.x)) % 360
    return DIRS[math.floor((a + 22.5) / 45) % 8 + 1]
end
local function newSpot()
    local c = Config.Camps[math.random(#Config.Camps)]
    local a, d = math.random() * math.pi * 2, 15 + math.random() * 45
    local s = { x = c.x + math.cos(a) * d, y = c.y + math.sin(a) * d, z = c.z, cx = c.x, cy = c.y }
    local town, far
    for _, t in ipairs(Config.Towns) do
        local k = flat(t, c)
        if not far or k < far then town, far = t, k end
    end
    local paces = math.floor(d * 1.3 / 5 + .5) * 5
    s.clue = ('An old camp %s %s of %s. From the camp, walk about %d paces %s and dig where the ground is soft.')
        :format(far < 1000 and ('about ' .. math.floor(far / 100 + .5) * 100 .. ' yards') or (('%.1f miles'):format(far / 1609)), dir(town, c), town.name, paces, dir(c, s))
    return s
end
local function mapMeta(item) return type(item) == 'table' and type(item.metadata) == 'table' and item.metadata or {} end

function GiveMap(src)
    local s = newSpot()
    if not Inv:canCarryItem(src, 'treasure_map', 1) then return false end
    Inv:addItem(src, 'treasure_map', 1, { x = s.x, y = s.y, z = s.z, cx = s.cx, cy = s.cy, clue = s.clue, description = s.clue })
    tell(src, 'You found a treasure map! Use it from your satchel to read it.')
    return true
end
exports('GiveMap', GiveMap)

Inv:registerUsableItem('treasure_map', function(data)
    local src, item = data.source, data.item
    Inv:closeInventory(src)
    local m = mapMeta(item)
    if not m.x then                                       -- an old map with no spot yet: draw one
        local s = newSpot()
        m = { x = s.x, y = s.y, z = s.z, cx = s.cx, cy = s.cy, clue = s.clue, description = s.clue }
        Inv:setItemMetadata(src, item.id, m, 1)
    end
    reading[src] = item.id
    tell(src, m.clue)
    TriggerClientEvent('sb_treasure:follow', src, { x = m.x, y = m.y, z = m.z, clue = m.clue })
end, GetCurrentResourceName())

-- the game moved the spot onto solid ground near where the map says (only small moves are kept)
RegisterNetEvent('sb_treasure:ground', function(at)
    local src = source
    local id = reading[src]
    if not id or type(at) ~= 'table' or type(at.x) ~= 'number' or type(at.y) ~= 'number' or type(at.z) ~= 'number' then return end
    local item = Inv:getItemByMainId(src, id)
    local m = mapMeta(item)
    if not m.x or m.fixed or flat(at, m) > 25 then return end
    m.x, m.y, m.z, m.fixed = at.x, at.y, at.z, true
    Inv:setItemMetadata(src, id, m, 1)
end)

RegisterNetEvent('sb_treasure:dig', function()
    local src = source
    local id, p = reading[src], where(src)
    if not id or not p then return end
    local m = mapMeta(Inv:getItemByMainId(src, id))
    if not m.x then return end
    if flat(p, m) > Config.DigReach or math.abs(p.z - m.z) > 6 then return tell(src, 'Nothing here. Read the clue again.') end
    digging[src] = { t = GetGameTimer(), at = p, id = id }
    TriggerClientEvent('sb_treasure:digging', src, Config.DigSeconds)
end)

RegisterNetEvent('sb_treasure:dug', function()
    local src = source
    local d, p = digging[src], where(src)
    digging[src] = nil
    if not d or not p or GetGameTimer() - d.t < Config.DigSeconds * 1000 - 500 or flat(p, d.at) > 2.5 then return end
    local item = Inv:getItemByMainId(src, d.id)
    if not item or not mapMeta(item).x then return end
    if Inv:subItemID(src, d.id, nil, nil, 1) == false then return end
    reading[src] = nil
    local c = Core.getUser(src).getUsedCharacter
    local got = {}
    for _, l in ipairs(Config.Loot) do
        if math.random() * 100 < l[2] then
            local n = math.random(l[3], l[4])
            if l[1] == 'cash' then c.addCurrency(0, n) got[#got + 1] = '$' .. n
            elseif l[1] == 'gold' then c.addCurrency(1, n) got[#got + 1] = n .. ' gold'
            elseif l[1] == 'treasure_map' then
                if GiveMap(src) then got[#got + 1] = 'another map' end
            elseif Inv:canCarryItem(src, l[1], n) then Inv:addItem(src, l[1], n) got[#got + 1] = n .. ' ' .. l[1] end
        end
    end
    if GetResourceState('sb_rol') == 'started' and math.random() < 0.20 then pcall(function() exports.sb_rol:Give(src, 1, 'a treasure chest') end) end
    tell(src, 'You dug up a chest: ' .. table.concat(got, ', ') .. '.')
    TriggerClientEvent('sb_treasure:found', src)
end)

AddEventHandler('playerDropped', function() reading[source], digging[source] = nil, nil end)

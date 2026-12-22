-- Gold panning (server): checks the pan, times the work, hands out what was in it.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local jobs, last = {}, {}                   -- src -> { at, from }; src -> when they last began

-- skills (sb_skills): XP for the work, and a small bonus at higher levels; does nothing if sb_skills is not running
local function skillOn() return GetResourceState('sb_skills') == 'started' end
local function skillAdd(src, s, n) if skillOn() then pcall(function() exports.sb_skills:Add(src, s, n) end) end end
local function skillPerk(src, s) if not skillOn() then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, s) end) return ok and tonumber(v) or 1 end
local function skillLucky(src, s) if not skillOn() then return false end local ok, v = pcall(function() return exports.sb_skills:Lucky(src, s) end) return ok and v == true end

local function tell(src, msg) Core.NotifyRightTip(src, msg, 4000) end
local function where(src)
    local ped = GetPlayerPed(src)
    return ped and ped ~= 0 and GetEntityCoords(ped) or nil
end
local function has(src) return Inv:getItem(src, Config.Pan) ~= nil end

local asked = {}
RegisterNetEvent('sb_goldpan:have', function()           -- in the water: is there a pan in the satchel?
    local src, now = source, GetGameTimer()
    if (asked[src] or -1e9) + 800 > now then return end
    asked[src] = now
    TriggerClientEvent('sb_goldpan:have', src, has(src))
end)
RegisterNetEvent('sb_goldpan:start', function()
    local src, now = source, GetGameTimer()
    local at = where(src)
    jobs[src] = nil
    if not at or (last[src] or -1e9) + 500 > now then return TriggerClientEvent('sb_goldpan:no', src) end
    last[src] = now
    if not has(src) then
        TriggerClientEvent('sb_goldpan:have', src, false)
        return TriggerClientEvent('sb_goldpan:no', src)
    end
    local first = Config.Finds[1]
    if not Inv:canCarryItem(src, first[1], first[4]) then tell(src, 'Your satchel is too full.'); return TriggerClientEvent('sb_goldpan:no', src) end
    jobs[src] = { at = now, from = at }
    TriggerClientEvent('sb_goldpan:go', src)
end)

local function wear(src)
    local item = Inv:getItem(src, Config.Pan)
    if not item then return end
    local meta = item.metadata or {}
    local left = math.min(tonumber(meta.durability) or Config.PanLife, Config.PanLife) - 1
    if left <= 0 then
        Inv:subItem(src, Config.Pan, 1, meta)
        tell(src, 'Your gold pan wore through.')
        return
    end
    local new = {}
    for a, b in pairs(meta) do new[a] = b end
    new.durability, new.description = left, 'Condition ' .. left .. ' of ' .. Config.PanLife
    Inv:setItemMetadata(src, item.id, new, 1)
    if left == 10 then tell(src, 'Your gold pan will not last much longer.') end
end
RegisterNetEvent('sb_goldpan:finish', function()
    local src = source
    local j, at = jobs[src], where(src)
    jobs[src] = nil                                      -- settled before anything waits
    if not j or not at then return end
    local dx, dy = at.x - j.from.x, at.y - j.from.y
    if GetGameTimer() - j.at < Config.Seconds * 1000 - 400 or dx * dx + dy * dy > 16 or not has(src) then return TriggerClientEvent('sb_goldpan:no', src) end
    local got, full, perk = {}, false, skillPerk(src, 'panning')
    local empty = math.random() * 100 < Config.Empty / perk     -- skilled hands come up empty less often
    for _, f in ipairs(empty and {} or Config.Finds) do
        if math.random() * 100 < f[2] * perk then
            local n = math.random(f[3], f[4])
            if not Inv:canCarryItem(src, f[1], n) then full = true
            elseif Inv:addItem(src, f[1], n) ~= false then got[#got + 1] = { Config.Labels[f[1]] or f[1], n } end
        end
    end
    if full then tell(src, 'Your satchel is too full for all of it.') end
    skillAdd(src, 'panning', 8)
    wear(src)
    TriggerClientEvent('sb_goldpan:done', src, got, has(src), empty)
end)
RegisterNetEvent('sb_goldpan:stop', function() jobs[source] = nil end)
AddEventHandler('playerDropped', function() jobs[source], last[source], asked[source] = nil, nil, nil end)

Inv:registerUsableItem(Config.Pan, function(data)        -- using the pan from the satchel does the same as G
    Inv:closeInventory(data.source)
    TriggerClientEvent('sb_goldpan:use', data.source)
end, GetCurrentResourceName())
print('[sb_goldpan] ready')

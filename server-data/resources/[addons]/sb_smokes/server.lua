-- Smoking and chewing (server): takes the item once the player's game says it can be used.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local asked, lit, ids = {}, {}, 0                        -- by player: what was asked; what they have going { kind, puffs }

for kind, item in pairs(Config.Items) do
    Inv:registerUsableItem(kind, function(data)
        local src = data.source
        local a = asked[src]
        if a and GetGameTimer() - a.at < 3000 then return end
        ids = ids + 1
        asked[src] = { kind = kind, item = data.item.id or data.item.mainid, id = ids, at = GetGameTimer() }
        Inv:closeInventory(src)
        TriggerClientEvent('sb_smokes:ask', src, ids)
    end, GetCurrentResourceName())
end

RegisterNetEvent('sb_smokes:answer', function(id, yes)
    local src = source
    local a = asked[src]
    if not a or a.id ~= id then return end
    asked[src] = nil
    if yes ~= true or not Inv:subItemById(src, a.item) then return end
    lit[src] = { kind = a.kind, puffs = 0 }
    TriggerClientEvent('sb_smokes:start', src, a.kind)
end)
RegisterNetEvent('sb_smokes:puff', function() local l = lit[source]; if l then l.puffs = l.puffs + 1 end end)
RegisterNetEvent('sb_smokes:done', function(left)        -- put away without a single drag: they get it back, once
    local src = source
    local l = lit[src]
    lit[src] = nil
    if l and l.puffs == 0 and left == Config.Items[l.kind].puffs and Inv:canCarryItem(src, l.kind, 1) then
        Inv:addItem(src, l.kind, 1)
        Core.NotifyRightTip(src, 'You put the ' .. Config.Items[l.kind].name .. ' back in your satchel.', 4000)
    end
end)
AddEventHandler('playerDropped', function() asked[source], lit[source] = nil, nil end)

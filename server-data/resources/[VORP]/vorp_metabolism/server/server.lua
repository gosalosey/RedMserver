local VorpCore = exports.vorp_core:GetCore()
local Inv      = exports.vorp_inventory
local T        = Translation.Langs[Config.Langs]

-- Using something is a short conversation, so nothing is lost or half done:
--   1. the player clicks use, the server asks their game whether they can eat right now
--   2. the game answers yes or no
--   3. on yes the server takes the item, and only then are the effects handed out
local pending = {}
local ticket  = 0

for i = 1, #Config.ItemsToUse do
    Inv:registerUsableItem(Config.ItemsToUse[i].Name, function(data)
        local src = data.source
        local p = pending[src]
        if p and GetGameTimer() - p.at < 3000 then return end   -- still waiting for the first answer
        ticket = ticket + 1
        pending[src] = { index = i, item = data.item.id or data.item.mainid, label = data.item.label, ticket = ticket, at = GetGameTimer() }
        TriggerClientEvent("vorpmetabolism:tryUse", src, i, ticket)
        Inv:closeInventory(src)
    end, GetCurrentResourceName())
end

RegisterNetEvent("vorpmetabolism:tryUseAnswer", function(id, yes)
    local src = source
    local p = pending[src]
    if not p or p.ticket ~= id then return end
    pending[src] = nil
    if yes ~= true then return end                              -- the game already told the player why

    local used = Config.ItemsToUse[p.index]
    if not Inv:subItemById(src, p.item) then
        TriggerClientEvent("vorpmetabolism:useCancelled", src)
        return
    end
    TriggerClientEvent("vorpmetabolism:useItem", src, p.index, p.label)

    if used.GiveBackItem and used.GiveBackItem ~= "" then
        local amount = tonumber(used.GiveBackItemAmount) or 1
        if Inv:canCarryItem(src, used.GiveBackItem, amount) then
            Inv:addItem(src, used.GiveBackItem, amount)
            VorpCore.NotifyTip(src, string.format(T.OnUseItemWithReturn, p.label, used.GiveBackItemLabel, amount), 4000)
        else
            VorpCore.NotifyTip(src, string.format(T.CantCarry, p.label, amount, used.GiveBackItemLabel), 4000)
        end
    end
end)

AddEventHandler("playerDropped", function() pending[source] = nil end)

local function character(src)
    local user = VorpCore.getUser(src)
    return user and user.getUsedCharacter
end

RegisterNetEvent("vorpmetabolism:SaveLastStatus", function(status)
    local char = character(source)
    if char then char.setStatus(status) end
end)

RegisterNetEvent("vorpmetabolism:GetStatus", function()
    local _source = source
    local UserCharacter = character(_source)
    if not UserCharacter then return end
    local s_status = UserCharacter.status
    if s_status and #s_status > 5 then
        TriggerClientEvent("vorpmetabolism:StartFunctions", _source, s_status)
    else
        local status = json.encode({
            ['Hunger'] = Config["FirstHungerStatus"],
            ['Thirst'] = Config["FirstThirstStatus"],
            ['Metabolism'] = Config["FirstMetabolismStatus"]
        })
        UserCharacter.setStatus(status)
        TriggerClientEvent("vorpmetabolism:StartFunctions", _source, status)
    end
end)

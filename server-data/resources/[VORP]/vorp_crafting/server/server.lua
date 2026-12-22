-- skills (sb_skills): XP for the work, and a small bonus at higher levels; does nothing if sb_skills is not running
local function skillOn() return GetResourceState('sb_skills') == 'started' end
local function skillAdd(src, s, n) if skillOn() then pcall(function() exports.sb_skills:Add(src, s, n) end) end end
local function skillPerk(src, s) if not skillOn() then return 1 end local ok, v = pcall(function() return exports.sb_skills:Perk(src, s) end) return ok and tonumber(v) or 1 end
local function skillLucky(src, s) if not skillOn() then return false end local ok, v = pcall(function() return exports.sb_skills:Lucky(src, s) end) return ok and v == true end

local Core = exports.vorp_core:GetCore()

CreateThread(function()
    if Core.RegisterJobs then
        local jobsData <const> = {}

        local function addJobs(jobList)
            if type(jobList) == "string" then
                if jobList ~= "" then
                    jobsData[jobList] = {}
                end
                return
            end

            if type(jobList) ~= "table" then
                return
            end

            for _, value in pairs(jobList) do
                local jobName <const> = value
                if type(jobName) == "string" and jobName ~= "" then
                    jobsData[jobName] = {}
                end
            end
        end

        addJobs(Config.CampfireJobLock)

        for _, location in ipairs(Config.Locations) do
            addJobs(location.Job)
        end

        for _, category in ipairs(Config.Categories) do
            addJobs(category.Job)
        end

        for _, crafting in ipairs(Config.Crafting) do
            addJobs(crafting.Job)
        end

        if next(jobsData) then
            Core.RegisterJobs(jobsData, GetCurrentResourceName())
        end
    else
        -- wait for some time to print this
        -- print("^1vorp_crafting: server: RegisterJobs not found update vorp core to the latest version^7")
    end
end)

CreateThread(function()
    local item = Config.CampFireItem
    exports.vorp_inventory:registerUsableItem(item, function(data)
        exports.vorp_inventory:subItemById(data.source, data.item.id)
        TriggerClientEvent("vorp:campfire", data.source)
    end)
end)

CreateThread(function()                                  -- (added) using the smelting pot tells how it works
    exports.vorp_inventory:registerUsableItem(Config.SmeltingPot, function(data)
        exports.vorp_inventory:closeInventory(data.source)
        Core.NotifyRightTip(data.source, Config.SmeltingHint, 9000)
    end, GetCurrentResourceName())
end)

Core.Callback.Register("vorp_crafting:GetJob", function(source, cb)
    local Character = Core.getUser(source).getUsedCharacter
    local job = Character.job
    cb(job)
end)

-- how many times a recipe can be made from this inventory, counted the way vorp:startcrafting does
local MAX_AT_ONCE <const> = 10
local function timesCraftable(recipe, inventory)
    local need = {}
    for _, item in ipairs(recipe.Items) do need[item.name] = item end
    local most = MAX_AT_ONCE
    for name, item in pairs(need) do
        local found = 0
        for _, value in pairs(inventory) do
            if value.name == name and (not item.canUseDecay or not value.isDegradable or value.percentage >= item.canUseDecay) then
                found = found + value.count
            end
        end
        if item.take == false then                       -- a tool: one is enough, however many you make
            if found < item.count then most = 0 end
        else most = math.min(most, math.floor(found / item.count)) end
    end
    return most
end

-- some recipes make things this server has no item for: those can never be made
local real = {}
local function makesSomething(i, recipe)
    if recipe.Type ~= "item" or recipe.UseCurrencyMode then return true end
    if real[i] == nil then
        real[i] = true
        for _, reward in ipairs(recipe.Reward) do
            if not exports.vorp_inventory:getItemDB(reward.name) then real[i] = false end
        end
    end
    return real[i]
end

Core.Callback.Register("vorp_crafting:Craftable", function(source, cb)
    local inventory, list = exports.vorp_inventory:getUserInventoryItems(source) or {}, {}
    for i, recipe in ipairs(Config.Crafting) do
        local times = timesCraftable(recipe, inventory)
        list[i] = times > 0 and makesSomething(i, recipe) and times or 0
    end
    cb(list)
end)

RegisterNetEvent('vorp:openInv', function()
    local _source = source
    exports.vorp_inventory:openInventory(_source)
end)

RegisterNetEvent('vorp:startcrafting', function(craftable, countz)
    local _source = source
    local Character = Core.getUser(_source).getUsedCharacter

    -- the amount comes from the player's computer: whole numbers only, as the menu allows
    countz = tonumber(countz)
    if type(craftable) ~= "table" or not countz or countz < 1 or countz > MAX_AT_ONCE or countz % 1 ~= 0 then return end
    countz = math.floor(countz)

    local Webhook = '' -- Set your webhook URL here
    local function getServerCraftable()
        local crafting = nil
        for _, v in ipairs(Config.Crafting) do
            if v.Text == craftable.Text then
                crafting = v
                break
            end
        end

        return crafting
    end

    local crafting = getServerCraftable()

    if not crafting then
        return
    end

    local playerjob = Character.job
    local job = crafting.Job
    local craft = false

    if job == 0 then
        craft = true
    end

    if job ~= 0 then
        for _, v in pairs(job) do
            if v == playerjob then
                craft = true
            end
        end
    end

    if not craft then
        Core.NotifyObjective(_source, _U('NotJob'), 5000)
        return
    end

    if not crafting then
        return
    end

    local reward = crafting.Reward
    local itemsToRemove = {}
    local requiredItems = {}


    for _, item in ipairs(crafting.Items) do
        requiredItems[item.name] = {
            required = item.take == false and item.count or item.count * countz,
            found = 0,
            canUseDecay = item.canUseDecay,
            take = item.take
        }
    end

    local inventory = exports.vorp_inventory:getUserInventoryItems(source)
    if not inventory then return end

    for _, value in pairs(inventory) do
        local reqItem = requiredItems[value.name]
        if reqItem then
            if reqItem.canUseDecay then
                if value.isDegradable then
                    if value.percentage >= reqItem.canUseDecay then
                        reqItem.found = reqItem.found + value.count
                        if reqItem.take == nil or reqItem.take == true then
                            table.insert(itemsToRemove, { data = value, count = math.min(value.count, reqItem.required) })
                        end
                    end
                else
                    reqItem.found = reqItem.found + value.count
                    if reqItem.take == nil or reqItem.take == true then
                        table.insert(itemsToRemove, { data = value, count = math.min(value.count, reqItem.required) })
                    end
                end
            else
                reqItem.found = reqItem.found + value.count
                if reqItem.take == nil or reqItem.take == true then
                    table.insert(itemsToRemove, { data = value, count = math.min(value.count, reqItem.required) })
                end
            end
        end
    end


    local craftcheck = true
    for itemName, data in pairs(requiredItems) do
        if data.found < data.required then
            craftcheck = false
            break
        end
    end

    if not craftcheck then
        return Core.NotifyObjective(_source, _U('NotEnough'), 5000)
    end

    -- Differentiate between items and weapons
    if crafting.Type == "weapon" then
        local ammo = { ["nothing"] = 0 }
        local components = {}

        for index, v in ipairs(reward) do
            local canCarry = exports.vorp_inventory:canCarryWeapons(_source, v.count * countz, nil, v.name)
            if not canCarry then
                return Core.NotifyObjective(_source, _U('WeaponsFull'), 5000)
            end
        end

        if #itemsToRemove > 0 then
            for _, value in ipairs(itemsToRemove) do
                exports.vorp_inventory:subItemById(_source, value.data.id, nil, nil, value.count)
            end
        end

        for _ = 1, countz do
            for _, v in ipairs(reward) do
                for _ = 1, v.count do
                    exports.vorp_inventory:createWeapon(_source, v.name, ammo, components)
                    Core.AddWebhook(GetPlayerName(_source), Webhook, _U('WebhookWeapon') .. ' ' .. v.name)
                end
            end
        end

        TriggerClientEvent("vorp:crafting", _source, crafting.Animation)
    elseif crafting.Type == "item" then
        local addcount = 0
        local cancarry = false

        if not crafting.UseCurrencyMode then
            for _, rwd in ipairs(reward) do
                local counta = rwd.count * countz
                addcount     = addcount + counta
                cancarry     = exports.vorp_inventory:canCarryItem(_source, rwd.name, counta)
            end
        end

        if crafting.UseCurrencyMode or cancarry then
            if #itemsToRemove > 0 then
                for _, value in ipairs(itemsToRemove) do
                    exports.vorp_inventory:subItemById(_source, value.data.id, nil, nil, value.count)
                end
            end

            for _, v in ipairs(crafting.Reward) do
                local countx = v.count * countz
                if crafting.UseCurrencyMode ~= nil and crafting.CurrencyType ~= nil and crafting.UseCurrencyMode then
                    Character.addCurrency(crafting.CurrencyType, countx)
                else
                    if not crafting.NoBonus and skillLucky(_source, 'crafting') and exports.vorp_inventory:canCarryItem(_source, v.name, countx + 1) then countx = countx + 1 end
                    exports.vorp_inventory:addItem(_source, v.name, countx)
                    Core.AddWebhook(GetPlayerName(_source), Webhook, _U('WebhookItem') .. ' x' .. countx .. ' ' .. v.name)
                end
            end

            skillAdd(_source, 'crafting', 6 * math.min(countz, 5))
            TriggerClientEvent("vorp:crafting", _source, crafting.Animation)
        else
            TriggerClientEvent("vorp:TipRight", _source, _U('TooFull'), 3000)
        end
    end
end)

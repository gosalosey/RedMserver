uiopen = false

VUI = {}

local Core = exports.vorp_core:GetCore()

-- the recipes to list: only those the player has everything for (the server looks in the satchel), with how many can be made
local function craftables()
    if not Config.OnlyShowCraftable then return Config.Crafting end
    local most = Core.Callback.TriggerAwait("vorp_crafting:Craftable") or {}
    local list = {}
    for i, recipe in ipairs(Config.Crafting) do
        local n = tonumber(most[i]) or 0
        if n > 0 then
            local copy = {}
            for k, v in pairs(recipe) do copy[k] = v end
            copy.Max = n
            list[#list + 1] = copy
        end
    end
    return list
end

-- openUI
VUI.OpenUI = function(location)
    local allText = _all()

    if allText then
        uiopen = true
        local Categories = {}
        local recipes = craftables()

        if location.Categories == 0 or location.Categories == nil then
            Categories = Config.Categories
        else
            for keyloc, loccat in pairs(location.Categories) do
                for keycat, cat in ipairs(Config.Categories) do
                    if loccat == cat.ident then
                        Categories[#Categories + 1] = cat
                        break
                    end
                end
            end
        end

        VUI.standing = location.standing == true
        if Config.KneelingAnimation and not VUI.standing then
            Animations.forceRestScenario(true)
        end
        SendNUIMessage({
            type = 'vorp-craft-open',
            craftables = recipes,
            onlyCraftable = Config.OnlyShowCraftable,
            categories = Categories,
            crafttime = Config.CraftTime,
            style = Config.Styles,
            language = allText,
            location = location,
            job = LocalPlayer.state.Character.Job
        })
        SetNuiFocus(true, true)
    end
end

VUI.Animate = function()
    SendNUIMessage({
        type = 'vorp-craft-animate'
    })
    SetNuiFocus(true, false)
end

VUI.Refocus = function()
    -- materials were used up: list anew what can still be made
    SendNUIMessage({ type = 'vorp-craft-refresh', craftables = craftables() })
    SetNuiFocus(true, true)
end

RegisterNUICallback('vorp-craft-close', function(args, cb)
    SetNuiFocus(false, false)
    uiopen = false
    if Config.KneelingAnimation then
        Animations.forceRestScenario(false)
    end
    cb('ok')
end)

RegisterNUICallback('vorp-openinv', function(args, cb)
    TriggerServerEvent('vorp:openInv')
    cb('ok')
end)

RegisterNUICallback('vorp-craftevent', function(args, cb)
    local count = tonumber(args.quantity)
    if count ~= nil and count ~= 'close' and count ~= '' and count > 0 then
        TriggerServerEvent('vorp:startcrafting', args.craftable, count, args.location)
        cb('ok')
    else
        TriggerEvent("vorp:TipBottom", _U('InvalidAmount'), 4000)
        cb('invalid')
    end
end)

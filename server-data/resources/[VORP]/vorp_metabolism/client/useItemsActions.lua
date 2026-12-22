local Core = exports.vorp_core:GetCore()

local busyUntil = 0      -- no second helping before this time (ms)
local held = {}          -- props in the player's hands right now
local effectEnds = {}    -- screen effect -> when it stops

local function tip(text) Core.NotifyRightTip(text, 3500) end

local function dropHeld()
    for _, prop in ipairs(held) do
        if DoesEntityExist(prop) then DeleteEntity(prop) end
    end
    held, PROPS = {}, {}
end

local function screenEffect(effect, minutes)
    local now = GetGameTimer()
    local running = (effectEnds[effect] or 0) > now
    effectEnds[effect] = now + math.floor((tonumber(minutes) or 1) * 60000)   -- another drink keeps it going
    if running then return end
    AnimpostfxPlay(effect)
    CreateThread(function()
        while GetGameTimer() < effectEnds[effect] do Wait(500) end
        AnimpostfxStop(effect)
    end)
end

local function loadAnimDict(dict)
    RequestAnimDict(dict)
    local stop = GetGameTimer() + 4000
    while not HasAnimDictLoaded(dict) do
        if GetGameTimer() > stop then return false end
        Wait(10)
    end
    return true
end

-- The model has to be in memory before the object is made, or the hand stays empty.
local function makeProp(name)
    local hash = joaat(name)
    if not IsModelValid(hash) then
        print(("[vorp_metabolism] model %s is not in the game"):format(name))
        return nil
    end
    RequestModel(hash, false)
    local stop = GetGameTimer() + 4000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > stop then
            print(("[vorp_metabolism] model %s did not load"):format(name))
            return nil
        end
        Wait(10)
    end
    local at = GetEntityCoords(PlayerPedId())
    local prop = CreateObject(hash, at.x, at.y, at.z, true, true, false)
    SetModelAsNoLongerNeeded(hash)
    if not prop or prop == 0 then return nil end
    held[#held + 1] = prop
    PROPS[#PROPS + 1] = prop
    return prop
end

-- dict, anim, hand bone, offset and rotation in the hand, how long it lasts
local EAT      = { "mech_inventory@clothing@bandana", "NECK_2_FACE_RH", "SKEL_R_HAND", 0.08, -0.04, -0.05, -75.0, 0.0, 0.0, 5300 }
local DRINK_M  = { "amb_rest_drunk@world_human_drinking@male_a@idle_a", "idle_a", "SKEL_R_HAND", 0.08, -0.04, -0.05, -75.0, 0.0, 0.0, 5300 }
local DRINK_F  = { "amb_rest_drunk@world_human_drinking@female_a@idle_b", "idle_b", "SKEL_R_HAND", 0.08, -0.04, -0.05, -75.0, 0.0, 0.0, 5300 }
local SYRINGE  = { "mech_inventory@item@stimulants@inject@quick", "quick_stimulant_inject_lhand", "SKEL_L_HAND", 0.10, 0.0, 0.03, 0.0, -80.0, -90.0, 2000 }
local BANDAGE  = { "mini_games@story@mob4@heal_jules@bandage@arthur", "tourniquet_slow", "SKEL_L_HAND", 0.10, 0.0, 0.03, 0.0, -60.0, -90.0, 5500 }

local function playHeld(a, propName)
    local ped = PlayerPedId()
    local ready = loadAnimDict(a[1])
    local prop = makeProp(propName)
    if ready then TaskPlayAnim(ped, a[1], a[2], 1.0, 8.0, 5000, 31, 0.0, false, false, false) end
    if prop then
        AttachEntityToEntity(prop, ped, GetEntityBoneIndexByName(ped, a[3]), a[4], a[5], a[6], a[7], a[8], a[9],
            true, true, false, true, 1, true, false, false)
    end
    Wait(a[10])
    dropHeld()
    ped = PlayerPedId()
    if ready then
        StopAnimTask(ped, a[1], a[2], 1.0)
        RemoveAnimDict(a[1])
    end
    ClearPedSecondaryTask(ped)
end

-- Coffee and stew are held until the player finishes them, so watch for the end and tidy up.
local function watchHeld()
    local mine = held
    CreateThread(function()
        Wait(3000)
        local stop = GetGameTimer() + 180000
        while held == mine and GetGameTimer() < stop do
            local on = Citizen.InvokeNative(0xEC7E480FF8BD0BED, PlayerPedId())   -- IsPedRunningTaskItemInteraction
            if not on or on == 0 then break end
            Wait(500)
        end
        if held == mine then dropHeld() end
    end)
end

local function playCoffee(propName)
    local prop = makeProp(propName)
    if not prop then return end
    Citizen.InvokeNative(0x669655FFB29EF1A9, prop, 0, "CTRL_cupFill", 1.0)
    TaskItemInteraction_2(PlayerPedId(), joaat("CONSUMABLE_COFFEE"), prop,
        joaat("P_MUGCOFFEE01X_PH_R_HAND"), joaat("DRINK_COFFEE_HOLD"), 1, 0, -1082130432)
    watchHeld()
end

local function playStew(propName)
    local ped = PlayerPedId()
    local bowl = makeProp(propName)
    local spoon = makeProp("p_beefstew_spoon01x")
    if not bowl or not spoon then return dropHeld() end
    Citizen.InvokeNative(0x669655FFB29EF1A9, bowl, 0, "Stew_Fill", 1.0)
    Citizen.InvokeNative(0xCAAF2BCCFEF37F77, bowl, 20)
    Citizen.InvokeNative(0xCAAF2BCCFEF37F77, spoon, 82)
    TaskItemInteraction_2(ped, 599184882, bowl, joaat("p_bowl04x_stew_PH_L_HAND"), -583731576, 1, 0, -1.0)
    TaskItemInteraction_2(ped, 599184882, spoon, joaat("p_spoon01x_PH_R_HAND"), -583731576, 1, 0, -1.0)
    Citizen.InvokeNative(0xB35370D5353995CB, ped, -583731576, 1.0)
    watchHeld()
end

local function raise(key, amount, low, high)
    if not amount or amount == 0 then return end
    PlayerStatus[key] = math.max(low, math.min(high, (PlayerStatus[key] or 0) + amount))
end

local function raiseCore(core, amount)
    if not amount or amount <= 0 then return end
    local ped = PlayerPedId()
    Citizen.InvokeNative(0xC6258F41D86676E0, ped, core, math.floor(math.min(100, GetAttributeCoreValue(ped, core) + amount)))
end

local function gold(attribute, amount)
    if amount and amount > 0.0 then EnableAttributeOverpower(PlayerPedId(), attribute, amount + 0.0, true) end
end

local function percent(key) return math.floor((PlayerStatus[key] or 0) / 10 + 0.5) end

RegisterNetEvent('vorpmetabolism:tryUse', function(index, id)
    local value, no = Config.ItemsToUse[index], nil
    if not value then
        no = "That can't be used."
    elseif not PlayerStatus.Thirst or not PlayerStatus.Hunger then
        no = "You're still settling in. Try again in a moment."
        TriggerServerEvent("vorpmetabolism:GetStatus")
    elseif IsPlayerDead(PlayerId()) then
        no = "You can't do that now."
    elseif GetGameTimer() < busyUntil then
        no = "Finish what you're having first."
    end
    if no then
        tip(no)
    else
        busyUntil = GetGameTimer() + 5000          -- until the server has taken the item
    end
    TriggerServerEvent("vorpmetabolism:tryUseAnswer", id, no == nil)
end)

RegisterNetEvent('vorpmetabolism:useCancelled', function() busyUntil = 0 end)

RegisterNetEvent('vorpmetabolism:useItem', function(index, label)
    local value = Config.ItemsToUse[index]
    if not value or not PlayerStatus.Thirst then return end
    busyUntil = GetGameTimer() + 20000             -- shortened below as soon as it is finished
    PlaySoundFrontend("Core_Fill_Up", "Consumption_Sounds", true, 0)

    raise("Thirst", value.Thirst, 0, 1000)
    raise("Hunger", value.Hunger, 0, 1000)
    raise("Metabolism", value.Metabolism, -10000, 10000)
    raiseCore(1, value.Stamina)
    raiseCore(0, value.InnerCoreHealth)
    if value.OuterCoreHealth and value.OuterCoreHealth > 0 then
        local ped = PlayerPedId()
        SetEntityHealth(ped, GetEntityHealth(ped) + value.OuterCoreHealth, 0)
    end
    gold(0, value.OuterCoreHealthGold)
    gold(0, value.InnerCoreHealthGold)
    gold(1, value.OuterCoreStaminaGold)
    gold(1, value.InnerCoreStaminaGold)

    -- show it at once and keep it, rather than at the next tick
    NUIEvents.UpdateHUD()
    TriggerServerEvent("vorpmetabolism:SaveLastStatus", json.encode(PlayerStatus))

    local food, drink = (value.Hunger or 0) > 0, (value.Thirst or 0) > 0
    local text = label or "Used"
    if food then text = text .. ("  -  Food %d%%"):format(percent("Hunger")) end
    if drink then text = text .. ("  -  Water %d%%"):format(percent("Thirst")) end
    if not food and not drink then text = text .. "  -  Health restored" end
    tip(text)

    if value.Effect and value.Effect ~= "" then screenEffect(value.Effect, value.EffectDuration) end

    if #held > 0 then                              -- still holding a coffee or a bowl: put it down first
        dropHeld()
        ClearPedTasks(PlayerPedId())
    end
    local how, prop = value.Animation, value.PropName
    if how == "eat" then playHeld(EAT, prop)
    elseif how == "drink" then playHeld(IsPedMale(PlayerPedId()) and DRINK_M or DRINK_F, prop)
    elseif how == "syringe" then playHeld(SYRINGE, prop)
    elseif how == "bandage" then playHeld(BANDAGE, prop)
    elseif how == "stew" then playStew(prop) Wait(3000)
    elseif how == "coffee" then playCoffee(prop) Wait(3000)
    end
    busyUntil = 0
end)

-- On Resource Start
AddEventHandler('onResourceStart', function(resourceName)
    if Config.DevMode and GetCurrentResourceName() == resourceName then
        TriggerServerEvent("vorpmetabolism:GetStatus")
    end
end)

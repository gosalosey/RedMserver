-- Gold panning (client): the message in the water, the G key and the panning itself.
local G, MOVES = 0xA1ABB953, { 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E465B5 }          -- G; W S A D
local DICT, CLIP = 'script_re@gold_panner@gold_success', 'panning_idle'
local have, wet, deep = false, false, false              -- a pan in the satchel; in water; too deep to pan
local busy, answer, shown, prop = false, nil, nil, nil

local function yes(v) return v == true or v == 1 end
local function tip(m) TriggerEvent('vorp:TipRight', m, 3500) end
local function ui(t) SendNUIMessage(t) end
local function aim(state)                                -- nil, 'ready' or 'deep'
    if state ~= shown then shown = state; ui({ action = 'aim', state = state or 'off' }) end
end
local function fit(me)
    return yes(IsPedOnFoot(me)) and not (yes(IsEntityDead(me)) or yes(IsPedSwimming(me)) or yes(IsPedFalling(me)) or yes(IsPedRagdoll(me)) or yes(IsPedClimbing(me)))
end
local function look(me)
    wet = fit(me) and yes(IsEntityInWater(me)) and GetInteriorFromEntity(me) == 0
    deep = wet and (GetEntitySubmergedLevel(me) or 0) > Config.MaxDeep
end
local function load(ask, loaded, what)
    ask(what)
    local till = GetGameTimer() + 5000
    while not loaded(what) do if GetGameTimer() > till then return false end Wait(10) end
    return true
end

local function pan()
    if busy then return end
    local me = PlayerPedId()
    look(me)
    if not wet then return tip('Walk into some water first.') end
    if deep then return tip('The water is too deep here.') end
    busy = true
    aim(nil)
    local hash = joaat(Config.Prop)
    if not load(RequestAnimDict, HasAnimDictLoaded, DICT) or not load(RequestModel, HasModelLoaded, hash) then busy = false; return end
    answer = nil
    TriggerServerEvent('sb_goldpan:start')
    local till = GetGameTimer() + 5000
    while answer == nil and GetGameTimer() < till do Wait(20) end
    if answer ~= 'go' then TriggerServerEvent('sb_goldpan:stop'); busy = false; return end

    TriggerEvent('sb_gather:tool')                       -- puts an axe or pickaxe away
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    local at = GetEntityCoords(me)
    prop = CreateObject(hash, at.x, at.y, at.z, true, true, false)
    AttachEntityToEntity(prop, me, GetEntityBoneIndexByName(me, 'PH_R_Hand'), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, true, false, 0, true, false, false)
    SetModelAsNoLongerNeeded(hash)
    TaskPlayAnim(me, DICT, CLIP, 2.0, 2.0, -1, 1, 0.0, false, 0, false, '', false)
    ui({ action = 'work', ms = Config.Seconds * 1000 })
    local from, over, stopped = GetGameTimer(), GetGameTimer() + Config.Seconds * 1000, false
    while GetGameTimer() < over and not stopped do
        Wait(0)
        if GetGameTimer() > from + 500 then              -- the step that brought you here does not count
            for _, k in ipairs(MOVES) do if yes(IsControlJustPressed(0, k)) then stopped = true end end
        end
        if not fit(me) then stopped = true end
    end
    if DoesEntityExist(prop) then DeleteObject(prop) end
    prop = nil
    ClearPedTasks(me)
    RemoveAnimDict(DICT)
    if stopped then TriggerServerEvent('sb_goldpan:stop'); ui({ action = 'stop' })
    else
        answer = nil
        TriggerServerEvent('sb_goldpan:finish')
        till = GetGameTimer() + 3000
        while answer == nil and GetGameTimer() < till do Wait(20) end
        if answer ~= 'done' then ui({ action = 'stop' }) end
    end
    busy = false
end

RegisterNetEvent('sb_goldpan:have', function(v) have = v == true end)
RegisterNetEvent('sb_goldpan:go', function() answer = 'go' end)
RegisterNetEvent('sb_goldpan:no', function() answer = 'no' end)
RegisterNetEvent('sb_goldpan:done', function(got, still, nothing)
    answer, have = 'done', still == true
    ui({ action = 'done', got = got, empty = nothing == true })
end)
RegisterNetEvent('sb_goldpan:use', function() CreateThread(pan) end)

CreateThread(function()                                  -- what are we standing in?
    local ask = 0
    while true do
        Wait(250)
        if not busy then
            look(PlayerPedId())
            if not wet then have, ask = false, 0
            elseif GetGameTimer() > ask then ask = GetGameTimer() + 3000; TriggerServerEvent('sb_goldpan:have') end      -- asked again now and then: you may have been handed one
        end
    end
end)
CreateThread(function()
    while true do
        local on = wet and have and not busy and not yes(IsNuiFocused()) and not yes(IsPauseMenuActive())
        if not busy then aim(on and (deep and 'deep' or 'ready') or nil) end
        if on and not deep then
            if yes(IsRawKeyPressed(0x47)) or yes(IsControlJustPressed(0, G)) or yes(IsDisabledControlJustPressed(0, G)) then CreateThread(pan) end
            Wait(0)
        else Wait(150) end
    end
end)
AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() and prop then DeleteObject(prop); ClearPedTasks(PlayerPedId()) end
end)

-- sb_water asks this: when the gold pan offers G in the water, the drink prompt steps aside
exports('offering', function() return wet and have and not deep and not busy end)

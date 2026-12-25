-- Drinking and washing (client): look at a river, lake, pond, well, water trough, barrel or pump and press L to drink or Z to wash up.
-- (L, not G: G belongs to building, farm plots and the gold pan.) At a well or pump, an empty water jug fills from the inventory.
local N = Citizen.InvokeNative
local L, Z = 0x4C, 0x5A
local MOVES = { 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E465B5 } -- W S A D
local busy, shown = false, nil
local props = {}
for _, m in ipairs(Config.Props) do props[#props + 1] = joaat(m) end
local wells = {}
for _, m in ipairs(Config.Wells) do wells[joaat(m)] = true end
-- for other resources (the water jug): is the player at a well or pump?
exports('AtWell', function()
    local at = GetEntityCoords(PlayerPedId())
    for h in pairs(wells) do
        local o = GetClosestObjectOfType(at.x, at.y, at.z, Config.Reach + 0.8, h, false, false, false)
        if o and o ~= 0 then return true end
    end
    return false
end)

local function yes(v) return v == true or v == 1 end
local function fit(me)
    return yes(IsPedOnFoot(me)) and not (yes(IsEntityDead(me)) or yes(IsPedSwimming(me)) or yes(IsPedFalling(me)) or yes(IsPedRagdoll(me))
        or yes(IsPedClimbing(me)) or yes(IsPedOnMount(me)) or yes(IsPedInAnyVehicle(me, true)))
end
local function camDir()
    local r = GetGameplayCamRot(2)
    local yaw = math.rad(r.z)
    return -math.sin(yaw), math.cos(yaw)
end

-- the height of open water (river, lake ...) at a spot, or nil
local function waterHeight(x, y, z)
    if N(0x5BA7A68A346A5A91, x, y, z, Citizen.ResultAsInteger()) == 0 then return nil end      -- _GET_WATER_MAP_ZONE_AT_COORDS: not a water zone at all
    local ok, h = N(0xDCF3690AA262C03F, x, y, z, Citizen.PointerValueFloat())                   -- GET_WATER_HEIGHT_NO_WAVES
    if yes(ok) and h and h ~= 0.0 then return h end
    local res, h2 = N(0x2B3451FA1E3142E2, x, y, z, 15, Citizen.PointerValueFloat(), Citizen.ResultAsInteger()) -- TEST_VERTICAL_PROBE_AGAINST_ALL_WATER
    if res == 1 and h2 and h2 ~= 0.0 then return h2 end
end

-- what the player looks at: 'prop' (trough, barrel, pump) with the object, 'open' (river, lake), or nil
local function lookingAt(me)
    local at = GetEntityCoords(me)
    local dx, dy = camDir()
    for _, h in ipairs(props) do
        local o = GetClosestObjectOfType(at.x, at.y, at.z, Config.Reach, h, false, false, false)
        if o and o ~= 0 then
            local p = GetEntityCoords(o)
            local vx, vy = p.x - at.x, p.y - at.y
            local len = math.sqrt(vx * vx + vy * vy)
            if len < 0.6 or (vx * dx + vy * dy) / len > 0.5 then return 'prop', o end   -- within about 60 degrees of where you look
        end
    end
    if GetInteriorFromEntity(me) ~= 0 then return nil end
    if yes(IsEntityInWater(me)) then return 'open' end                                  -- standing in it
    for _, d in ipairs(Config.Ahead) do
        local x, y = at.x + dx * d, at.y + dy * d
        local h = waterHeight(x, y, at.z + 1.0)
        if h and h <= at.z + Config.Above and h >= at.z - 1.0 - Config.Below then return 'open' end
    end
end

local function play(me, dict, clip)
    if not yes(DoesAnimDictExist(dict)) then return false end
    RequestAnimDict(dict)
    local till = GetGameTimer() + 4000
    while not yes(HasAnimDictLoaded(dict)) do if GetGameTimer() > till then return false end Wait(10) end
    TaskPlayAnim(me, dict, clip, 2.0, 2.0, -1, 1, 1.0, false, false, false, '', false)
    RemoveAnimDict(dict)
    return true
end
local function moved()
    for _, k in ipairs(MOVES) do if yes(IsControlPressed(0, k)) or yes(IsDisabledControlPressed(0, k)) then return true end end
    return false
end
local function washOff(me) ClearPedEnvDirt(me); ClearPedDamageDecalByZone(me, 10, 'ALL'); ClearPedBloodDamage(me); ClearPedWetness(me) end

local function act(kind, what, obj)
    busy = true
    local me = PlayerPedId()
    TriggerEvent('sb_smokes:stop')
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    if obj then TaskTurnPedToFaceEntity(me, obj, 800, 0.0, 0.0, 0.0) Wait(800) end
    local male = yes(IsPedMale(me))
    local ok
    if kind == 'prop' then          -- standing at a trough, barrel or pump
        ok = play(me, male and 'amb_misc@world_human_wash_face_bucket@table@male_a@idle_a' or 'amb_misc@world_human_wash_face_bucket@table@female_a@idle_a', 'idle_a')
    elseif what == 'drink' and male then
        TaskStartScenarioInPlaceHash(me, joaat('WORLD_HUMAN_BUCKET_DRINK_GROUND_NO_BUCKET'), -1, true, 0, GetEntityHeading(me), false)
        ok = true
    elseif male and what == 'wash' then
        ok = play(me, 'amb_misc@world_human_kneel_wash@male@idle_a', 'idle_a')
    end
    if not ok then  -- kneeling by the water, splashing it on the face (also the female version)
        play(me, male and 'amb_misc@world_human_wash_face_bucket@ground@male_a@idle_a' or 'amb_misc@world_human_wash_face_bucket@ground@female_a@idle_a', 'idle_a')
    end
    local till = GetGameTimer() + (what == 'drink' and Config.DrinkFor or Config.WashFor) * 1000
    Wait(600)
    while GetGameTimer() < till and not moved() and not yes(IsEntityDead(me)) do Wait(0) end
    local done = GetGameTimer() >= till
    ClearPedTasks(me)
    if done then
        if what == 'drink' then TriggerServerEvent('sb_water:drink') else washOff(me); TriggerEvent('vorp:TipRight', 'You washed up.', 2500) end
    end
    busy = false
end

CreateThread(function()
    local kind, obj, nextLook = nil, nil, 0
    while true do
        local me, ask = PlayerPedId(), nil
        if not busy and fit(me) and not yes(IsNuiFocused()) and not yes(IsPauseMenuActive()) then
            local t = GetGameTimer()
            if t >= nextLook then nextLook = t + 250; kind, obj = lookingAt(me) end
            if kind then ask = '<kbd>L</kbd>Drink &nbsp; <kbd>Z</kbd>Wash up' .. (kind == 'prop' and wells[GetEntityModel(obj)] and ' &nbsp; <span style="opacity:.75">(use an empty water jug here to fill it)</span>' or '') end
        else kind = nil end
        if ask ~= shown then shown = ask; SendNUIMessage({ ask = ask }) end
        if ask and yes(IsRawKeyPressed(L)) then local k, o = kind, obj; CreateThread(function() act(k, 'drink', o) end); Wait(800)
        elseif ask and yes(IsRawKeyPressed(Z)) then local k, o = kind, obj; CreateThread(function() act(k, 'wash', o) end); Wait(800)
        else Wait(ask and 0 or 300) end
    end
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and busy then ClearPedTasks(PlayerPedId()) end end)

-- sb_trinkets (client): the trinkets lying near you (G to pick up, a faint glint shows where), and the travelling peddler (G to trade).
local near, objs = {}, {}
local ped, peddlerAt = nil, nil
local uiOpen = false
local VK_G = 0x47
local function Yes(v) return v == true or v == 1 end
local shown
local function hint(text) if text ~= shown then shown = text SendNUIMessage({ action = 'hint', text = text }) end end
local function focus(on) uiOpen = on SetNuiFocus(on, on) end
local function loadModel(name)
    local h = joaat(name)
    if not Yes(IsModelValid(h)) then return nil end
    RequestModel(h)
    local till = GetGameTimer() + 4000
    while not Yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(10) end
    return h
end
local function ground(x, y, z)
    for _, up in ipairs({ 2.0, 15.0, 40.0 }) do
        local ok, gz = GetGroundZFor_3dCoord(x, y, z + up, false)
        if Yes(ok) and gz and gz ~= 0 then return gz end
    end
    return z
end

-- trinkets
local function clear(i) local o = objs[i] if o and o.e and DoesEntityExist(o.e) then DeleteObject(o.e) end objs[i] = nil end
RegisterNetEvent('sb_trinkets:near', function(list)
    local keep = {}
    for _, t in ipairs(list or {}) do keep[t.i] = t end
    for i in pairs(objs) do if not keep[i] then clear(i) end end
    near = list or {}
end)
CreateThread(function()
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for _, t in ipairs(near) do
            local d = #(vector2(me.x, me.y) - vector2(t.x, t.y))
            if d < 60.0 and not objs[t.i] then
                local h = loadModel(t.prop)
                local z = ground(t.x, t.y, t.z)
                local e = h and CreateObjectNoOffset(h, t.x, t.y, z, false, false, false, false)
                if e and e ~= 0 then
                    PlaceObjectOnGroundProperly(e, true)
                    SetEntityHeading(e, (t.i * 53) % 360 + 0.0)
                    FreezeEntityPosition(e, true)
                    SetEntityCollision(e, false, false)
                    SetModelAsNoLongerNeeded(h)
                end
                objs[t.i] = { e = e, x = t.x, y = t.y, z = z }
            elseif d > 80.0 and objs[t.i] then clear(t.i) end
        end
        Wait(1000)
    end
end)

-- the peddler
local function dropPeddler() if ped and DoesEntityExist(ped) then DeletePed(ped) end ped = nil end
RegisterNetEvent('sb_trinkets:peddler', function(at) dropPeddler() peddlerAt = at end)
CreateThread(function()
    Wait(5000)
    TriggerServerEvent('sb_trinkets:hello')
    while true do
        if peddlerAt then
            local d = #(GetEntityCoords(PlayerPedId()) - vector3(peddlerAt.x, peddlerAt.y, peddlerAt.z))
            if d < 70.0 and not ped then
                local h = loadModel(Config.Peddler.model)
                if h then
                    local z = ground(peddlerAt.x, peddlerAt.y, peddlerAt.z)
                    ped = CreatePed(h, peddlerAt.x, peddlerAt.y, z, peddlerAt.h, false, false, false, false)
                    Citizen.InvokeNative(0x283978A15512B2FE, ped, true)
                    SetEntityInvincible(ped, true)
                    FreezeEntityPosition(ped, true)
                    SetBlockingOfNonTemporaryEvents(ped, true)
                    SetPedCanRagdoll(ped, false)
                    SetModelAsNoLongerNeeded(h)
                end
            elseif d > 90.0 and ped then dropPeddler() end
        end
        Wait(1500)
    end
end)

-- what is close: a trinket (G: pick it up) or the peddler (G: trade); the glint
CreateThread(function()
    while true do
        local me = PlayerPedId()
        local at = GetEntityCoords(me)
        local wait, closest, cd = 300, nil, nil
        for i, o in pairs(objs) do
            local d = #(at - vector3(o.x, o.y, o.z))
            if d < 30.0 then
                wait = 0
                if Config.Glint then DrawLightWithRange(o.x, o.y, o.z + 0.25, 255, 236, 170, 0.9, 1.2) end
                if d < Config.Reach + 0.6 and (not cd or d < cd) then closest, cd = i, d end
            end
        end
        local atPed = ped and DoesEntityExist(ped) and #(at - GetEntityCoords(ped)) < Config.Peddler.reach
        if uiOpen or Yes(IsPedOnMount(me)) or Yes(IsPedInAnyVehicle(me, false)) or Yes(IsEntityDead(me)) then hint()
        elseif closest then
            hint('Pick it up')
            if Yes(IsRawKeyPressed(VK_G)) then
                TaskStartScenarioInPlaceHash(me, joaat('WORLD_HUMAN_CROUCH_INSPECT'), 1500, true, 0, GetEntityHeading(me), false)
                Wait(1500)
                ClearPedTasks(me)
                TriggerServerEvent('sb_trinkets:take', closest)
                Wait(500)
            end
        elseif atPed then
            hint('Travelling peddler: trade trinkets')
            wait = 0
            if Yes(IsRawKeyPressed(VK_G)) then TriggerServerEvent('sb_trinkets:open') Wait(400) end
        else hint() end
        Wait(wait)
    end
end)

RegisterNetEvent('sb_trinkets:shop', function(v) focus(true) SendNUIMessage({ action = 'shop', v = v }) end)
RegisterNUICallback('close', function(_, cb) focus(false) cb('ok') end)
RegisterNUICallback('trade', function(d, cb) if type(d) == 'table' and type(d.action) == 'string' and type(d.item) == 'string' then TriggerServerEvent('sb_trinkets:trade', d.action, d.item) end cb('ok') end)
AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for i in pairs(objs) do clear(i) end
    dropPeddler()
    if uiOpen then SetNuiFocus(false, false) end
end)

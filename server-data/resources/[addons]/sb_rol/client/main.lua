-- sb_rol (client): the curiosity dealers (G to trade) and their screen.
local dealers, peds = {}, {}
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
    local till = GetGameTimer() + 5000
    while not Yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function drop(k) if peds[k] and DoesEntityExist(peds[k]) then DeletePed(peds[k]) end peds[k] = nil end
local function spawn(d)
    local h = loadModel(Config.Dealer.model)
    if not h then return end
    local z = d.z
    local ok, gz = GetGroundZFor_3dCoord(d.x, d.y, d.z + 2.0, false)     -- stand on the ground, whatever the guess was
    if Yes(ok) and gz and gz ~= 0 and math.abs(gz - d.z) < 4.0 then z = gz end
    local p = CreatePed(h, d.x, d.y, z, d.h, false, false, false, false)
    if not p or p == 0 then return end
    Citizen.InvokeNative(0x283978A15512B2FE, p, true)
    SetEntityInvincible(p, true)
    FreezeEntityPosition(p, true)
    SetBlockingOfNonTemporaryEvents(p, true)
    SetPedCanRagdoll(p, false)
    SetModelAsNoLongerNeeded(h)
    peds[d.key] = p
end
RegisterNetEvent('sb_rol:dealers', function(list) for k in pairs(peds) do drop(k) end dealers = list or {} end)

CreateThread(function()
    Wait(4000)
    TriggerServerEvent('sb_rol:dealersPlease')
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for _, d in ipairs(dealers) do
            local dist = #(me - vector3(d.x, d.y, d.z))
            if dist < 60.0 and not peds[d.key] then spawn(d) elseif dist > 80.0 and peds[d.key] then drop(d.key) end
        end
        Wait(1500)
    end
end)
CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local wait = 500
        if uiOpen or Yes(IsPedOnMount(ped)) or Yes(IsPedInAnyVehicle(ped, false)) or Yes(IsEntityDead(ped)) then hint()
        else
            local me, near = GetEntityCoords(ped), false
            for _, d in ipairs(dealers) do if #(me - vector3(d.x, d.y, d.z)) < Config.Dealer.reach then near = true break end end
            if near then
                hint('Curiosity dealer: trade Rol')
                wait = 0
                if Yes(IsRawKeyPressed(VK_G)) then TriggerServerEvent('sb_rol:open') Wait(400) end
            else hint() end
        end
        Wait(wait)
    end
end)

RegisterNetEvent('sb_rol:shop', function(v) focus(true) SendNUIMessage({ action = 'shop', v = v }) end)
RegisterNUICallback('close', function(_, cb) focus(false) cb('ok') end)
RegisterNUICallback('buy', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_rol:buy', d.id) end cb('ok') end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then for k in pairs(peds) do drop(k) end if uiOpen then SetNuiFocus(false, false) end end end)

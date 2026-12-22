-- Haul contracts (client): the J / K keys at the store counter, the drop-off marker and route, the order box.
local order, blip, shown, nearStore, atDrop = nil, nil, nil, nil, false
local J, K = 0x55, 0x4B   -- U and K (J is the game's call-wagon key)

local function Yes(v) return v == true or v == 1 end
local function Ui(t) SendNUIMessage(t) end
local function free(me)
    return not Yes(IsEntityDead(me)) and not Yes(IsPauseMenuActive()) and not Yes(IsNuiFocused())
end
local function clearRoute()
    if blip and DoesBlipExist(blip) then RemoveBlip(blip) end
    blip = nil
    SetGpsMultiRouteRender(false)
    ClearGpsMultiRoute()
end
local function route()                                   -- map marker and GPS line to the drop-off
    clearRoute()
    if not order then return end
    local d = Config.Drops[order.drop].at
    blip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, d.x, d.y, d.z)       -- _BLIP_ADD_FOR_COORDS
    SetBlipSprite(blip, joaat('blip_mp_travelling_saleswoman'), true)
    Citizen.InvokeNative(0x9CB1A1623062F402, blip, 'Haul drop-off')                  -- _SET_BLIP_NAME
    local p = GetEntityCoords(PlayerPedId())
    StartGpsMultiRoute(6, true, true)
    AddPointToGpsMultiRoute(p.x, p.y, p.z, false)
    AddPointToGpsMultiRoute(d.x, d.y, d.z, false)
    SetGpsMultiRouteRender(true)
end

RegisterNetEvent('sb_contracts:order', function(o)
    local changed = (o and o.drop) ~= (order and order.drop) or (o == nil) ~= (order == nil)
    order = o
    if order then order.ends = GetGameTimer() + order.till * 1000 end
    shown = nil
    if changed then route() end
end)
RegisterNetEvent('vorp:SelectedCharacter', function() Wait(4000) TriggerServerEvent('sb_contracts:hello') end)
CreateThread(function() Wait(5000) TriggerServerEvent('sb_contracts:hello') end)

CreateThread(function()                                  -- what is beside you
    while true do
        local at, best = GetEntityCoords(PlayerPedId()), nil
        for i, s in ipairs(Config.Stores) do if #(at - s.at) < Config.Reach then best = i end end
        nearStore = best
        atDrop = order and #(at - Config.Drops[order.drop].at) < Config.DropReach or false
        Wait(400)
    end
end)

CreateThread(function()                                  -- the ring at the drop-off
    while true do
        if order then
            local d = Config.Drops[order.drop].at
            if #(GetEntityCoords(PlayerPedId()) - d) < 120.0 then
                local hit, gz = GetGroundZFor_3dCoord(d.x, d.y, d.z + 1.5, false)
                local z = Yes(hit) and math.abs(gz - d.z) < 3 and gz or d.z - 1.0
                local r = Config.DropReach * 2
                while order and #(GetEntityCoords(PlayerPedId()) - d) < 120.0 do
                    DrawMarker(0x94FDAE17, d.x, d.y, z + .03, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, r, r, .5, 240, 195, 115, 90, false, false, 2, false, nil, nil, false)
                    Wait(0)
                end
            end
        end
        Wait(500)
    end
end)

CreateThread(function()
    while true do
        local me = PlayerPedId()
        local ask
        if free(me) then
            if atDrop then ask = '<kbd>U</kbd>Hand over the goods'
            elseif nearStore and order and order.store == nearStore then ask = '<kbd>U</kbd>Call off your haul order'
            elseif nearStore and not order then ask = '<kbd>U</kbd>Timber order &nbsp; <kbd>K</kbd>Stone and ore order' end
        end
        local left = order and math.max(0, math.ceil((order.ends - GetGameTimer()) / 60000)) or 0
        local key = (ask or '') .. (order and (order.drop .. ':' .. left) or '')
        if key ~= shown then
            shown = key
            Ui({ action = 'show', ask = ask, order = order and { what = order.count .. ' ' .. order.label, to = Config.Drops[order.drop].name,
                km = order.km, pay = order.pay, left = left } or nil })
        end
        if ask and Yes(IsRawKeyPressed(J)) then
            if atDrop then TriggerServerEvent('sb_contracts:deliver')
            else TriggerServerEvent('sb_contracts:take', nearStore, 'timber') end
            Wait(800)
        elseif ask and not order and nearStore and Yes(IsRawKeyPressed(K)) then
            TriggerServerEvent('sb_contracts:take', nearStore, 'stone')
            Wait(800)
        else
            Wait(ask and 0 or 250)
        end
    end
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then clearRoute() end end)

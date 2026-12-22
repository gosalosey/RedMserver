-- Posses and friends (client): the window and the riders on the map. The server decides everything.
local posse, open = nil, false
local blips = {}

local function close()
    if not open then return end
    open = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    TriggerServerEvent('sb_posse:watch', false)
end
RegisterNetEvent('sb_posse:open', function()
    if open then return close() end
    if IsEntityDead(PlayerPedId()) then return end
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', chat = Config.ChatCommand })
    TriggerServerEvent('sb_posse:watch', true)
end)
RegisterNetEvent('sb_posse:state', function(s) if open then SendNUIMessage({ action = 'state', state = s }) end end)
RegisterNUICallback('close', function(_, cb) cb('ok'); close() end)
RegisterNUICallback('act', function(d, cb) cb('ok'); TriggerServerEvent('sb_posse:act', d.what, d.cid, d.text) end)

---------------------------------------------------------------------------
-- riders on the map
---------------------------------------------------------------------------
local function clear(keep)
    for src, b in pairs(blips) do
        if not keep or not keep[src] then if DoesBlipExist(b) then RemoveBlip(b) end blips[src] = nil end
    end
end
RegisterNetEvent('sb_posse:posse', function(p)
    posse = p or nil
    if not posse then clear() end
    TriggerEvent('sb_posse:client:changed', posse)
end)
RegisterNetEvent('sb_posse:where', function(list)
    if not posse then return end
    local me, keep = GetPlayerServerId(PlayerId()), {}
    for _, m in ipairs(list) do
        local src, x, y, z, name = table.unpack(m)
        if src ~= me then
            keep[src] = true
            if blips[src] and DoesBlipExist(blips[src]) then SetBlipCoords(blips[src], x, y, z)
            else
                local b = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, x, y, z)      -- _BLIP_ADD_FOR_COORDS
                SetBlipSprite(b, joaat('blip_ambient_companion'), true)
                SetBlipScale(b, 0.2)
                Citizen.InvokeNative(0x9CB1A1623062F402, b, name)                            -- _SET_BLIP_NAME
                blips[src] = b
            end
        end
    end
    clear(keep)
end)

exports('GetPosse', function() return posse end)
exports('IsMember', function(serverId)
    for _, m in ipairs(posse and posse.members or {}) do if m.src == serverId then return true end end
    return false
end)

RegisterNetEvent('vorp:SelectedCharacter', function() Wait(3000); TriggerServerEvent('sb_posse:hello') end)
CreateThread(function()
    Wait(2000)
    TriggerServerEvent('sb_posse:hello')
    TriggerEvent('chat:addSuggestion', '/' .. Config.Command, 'Players, friends and your posse', { { name = 'accept / decline / leave', help = 'or nothing: opens the window' } })
    TriggerEvent('chat:addSuggestion', '/' .. Config.ChatCommand, 'Talk to your posse only', { { name = 'message', help = 'what to say' } })
    while true do
        Wait(500)
        if open and IsEntityDead(PlayerPedId()) then close() end
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then SetNuiFocus(false, false) end
    clear()
end)

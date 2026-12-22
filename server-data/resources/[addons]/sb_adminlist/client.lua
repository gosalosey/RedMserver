local open = false
local function close() open = false SetNuiFocus(false, false) SendNUIMessage({ action = 'close' }) end

RegisterNetEvent('sb_adminlist:open', function(list, maxItems, maxWeapons)
    open = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', list = list, maxItems = maxItems, maxWeapons = maxWeapons })
end)
RegisterNetEvent('sb_adminlist:answer', function(ok, msg) SendNUIMessage({ action = 'answer', ok = ok, msg = msg }) end)

RegisterNUICallback('close', function(_, cb) cb('ok') close() end)
RegisterNUICallback('give', function(d, cb)
    cb('ok')
    if open and type(d.name) == 'string' then TriggerServerEvent('sb_adminlist:give', d.name, tonumber(d.n), d.weapon == true) end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)
TriggerEvent('chat:addSuggestion', '/adminlist', 'Admins: pick any item or weapon and give it to yourself')

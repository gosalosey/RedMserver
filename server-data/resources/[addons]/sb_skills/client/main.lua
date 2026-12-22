-- Skills (client): /skills shows your levels; a note when one goes up.
local open = false
RegisterCommand('skills', function() TriggerServerEvent('sb_skills:ask') end, false)
TriggerEvent('chat:addSuggestion', '/skills', 'See your skills and what each level gives you')

RegisterNetEvent('sb_skills:show', function(list)
    open = true
    SendNUIMessage({ action = 'show', list = list })
    SetNuiFocus(true, true)
end)
RegisterNUICallback('close', function(_, cb)
    open = false
    SetNuiFocus(false, false)
    cb('ok')
end)
RegisterNetEvent('sb_skills:levelUp', function(label, level, perk)
    TriggerEvent('vorp:TipBottom', ('%s is now level %d: %s'):format(label, level, perk), 6000)
    PlaySoundFrontend('REWARD_NEW_GUN', 'HUD_REWARD_SOUNDSET', true, 0)
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)

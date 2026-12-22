-- Drinking (server): one drink every Config.Cooldown seconds counts; it quenches thirst through vorp_metabolism.
local last = {}

RegisterNetEvent('sb_water:drink', function()
    local src = source
    local now = GetGameTimer()
    if last[src] and now - last[src] < Config.Cooldown * 1000 then
        return TriggerClientEvent('vorp:TipRight', src, 'You are not thirsty right now.', 2500)
    end
    last[src] = now
    TriggerClientEvent('vorpmetabolism:changeValue', src, 'Thirst', Config.Thirst)
    TriggerClientEvent('vorp:TipRight', src, 'That hit the spot.', 2500)
end)

AddEventHandler('playerDropped', function() last[source] = nil end)

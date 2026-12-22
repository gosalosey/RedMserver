-- The Long Haul (client): K at a freight clerk opens the page.
local shown, open = false, false
local function yes(v) return v == true or v == 1 end
RegisterNetEvent('sb_freight:page', function(p) open = true; SetNuiFocus(true, true); SendNUIMessage({ page = p }) end)
RegisterNUICallback('close', function(_, cb) open = false; SetNuiFocus(false, false); cb({}) end)
RegisterNUICallback('claim', function(_, cb) TriggerServerEvent('sb_freight:claim'); cb({}) end)
CreateThread(function()
    while true do
        local me = PlayerPedId()
        local at, near = GetEntityCoords(me), false
        for _, c in ipairs(Config.Clerks) do if #(at - c) < Config.Reach then near = true end end
        local ask = near and not open and not yes(IsNuiFocused()) and not yes(IsPauseMenuActive()) and not yes(IsEntityDead(me)) and not yes(IsPedInAnyVehicle(me, false))
        if ask ~= shown then shown = ask; SendNUIMessage({ ask = ask }) end
        local till = GetGameTimer() + 300
        repeat
            Wait(ask and 0 or 300)
            if ask and yes(IsRawKeyPressed(0x4B)) then TriggerServerEvent('sb_freight:open'); Wait(800) break end
        until GetGameTimer() >= till
    end
end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() and open then SetNuiFocus(false, false) end end)

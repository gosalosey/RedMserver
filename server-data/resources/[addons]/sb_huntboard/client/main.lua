-- Hunting contracts (client): U at a butcher, and a small box with what you still need.
local contract, near, shown = nil, false, nil
local U = 0x59   -- Y (U is the haul-order key, and the Armadillo store is next door)
local function Yes(v) return v == true or v == 1 end

RegisterNetEvent('sb_huntboard:contract', function(c)
    contract = c
    if c then c.ends = GetGameTimer() + c.left * 1000 end
    shown = nil
end)
RegisterNetEvent('vorp:SelectedCharacter', function() Wait(4000) TriggerServerEvent('sb_huntboard:hello') end)
CreateThread(function() Wait(6000) TriggerServerEvent('sb_huntboard:hello') end)

CreateThread(function()
    while true do
        local at, n = GetEntityCoords(PlayerPedId()), false
        for _, b in ipairs(Config.Butchers) do if #(at - b.at) < Config.Reach then n = true break end end
        near = n
        Wait(400)
    end
end)

CreateThread(function()
    while true do
        local me = PlayerPedId()
        local ask = near and not Yes(IsEntityDead(me)) and not Yes(IsPauseMenuActive()) and (contract and 'Drop hunting contract' or 'Hunting contract') or nil
        local mins = contract and math.max(0, math.ceil((contract.ends - GetGameTimer()) / 60000)) or 0
        local key = (ask or '') .. (contract and (contract.got .. ':' .. mins) or '')
        if key ~= shown then
            shown = key
            SendNUIMessage({ action = 'show', ask = ask, c = contract and { what = contract.need .. ' ' .. contract.name, got = contract.got, need = contract.need,
                good = contract.good, bonus = contract.bonus, mins = mins } or nil })
        end
        if ask and Yes(IsRawKeyPressed(U)) then
            TriggerServerEvent('sb_huntboard:take')
            Wait(800)
        else Wait(ask and 0 or 300) end
    end
end)

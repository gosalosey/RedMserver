-- Admin test horse: can't be hurt, endless stamina, cores always full, always clean.
local MODEL  <const> = "A_C_Horse_Arabian_White"
local SADDLE <const> = 0x1EE21489 -- "Gerden Trail Saddle" from vorp_stables data.lua

local horse = nil

local function removeHorse()
    if horse and DoesEntityExist(horse) then DeletePed(horse) end
    horse = nil
end

local function setupHorse(h)
    local player = PlayerPedId()
    Citizen.InvokeNative(0x283978A15512B2FE, h, true)                    -- random outfit (coat)
    Citizen.InvokeNative(0xD3A7B003ED343FD9, h, SADDLE, true, true, true) -- apply saddle
    Citizen.InvokeNative(0xCC8CA3E88256E58F, h, 0, 1, 1, 1, 0)           -- update ped variation
    Citizen.InvokeNative(0xADB3F206518799E8, h, joaat("PLAYER"))         -- relationship: player's side
    Citizen.InvokeNative(0xAEB97D84CDF3C00B, h, false)                   -- not wild
    Citizen.InvokeNative(0xB8B6430EAD2D2437, h, joaat("PLAYER_HORSE"))   -- personality: player horse
    Citizen.InvokeNative(0x98EFA132A4117BE1, h, "Admin Horse")            -- name
    Citizen.InvokeNative(0x4A48B6E03BABB4AC, h, "Admin Horse")
    Citizen.InvokeNative(0xDF93973251FB2CA5, PlayerId(), true)           -- mount state active (as vorp_stables does)
    for _, flag in ipairs({ 6, 208, 209, 211, 277, 297, 319, 400, 561 }) do
        Citizen.InvokeNative(0x1913FE4CBF41C463, h, flag, true)          -- same horse config flags vorp_stables uses
    end
    SetEntityInvincible(h, true)
    SetEntityAsMissionEntity(h, true, true)
    -- max out speed / acceleration / stamina / health attribute ranks
    for _, attr in ipairs({ 0, 1, 4, 5, 6 }) do
        local maxRank = Citizen.InvokeNative(0x7C059C55AD940CB4, joaat(MODEL), attr) -- GetDefaultMaxAttributeRank
        if maxRank and maxRank > 0 then
            Citizen.InvokeNative(0x5DA12E025D47D4E5, h, attr, maxRank)    -- SetAttributeBaseRank
        end
    end
    Citizen.InvokeNative(0x028F76B6E78246EB, player, h, -1, true)        -- put you on it
end

RegisterNetEvent('sb_adminhorse:spawn', function(remove)
    removeHorse()
    if remove then
        TriggerEvent('vorp:TipRight', "Admin horse sent away", 3000)
        return
    end
    local hash = joaat(MODEL)
    RequestModel(hash, false)
    local t = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > t then return TriggerEvent('vorp:TipRight', "Couldn't load the horse model", 3000) end
        Wait(10)
    end
    local p = GetEntityCoords(PlayerPedId())
    horse = CreatePed(hash, p.x + 2.0, p.y, p.z, GetEntityHeading(PlayerPedId()), true, true, false, false)
    local t2 = GetGameTimer() + 5000
    while not DoesEntityExist(horse) and GetGameTimer() < t2 do Wait(0) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(horse) then horse = nil return end
    setupHorse(horse)
    TriggerEvent('vorp:TipRight', "Admin horse ready. /adminhorse remove to send it away", 5000)
end)

-- keep it topped up: health & stamina cores full, stamina bar full, clean
CreateThread(function()
    while true do
        if horse and DoesEntityExist(horse) then
            Citizen.InvokeNative(0xC6258F41D86676E0, horse, 0, 100)                  -- health core
            Citizen.InvokeNative(0xC6258F41D86676E0, horse, 1, 100)                  -- stamina core
            local max = Citizen.InvokeNative(0xCB42AFE2B613EE55, horse, Citizen.ResultAsFloat()) -- GetPedMaxStamina
            Citizen.InvokeNative(0xC3D4B754C0E86B9E, horse, (max and max > 0) and max or 100.0) -- ChangePedStamina (refill)
            Citizen.InvokeNative(0xE3144B932DFDFF65, horse, 0.0, -1, true, true)       -- clean (no mud, no brushing needed)
            Wait(1000)
        else
            Wait(2000)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then removeHorse() end
end)

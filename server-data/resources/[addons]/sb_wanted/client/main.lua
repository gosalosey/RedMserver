-- Wanted record (client): notices killings you commit, K at a sheriff's office pays the fine, lawmen come for the Wanted.
local points, tier, hunted = 0, 'Clean', false
local K = 0x4B
local function Yes(v) return v == true or v == 1 end
local askShown
local function ask(key, text)
    local k = (key or '') .. '|' .. (text or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text })
end
local law = {}
for _, m in ipairs(Config.Lawmen) do law[joaat(m)] = true end

RegisterNetEvent('sb_wanted:record', function(p, t, h) points, tier, hunted = p, t, h end)
RegisterNetEvent('vorp:SelectedCharacter', function() Wait(4000) TriggerServerEvent('sb_wanted:hello') end)
CreateThread(function() Wait(7000) TriggerServerEvent('sb_wanted:hello') end)
TriggerEvent('chat:addSuggestion', '/record', 'See your criminal record')

-- killings: a dead person nearby whose death the game puts on you, who was not hostile to you
local counted, deputies = {}, {}
CreateThread(function()
    while true do
        Wait(1000)
        local me = PlayerPedId()
        local at = GetEntityCoords(me)
        for _, ped in ipairs(GetGamePool('CPed')) do
            if not counted[ped] and ped ~= me and Yes(IsEntityDead(ped)) and Yes(IsPedHuman(ped)) and not Yes(IsPedAPlayer(ped))
                and #(GetEntityCoords(ped) - at) < 120.0 then
                counted[ped] = true
                if GetPedSourceOfDeath(ped) == me and not deputies[ped] then
                    local rel = GetRelationshipBetweenPeds(ped, me)
                    local isLaw = law[GetEntityModel(ped)] == true
                    if isLaw or rel < 4 then TriggerServerEvent('sb_wanted:kill', isLaw) end
                end
            end
        end
        for ped in pairs(counted) do if not DoesEntityExist(ped) then counted[ped] = nil end end
    end
end)

CreateThread(function()                                  -- K at a sheriff's office: pay your fine
    while true do
        local at, office = GetEntityCoords(PlayerPedId()), nil
        for _, o in ipairs(Config.Offices) do if #(at - o.at) < Config.OfficeReach then office = o end end
        if office and points >= 1 then
            ask('K', ('Pay your fines ($%.2f)'):format(points * Config.FinePerPoint))
            if Yes(IsRawKeyPressed(K)) then ask() TriggerServerEvent('sb_wanted:pay') Wait(1000) end
            Wait(0)
        else ask() Wait(400) end
    end
end)

-- lawmen come looking for Wanted outlaws who ride into town
local function inTown(at)
    for _, o in ipairs(Config.Offices) do if #(at - o.at) < Config.Patrol.town then return true end end
end
local function sendDeputies()
    local me = PlayerPedId()
    local P = Config.Patrol
    local made = {}
    for i = 1, P.deputies do
        local h = joaat(P.models[math.random(#P.models)])
        RequestModel(h)
        local till = GetGameTimer() + 4000
        while not HasModelLoaded(h) and GetGameTimer() < till do Wait(20) end
        if HasModelLoaded(h) then
            local a = math.random() * math.pi * 2
            local p = GetEntityCoords(me)
            local tx, ty = p.x + math.cos(a) * 45.0, p.y + math.sin(a) * 45.0
            local ok, spot = GetSafeCoordForPed(tx, ty, p.z, true, 16)
            if Yes(ok) and spot then
                local ped = CreatePed(h, spot.x, spot.y, spot.z, 0.0, true, false, false, false)
                if ped and ped ~= 0 then
                    Citizen.InvokeNative(0x283978A15512B2FE, ped, true)                   -- _SET_RANDOM_OUTFIT_VARIATION
                    GiveWeaponToPed(ped, joaat('WEAPON_REVOLVER_CATTLEMAN'), 60, false, true, 0, false, 0.5, 1.0, 0, false, 0.0, false)
                    TaskCombatPed(ped, me, 0, 16)
                    deputies[ped] = true
                    made[#made + 1] = ped
                end
            end
            SetModelAsNoLongerNeeded(h)
        end
    end
    if #made > 0 then TriggerEvent('vorp:TipRight', 'Lawmen have spotted you. They are coming!', 5000) end
    SetTimeout(P.lingerSeconds * 1000, function()
        for _, ped in ipairs(made) do
            if DoesEntityExist(ped) then
                if Yes(IsEntityDead(ped)) then DeletePed(ped) else SetPedAsNoLongerNeeded(ped) end
            end
            deputies[ped] = nil
        end
    end)
end
CreateThread(function()
    while true do
        Wait(Config.Patrol.every * 1000)
        local me = PlayerPedId()
        if hunted and not Yes(IsEntityDead(me)) and inTown(GetEntityCoords(me)) and math.random(100) <= Config.Patrol.chance then sendDeputies() end
    end
end)

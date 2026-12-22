-- Treasure maps (client): no marker on the map. Near the spot the ground looks disturbed, and G digs.
local spot, fixed, digging, shown = nil, false, false, nil
local G = 0x47
local function Yes(v) return v == true or v == 1 end
local function tip(m, ms) TriggerEvent('vorp:TipRight', m, ms or 5000) end
local askShown
local function ask(key, text)                                -- the prompt box, sent only when it changes
    local k = (key or '') .. '|' .. (text or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text })
end

RegisterNetEvent('sb_treasure:follow', function(s)
    spot, fixed, shown = vector3(s.x, s.y, s.z), false, nil
end)
RegisterNetEvent('sb_treasure:found', function()
    local me = PlayerPedId()
    local h = joaat('p_chestmedburied01x')
    if IsModelValid(h) then
        RequestModel(h)
        local till = GetGameTimer() + 3000
        while not HasModelLoaded(h) and GetGameTimer() < till do Wait(10) end
        if HasModelLoaded(h) then
            local at = GetOffsetFromEntityInWorldCoords(me, 0.0, 1.0, -1.0)
            local o = CreateObjectNoOffset(h, at.x, at.y, at.z, false, false, false, false)
            PlaceObjectOnGroundProperly(o, true)
            SetModelAsNoLongerNeeded(h)
            SetTimeout(20000, function() if DoesEntityExist(o) then DeleteObject(o) end end)
        end
    end
    spot = nil
end)
RegisterNetEvent('sb_treasure:digging', function(secs)
    if digging then return end
    digging = true
    local me = PlayerPedId()
    local from = GetEntityCoords(me)
    TaskStartScenarioInPlaceHash(me, joaat('WORLD_HUMAN_GRAVEDIG'), -1, true, 0, GetEntityHeading(me), false)
    local till, ok = GetGameTimer() + secs * 1000, true
    while GetGameTimer() < till do
        if Yes(IsEntityDead(me)) or #(GetEntityCoords(me) - from) > 2.0 then ok = false break end
        ask(nil, ('Digging... %d'):format(math.ceil((till - GetGameTimer()) / 1000)))
        Wait(1000)
    end
    ask()
    ClearPedTasks(me)
    if ok then TriggerServerEvent('sb_treasure:dug') end
    Wait(1500)
    digging = false
end)

CreateThread(function()
    while true do
        local wait = 1000
        if spot and not digging then
            local me = PlayerPedId()
            local p = GetEntityCoords(me)
            local d = #(vector2(p.x, p.y) - vector2(spot.x, spot.y))
            if d < 150.0 and not fixed then                      -- once the area is loaded, put the spot on solid ground
                local ok, at = GetSafeCoordForPed(spot.x, spot.y, spot.z, true, 16)
                local base = (Yes(ok) and at) and at or spot
                local hit, gz = GetGroundZFor_3dCoord(base.x, base.y, base.z + 50.0, false)
                if Yes(hit) then
                    spot = vector3(base.x, base.y, gz)
                    fixed = true
                    TriggerServerEvent('sb_treasure:ground', { x = spot.x, y = spot.y, z = spot.z })
                end
            end
            if d < Config.Warm then
                wait = 0
                if shown ~= 'warm' then shown = 'warm' tip('The ground around here looks disturbed.') end
                if d < 12.0 then                                 -- a little loose earth where it lies
                    DrawMarker(0x94FDAE17, spot.x, spot.y, spot.z - .02, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.4, 1.4, .12, 92, 70, 48, 70, false, false, 2, false, nil, nil, false)
                end
                if d < Config.DigReach and not Yes(IsPedOnMount(me)) then
                    ask('G', 'Dig')
                    if Yes(IsRawKeyPressed(G)) then ask() TriggerServerEvent('sb_treasure:dig') Wait(1200) end
                else ask() end
            elseif shown == 'warm' then shown = nil ask() end
        elseif askShown then ask() end
        Wait(wait)
    end
end)

-- Odd jobs (client): the J and E keys, the chore animation and the little job box.
local job, working, near, shown = nil, false, nil, nil
local J, E = 0x4A, 0x45

local function Yes(v) return v == true or v == 1 end
local function Ui(t) SendNUIMessage(t) end
local function free(me)                     -- on foot, alive, not in a menu or a fight
    return not Yes(IsEntityDead(me)) and not Yes(IsPedOnMount(me)) and not Yes(IsPedInAnyVehicle(me, false))
        and not Yes(IsPauseMenuActive()) and not Yes(IsNuiFocused()) and not Yes(IsPedInMeleeCombat(me))
        and not Yes(IsPlayerFreeAiming(PlayerId()))
end

local function floor(x, y, z)                           -- walkable ground near this point, or nil
    local ok, at = GetSafeCoordForPed(x, y, z, true, 16)
    if not Yes(ok) or not at then ok, at = GetSafeCoordForPed(x, y, z, false, 16) end
    if not Yes(ok) or not at then return end
    local hit, gz = GetGroundZFor_3dCoord(at.x, at.y, at.z + 1.5, false)
    if Yes(hit) and math.abs(gz - at.z) < 2.0 then return vector3(at.x, at.y, gz) end
    return at
end
local function place()                                  -- move the server's spots onto ground the game can walk
    local list, any = {}, false
    for k, m in ipairs(job.marks) do
        if not m.placed and not m.done then
            local f = floor(m.x, m.y, m.z)
            if f then list[k] = { x = f.x, y = f.y, z = f.z } any = true end
        end
    end
    if any then TriggerServerEvent('sb_oddjobs:place', list) end
end

RegisterNetEvent('sb_oddjobs:job', function(j)
    local fresh = j and (not job or job.label ~= j.label or job.giver ~= j.giver or (job.done or 0) > j.done)
    job = j
    shown = nil
    if fresh then CreateThread(place) end
end)

local function inRing(me)                               -- the ring you stand in, if any
    if not job then return end
    local p = GetEntityCoords(me)
    for k, m in ipairs(job.marks) do
        if not m.done and (p.x - m.x) ^ 2 + (p.y - m.y) ^ 2 < Config.Ring ^ 2 and (not m.placed or math.abs(p.z - 1.0 - m.z) < 2.5) then return k end
    end
end
CreateThread(function()                                 -- the gold rings on the ground
    while true do
        local drew = false
        if job and job.done < job.need and not working then
            local p = GetEntityCoords(PlayerPedId())
            for _, m in ipairs(job.marks) do
                if not m.done and #(p - vector3(m.x, m.y, m.z)) < 90.0 then
                    drew = true
                    local d = Config.Ring * 2
                    DrawMarker(0x94FDAE17, m.x, m.y, m.z + .03, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, d, d, .35, 240, 195, 115, 110, false, false, 2, false, nil, nil, false)
                end
            end
        end
        Wait(drew and 0 or 300)
    end
end)

RegisterNetEvent('sb_oddjobs:work', function()          -- the server agreed: work here for a while
    if not job or working then return end
    working = true
    local me = PlayerPedId()
    local from = GetEntityCoords(me)
    local function using() return Yes(IsPedUsingAnyScenario(me)) end
    local function settle()                              -- wait out the last chore's put-away
        local t = GetGameTimer() + 4000
        while using() and GetGameTimer() < t do Wait(100) end
        if using() then ClearPedTasksImmediately(me) Wait(150) end
    end
    local function go()
        TaskStartScenarioInPlaceHash(me, joaat(job.scenario), -1, true, 0, GetEntityHeading(me), false)
        local t = GetGameTimer() + 4000
        while not using() and GetGameTimer() < t do Wait(100) end
        return using()
    end
    settle()
    local started = go()
    if not started then ClearPedTasksImmediately(me) Wait(250) started = go() end
    if Config.Debug then print('[sb_oddjobs] chore started: ' .. tostring(started)) end
    if not started then
        TriggerServerEvent('sb_oddjobs:stop')
        TriggerEvent('vorp:TipRight', "Couldn't start the chore here. Try again.", 3500)
        working = false shown = nil
        return
    end
    local till = GetGameTimer() + job.secs * 1000
    local ok = true
    Wait(1000)
    while GetGameTimer() < till do
        local left = math.ceil((till - GetGameTimer()) / 1000)
        Ui({ action = 'work', verb = job.verb, left = left, total = job.secs })
        if not Yes(IsPedUsingAnyScenario(me)) or Yes(IsEntityDead(me)) or #(GetEntityCoords(me) - from) > 1.8 then ok = false break end
        Wait(200)
    end
    Ui({ action = 'work' })
    if ok then TriggerServerEvent('sb_oddjobs:done') else TriggerServerEvent('sb_oddjobs:stop') end
    if Yes(IsPedUsingAnyScenario(me)) then ClearPedTasks(me) end
    local t = GetGameTimer() + 5000
    while Yes(IsPedUsingAnyScenario(me)) and GetGameTimer() < t do Wait(100) end
    working = false
    shown = nil
end)

CreateThread(function()                                 -- which giver is beside you
    while true do
        local at, best, far = GetEntityCoords(PlayerPedId()), nil, Config.AskReach
        for i, g in ipairs(Config.Givers) do
            local d = #(at - g.at)
            if d < far then best, far = i, d end
        end
        near = best
        Wait(400)
    end
end)

CreateThread(function()
    while true do
        local me = PlayerPedId()
        local ask, hud = nil, nil
        if not working and free(me) then
            if near and (not job or job.giver == near) then
                ask = not job and 'Ask for work' or job.done >= job.need and 'Get paid' or 'Quit this job'
            end
            if job and job.done < job.need and not (near and job.giver == near) then hud = inRing(me) and 'ring' or 'look' end
        end
        local key = (ask or '') .. (hud or '') .. (job and job.done or '') .. (job and job.label or '')
        if key ~= shown then
            shown = key
            Ui({ action = 'show', ask = ask, job = job and { label = job.label, done = job.done, need = job.need, work = hud == 'ring' } or nil })
        end
        if ask and Yes(IsRawKeyPressed(J)) then
            TriggerServerEvent('sb_oddjobs:ask', near)
            Wait(600)
        elseif hud == 'ring' and Yes(IsRawKeyPressed(E)) then
            TriggerServerEvent('sb_oddjobs:begin')
            Wait(800)
        else
            Wait((ask or job) and 0 or 250)
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() and working then ClearPedTasks(PlayerPedId()) end
end)

-- Saloon company (client): at night one of the girls comes over to you, asks, and if you say yes takes you upstairs
-- and the screen fades to black. Say no and she goes back; a while later another one may try her luck.
local moved, taken = {}, {}
local girl, here, spot, busy, cam, answer, shown = nil, nil, nil, false, nil, nil, nil
local names = {}
local phase, nextTry, inside, asking, walked, fresh = 'idle', 0, nil, nil, 0, false     -- phase: idle, walking, asking, back

local function yes(v) return v == true or v == 1 end
local function ui(t) SendNUIMessage(t) end
local function say(m) if Config.Debug then print('[sb_saloon] ' .. m) end end
local function load(ask, loaded, what)
    ask(what)
    local till = GetGameTimer() + 5000
    while not loaded(what) do if GetGameTimer() > till then return false end Wait(10) end
    return true
end
local function fit(me)
    return yes(IsPedOnFoot(me)) and not (yes(IsEntityDead(me)) or yes(IsPedRagdoll(me)) or yes(IsPedFalling(me)) or yes(IsPedSwimming(me)))
end
local function faceTo(a, b) return math.deg(math.atan(-(b.x - a.x), b.y - a.y)) % 360.0 end

---------------------------------------------------------------------------
-- finding a place to stand
---------------------------------------------------------------------------
local function ray(a, b, skip)                           -- walls, objects and people
    local _, hit, p = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 + 16 + 256, skip or PlayerPedId(), 7))
    if yes(hit) then return p end
end
local function floorAt(x, y, z)                          -- the floor, when it is on this storey
    local p = ray(vector3(x, y, z + 1.1), vector3(x, y, z - .6))
    if p and math.abs(p.z - z) < .35 then return p.z end
end
local function roomy(x, y, z, r)
    for i = 0, 7 do
        local a = i * math.pi / 4
        for _, h in ipairs({ .35, 1.1 }) do
            if ray(vector3(x, y, z + h), vector3(x + math.cos(a) * r, y + math.sin(a) * r, z + h)) then return false end
        end
    end
    return true
end
local function standing(seed)                            -- the nearest free spot on the saloon floor
    for r = 0.0, 6.0, .75 do
        for i = 0, (r == 0 and 0 or 11) do
            local a = i * math.pi / 6
            local x, y = seed.x + math.cos(a) * r, seed.y + math.sin(a) * r
            local z = floorAt(x, y, seed.z)
            if z and roomy(x, y, z, .6) then return vector3(x, y, z) end
        end
    end
end
local function hallway(door)                             -- the longest clear way up to a door: there you walk and there the camera hangs
    local best, far, score
    for i = 0, 23 do
        local a = i * math.pi / 12
        local dx, dy = math.cos(a), math.sin(a)
        local from = vector3(door.x + dx * .7, door.y + dy * .7, door.z + 1.2)
        local p = ray(from, vector3(door.x + dx * 5.0, door.y + dy * 5.0, door.z + 1.2))
        local d = p and math.sqrt((p.x - door.x) ^ 2 + (p.y - door.y) ^ 2) or 5.0
        if d > 2.2 and (not best or d > score - 10) then
            local ok, inside = true, 10                              -- floor all the way: no stairwell, no balcony edge
            for s = .9, math.min(d - .5, 3.4), .5 do
                local x, y = door.x + dx * s, door.y + dy * s
                local z = floorAt(x, y, door.z)
                if not z then ok = false break end
                if GetInteriorFromCollision(x, y, z + 1.0) == 0 then inside = 0 end         -- a balcony: only if there is nothing else
            end
            if ok and (not best or d + inside > score) then best, far, score = vector3(dx, dy, 0.0), d, d + inside end
        end
    end
    return best, far
end

---------------------------------------------------------------------------
-- her
---------------------------------------------------------------------------
local function away()
    if girl and DoesEntityExist(girl) then DeleteEntity(girl) end
    girl = nil
end
local function idle()
    if not girl then return end
    ClearPedTasks(girl)
    TaskStartScenarioInPlaceHash(girl, joaat('WORLD_HUMAN_FAN'), -1, true, false, false, false)
end
local function arrive(id)
    local s, m = Config.Saloons[id], moved[id]
    local p, h = nil, nil
    if m then p, h = vector3(m.x, m.y, m.z - 1.0), m.h + 0.0
    else
        p = standing(s.seed)
        if not p then say(id .. ': no free spot'); return end
        h = faceTo(p, GetEntityCoords(PlayerPedId()))
    end
    local hash = joaat(s.model)
    if not load(RequestModel, HasModelLoaded, hash) then return say(id .. ': model') end
    if girl then return end
    girl = CreatePed(hash, p.x, p.y, p.z, h, false, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    if not girl or girl == 0 then girl = nil return end
    SetRandomOutfitVariation(girl, true)
    SetEntityInvincible(girl, true)
    SetBlockingOfNonTemporaryEvents(girl, true)
    names[id] = s.names[math.random(#s.names)]             -- a new one each time
    phase = 'idle'
    here, spot = id, p
    idle()
    say(('%s: %s at %.2f %.2f %.2f'):format(id, names[id], p.x, p.y, p.z))
end

---------------------------------------------------------------------------
-- upstairs
---------------------------------------------------------------------------
local function dropCam()
    if cam then RenderScriptCams(false, false, 0, true, true, 0); DestroyCam(cam, false); cam = nil end
end
local function pass(ms, me)                              -- wait without controls; false: something happened to you
    local till = GetGameTimer() + ms
    while GetGameTimer() < till do
        Wait(0)
        DisableAllControlActions(0)
        HideHudAndRadarThisFrame()
        if yes(IsEntityDead(me)) then return false end
    end
    return true
end
local function black(ms, me) DoScreenFadeOut(ms); return pass(ms + 100, me) end

local function upstairs(id, price, n)
    local s, me = Config.Saloons[id], PlayerPedId()
    local start, heading = GetEntityCoords(me), GetEntityHeading(me)
    local full = GetResourceKvpString('scene') ~= 'short'
    local door = s.doors[n] or s.doors[1]
    ui({ action = 'bars', on = true })
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    local alive = true
    if full then
        -- she leads the way; the game knows the stairs
        ui({ action = 'line', text = s.up and '"Come on upstairs with me, honey."' or '"Come on in the back with me, honey."', who = names[id] })
        ClearPedTasks(girl)
        TaskTurnPedToFaceEntity(girl, me, 900, 0.0, 0.0, 0.0)
        TaskTurnPedToFaceEntity(me, girl, 900, 0.0, 0.0, 0.0)
        alive = pass(1800, me)
        if alive then
            FreezeEntityPosition(girl, false)
            TaskFollowNavMeshToCoord(girl, door.x, door.y, door.z, 1.0, -1, .8, 0, 0.0)
            alive = pass(700, me)
        end
        if alive then
            TaskFollowToOffsetOfEntity(me, girl, 0.0, -1.1, 0.0, 1.0, -1, .6, true, false, true, false, false, false)
            alive = pass(5500, me)
        end
    end
    if alive then alive = black(900, me) end
    if alive and full then
        -- at the door of the room
        ClearPedTasksImmediately(me); ClearPedTasksImmediately(girl)
        local dir, far = hallway(door)
        if not dir then                                  -- that storey may not be there yet while you stand below
            RequestCollisionAtCoord(door.x, door.y, door.z)
            alive = pass(600, me)
            dir, far = hallway(door)
        end
        if dir and alive then
            local function along(d, side) return vector3(door.x + dir.x * d - dir.y * (side or 0), door.y + dir.y * d + dir.x * (side or 0), door.z) end
            local walk = math.min(far - .5, 3.2)
            local a, b = along(walk - .8), along(walk)
            local h = faceTo(a, door)
            SetEntityCoordsNoOffset(girl, a.x, a.y, a.z + 1.0, false, false, false); SetEntityHeading(girl, h)
            SetEntityCoordsNoOffset(me, b.x, b.y, b.z + 1.0, false, false, false); SetEntityHeading(me, h)
            local eye = along(math.min(far - .25, walk + 1.4))
            cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', eye.x, eye.y, eye.z + 2.0, 0.0, 0.0, 0.0, 50.0, false, 0)
            PointCamAtCoord(cam, door.x, door.y, door.z + 1.1)
            SetCamActive(cam, true)
            RenderScriptCams(true, false, 0, true, true, 0)
            alive = pass(400, me)
            local g, m = along(.75), along(1.6)
            TaskGoStraightToCoord(girl, g.x, g.y, g.z, 1.0, -1, h, .1, 0)
            TaskGoStraightToCoord(me, m.x, m.y, m.z, 1.0, -1, h, .1, 0)
            DoScreenFadeIn(600)
            alive = alive and pass(2600, me)
            if alive then TaskTurnPedToFaceEntity(girl, me, -1, 0.0, 0.0, 0.0); alive = pass(1300, me) end
            if alive then alive = black(1200, me) end
            dropCam()
            ClearPedTasksImmediately(me); ClearPedTasksImmediately(girl)
            say(('%s: door %d, %.1f m'):format(id, n, far))
        else say(('%s: no way found to door %d'):format(id, n)) end
        SetEntityCoordsNoOffset(me, start.x, start.y, start.z, false, false, false)
        SetEntityHeading(me, heading)
    end
    if alive then                                        -- the rest is nobody's business
        FreezeEntityPosition(me, true)
        ui({ action = 'card', text = Config.Cards[math.random(#Config.Cards)] })
        alive = pass(full and 3600 or 2200, me)
        ui({ action = 'card' })
        FreezeEntityPosition(me, false)
    end
    if alive then for core = 0, 1 do Citizen.InvokeNative(0xC6258F41D86676E0, me, core, 100) end end       -- health and stamina cores
    if girl and DoesEntityExist(girl) then
        local h = moved[id] and moved[id].h + 0.0 or faceTo(spot, start)
        ClearPedTasksImmediately(girl)
        SetEntityCoordsNoOffset(girl, spot.x, spot.y, spot.z + 1.0, false, false, false)
        SetEntityHeading(girl, h)
        idle()
    end
    ui({ action = 'bars', on = false })
    DoScreenFadeIn(1200)
    if alive then ui({ action = 'line', who = names[id], text = '"Come back and see me, honey."', paid = price }) end
end

local function ask()
    if busy then return end
    busy = true
    local id = here
    answer = nil
    TriggerServerEvent('sb_saloon:start', id)
    local till = GetGameTimer() + 5000
    while answer == nil and GetGameTimer() < till do Wait(20) end
    if answer and girl then
        local ok, e = pcall(upstairs, id, answer.price, answer.door)
        if not ok then                                   -- never leave anybody in the dark
            print('[sb_saloon] ' .. tostring(e))
            dropCam(); FreezeEntityPosition(PlayerPedId(), false); ui({ action = 'card' }); ui({ action = 'bars', on = false }); DoScreenFadeIn(500)
        end
    end
    TriggerServerEvent('sb_saloon:finish', id)
    Wait(500)
    busy = false
end

---------------------------------------------------------------------------
RegisterNetEvent('sb_saloon:go', function(price, door) answer = { price = price, door = door } end)
RegisterNetEvent('sb_saloon:no', function() answer = false end)
RegisterNetEvent('sb_saloon:busy', function(id, who) taken[id] = who end)
RegisterNetEvent('sb_saloon:state', function(m, who)
    moved = m or {}
    if who then taken = who end
    if not busy then away() end                          -- comes back at the new spot
end)
RegisterCommand('saloonscene', function()                -- the whole scene, or straight to the end
    local short = GetResourceKvpString('scene') ~= 'short'
    SetResourceKvp('scene', short and 'short' or 'full')
    TriggerEvent('vorp:TipRight', short and 'Saloon scene: skipped from now on.' or 'Saloon scene: shown from now on.', 4000)
end, false)

CreateThread(function()                                  -- is there a saloon here, is it night, is she in?
    Wait(3000)
    TriggerServerEvent('sb_saloon:hello')
    while true do
        Wait(1000)
        if not busy then
            local at, near = GetEntityCoords(PlayerPedId()), nil
            for id, s in pairs(Config.Saloons) do if #(at - s.seed) < 25.0 then near = id end end
            local other = near and taken[near] and taken[near] ~= GetPlayerServerId(PlayerId())
            if girl and (here ~= near or not GlobalState.saloonNight or other or not DoesEntityExist(girl)) then away() end
            if near and not girl and GlobalState.saloonNight and not other then arrive(near) end
        end
    end
end)
---------------------------------------------------------------------------
-- she comes over
---------------------------------------------------------------------------
local function quiet(me)                                 -- not while you play the piano, sit, ride or have a menu open
    return fit(me) and not yes(IsPedUsingAnyScenario(me)) and not yes(IsNuiFocused()) and not yes(IsPauseMenuActive())
        and not yes(IsPedInMeleeCombat(me)) and not yes(IsPlayerFreeAiming(PlayerId()))
end
local function goBack()
    if not girl then return end
    phase = 'back'
    ClearPedTasks(girl)
    TaskFollowNavMeshToCoord(girl, spot.x, spot.y, spot.z, 1.0, -1, .4, 0, 0.0)
end
local function offer(on)
    asking = on
    local s = here and Config.Saloons[here]
    ui(on and s and { action = 'offer', name = names[here], text = '"' .. on .. '"', price = s.price, up = s.up } or { action = 'offer' })
end
local function decline(text)
    offer(nil)
    ui({ action = 'line', who = names[here], text = text })
    nextTry = GetGameTimer() + Config.Again * 1000
    fresh = true
    goBack()
end
CreateThread(function()
    while true do
        local me, sleep = PlayerPedId(), 400
        local now = GetGameTimer()
        if girl and DoesEntityExist(girl) and not busy then
            local at, her = GetEntityCoords(me), GetEntityCoords(girl)
            local d = #(at - her)
            local s = Config.Saloons[here]
            local inRoom = #(at - (spot or s.seed)) < 11.0 and math.abs(at.z - 1.0 - (spot or s.seed).z) < 2.0
            if inRoom and not inside then inside = now nextTry = math.max(nextTry, now + Config.Notice * 1000) end
            if not inRoom then inside = nil end
            if phase == 'idle' and now >= nextTry and fresh and not yes(IsEntityOnScreen(girl)) then
                local id = here
                fresh = false
                away()
                arrive(id)
            elseif phase == 'idle' then
                if inRoom and now >= nextTry and quiet(me) then
                    phase = 'walking'
                    ClearPedTasks(girl)
                    TaskGoToEntity(girl, me, 20000, 1.3, 1.0, 0, 0)
                    walked = now
                    say(here .. ': ' .. names[here] .. ' comes over')
                end
            elseif phase == 'walking' then
                sleep = 100
                if not inRoom or not quiet(me) or now - walked > 20000 then goBack()
                elseif d < 1.9 then
                    phase = 'asking'
                    ClearPedTasks(girl)
                    TaskTurnPedToFaceEntity(girl, me, -1, 0.0, 0.0, 0.0)
                    offer(Config.Lines[math.random(#Config.Lines)])
                    walked = now
                end
            elseif phase == 'asking' then
                sleep = 0
                if yes(IsRawKeyPressed(0x59)) then                        -- Y
                    offer(nil)
                    phase = 'idle'
                    nextTry = now + (Config.Cooldown + 30) * 1000
                    CreateThread(ask)
                elseif yes(IsRawKeyPressed(0x4E)) then decline('"Suit yourself, honey."')      -- N
                elseif d > 4.0 or not quiet(me) or now - walked > 20000 then decline('"Your loss, sugar."')
                end
            elseif phase == 'back' then
                if (her.x - spot.x) ^ 2 + (her.y - spot.y) ^ 2 < 1.2 ^ 2 or now - (walked or now) > 30000 then
                    phase = 'idle'
                    idle()
                end
            end
        elseif asking then offer(nil) end
        Wait(sleep)
    end
end)
AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    away()
    if busy then dropCam(); FreezeEntityPosition(PlayerPedId(), false); DoScreenFadeIn(0) end
end)

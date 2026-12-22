-- Bounty Hunting (client)
local Core = exports.vorp_core:GetCore()

local KEY_G <const> = 0x760A9C6F
local BLIP_BOUNTY_TARGET <const> = 953018525          -- BLIP_STYLE_BOUNTY_TARGET (same value vorp_outlaws uses)
local BLIP_STYLE_AREA <const> = joaat("BLIP_STYLE_AREA")

local Mission = nil     -- active contract (client view)
local boardOpen = false
local boardCam = nil

---------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------
local function objective(text, ms) Core.NotifyObjective(text, ms or 6000) end
local function tip(text, ms) Core.NotifyRightTip(text, ms or 4000) end

local function removeBlip(b)
    if b and DoesBlipExist(b) then RemoveBlip(b) end
end

local function setBlipName(blip, name)
    Citizen.InvokeNative(0x9CB1A1623062F402, blip, name) -- _SET_BLIP_NAME
end

local function gpsTo(x, y, z)
    ClearGpsMultiRoute()
    local p = GetEntityCoords(PlayerPedId())
    StartGpsMultiRoute(6, true, true) -- same colour index vorp_utils uses
    AddPointToGpsMultiRoute(p.x, p.y, p.z, false)
    AddPointToGpsMultiRoute(x, y, z, false)
    SetGpsMultiRouteRender(true)
end

local function clearGps()
    SetGpsMultiRouteRender(false)
    ClearGpsMultiRoute()
end

local function loadModel(name)
    local hash = joaat(name)
    if not IsModelInCdimage(hash) then return nil end
    RequestModel(hash, false)
    local t = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do
        if GetGameTimer() > t then return nil end
        Wait(10)
    end
    return hash
end

local function groundAt(x, y, z)
    RequestCollisionAtCoord(x, y, z)
    for i = 1, 20 do
        local ok, gz = GetGroundZFor_3dCoord(x, y, z + 60.0, false)
        if ok and gz and gz ~= 0.0 then return gz end
        Wait(50)
    end
    return z
end

---------------------------------------------------------------------------
-- bounty boards: load the real board models, blips, prompt
---------------------------------------------------------------------------
local BoardBlips = {}
local promptGroup = GetRandomIntInRange(0, 0xffffff)
local boardPrompt, handInPrompt

CreateThread(function()
    for _, b in pairs(Config.Boards) do
        if b.imap then RequestImap(b.imap) end
        if Config.ShowBoardBlips then
            local blip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, b.x, b.y, b.z) -- BlipAddForCoords
            SetBlipSprite(blip, joaat("blip_mp_bounty_hunter_introduction"), true)
            SetBlipScale(blip, 0.2)
            setBlipName(blip, "Bounty Board")
            BoardBlips[#BoardBlips + 1] = blip
        end
    end

    local function mkPrompt(label)
        local p = UiPromptRegisterBegin()
        UiPromptSetControlAction(p, KEY_G)
        UiPromptSetText(p, VarString(10, 'LITERAL_STRING', label))
        UiPromptSetEnabled(p, true)
        UiPromptSetVisible(p, true)
        UiPromptSetStandardMode(p, true)
        UiPromptSetGroup(p, promptGroup, 0)
        UiPromptRegisterEnd(p)
        return p
    end
    boardPrompt = mkPrompt("Read Bounty Board")
    handInPrompt = mkPrompt("Hand Over Bounty")
end)

local function nearestBoard(pos, maxDist)
    local best, bestD
    for key, b in pairs(Config.Boards) do
        local d = #(pos - vector3(b.x, b.y, b.z))
        if d <= maxDist and (not bestD or d < bestD) then best, bestD = key, d end
    end
    return best, bestD
end

---------------------------------------------------------------------------
-- board UI
---------------------------------------------------------------------------
local currentBoardKey = nil

local function closeBoard()
    if not boardOpen then return end
    boardOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = "close" })
    if boardCam then
        RenderScriptCams(false, true, 600, true, true, 0)
        DestroyCam(boardCam, false)
        boardCam = nil
    end
    FreezeEntityPosition(PlayerPedId(), false)
end

local function openBoard(key)
    local data = Core.Callback.TriggerAwait('sb_bounties:getBoard', key)
    if not data then return tip("You can't read the board from here") end
    currentBoardKey = key
    boardOpen = true

    -- camera looks at the board over the player's shoulder, like story mode
    local b = Config.Boards[key]
    local bpos = vector3(b.x, b.y, b.z)
    local ppos = GetEntityCoords(PlayerPedId())
    local dir = ppos - bpos
    local len = #dir
    if len < 0.1 then dir = vector3(0.0, -1.0, 0.0) else dir = dir / len end
    local cpos = bpos + dir * 1.7 + vector3(0.0, 0.0, 0.25)
    boardCam = CreateCamWithParams("DEFAULT_SCRIPTED_CAMERA", cpos.x, cpos.y, cpos.z, 0.0, 0.0, 0.0, 50.0, false, 0)
    PointCamAtCoord(boardCam, bpos.x, bpos.y, bpos.z)
    SetCamActive(boardCam, true)
    RenderScriptCams(true, true, 600, true, true, 0)
    FreezeEntityPosition(PlayerPedId(), true)

    SetNuiFocus(true, true)
    SendNUIMessage({ action = "open", board = data.board, posters = data.posters, hasActive = data.hasActive or Mission ~= nil })
end

RegisterNUICallback("close", function(_, cb)
    cb("ok")
    closeBoard()
end)

---------------------------------------------------------------------------
-- mission
---------------------------------------------------------------------------
local function cleanupMission(deletePeds)
    if not Mission then return end
    removeBlip(Mission.areaBlip)
    removeBlip(Mission.targetBlip)
    removeBlip(Mission.dropBlip)
    removeBlip(Mission.markBlip)
    clearGps()
    if deletePeds then
        for _, p in ipairs(Mission.gang or {}) do
            if DoesEntityExist(p) then DeletePed(p) end
        end
        if Mission.target and DoesEntityExist(Mission.target) then DeletePed(Mission.target) end
    else
        for _, p in ipairs(Mission.gang or {}) do
            if DoesEntityExist(p) then SetEntityAsNoLongerNeeded(p) end
        end
    end
    Mission = nil
end

local function failMission(reason)
    if not Mission then return end
    TriggerServerEvent('sb_bounties:server:fail')
    Core.NotifySimpleTop("Bounty Failed", reason, 5000)
    cleanupMission(true)
end

-- goesOn: the rest of the posse is still on it, so the target stays
RegisterNetEvent('sb_bounties:client:failed', function(reason, goesOn)
    if not Mission then return end
    Core.NotifySimpleTop(goesOn and "Off the Hunt" or "Bounty Failed", reason, 5000)
    if goesOn then Mission.target, Mission.gang = nil, {} end
    cleanupMission(not goesOn)
end)
-- alone: the bounty is lost. In a posse: another rider may take over, the server decides. -> true when it is over
local function lose(reason)
    if Mission.riders <= 1 then failMission(reason) return true end
    Mission.host, Mission.hostSince = false, nil
    TriggerServerEvent('sb_bounties:server:relinquish', reason)
    return false
end
local function fromNet(net)
    if not net or not NetworkDoesNetworkIdExist(net) then return nil end
    local e = NetworkGetEntityFromNetworkId(net)
    return e and e ~= 0 and DoesEntityExist(e) and e or nil
end

local function spawnPeds()
    local m = Mission
    local h = m.hideout
    local rng = m.seed
    local function rand(a, b) rng = (rng * 1103515245 + 12345) % 2147483648 return a + (rng % (b - a + 1)) end

    local tx, ty = h.x + rand(-4, 4), h.y + rand(-4, 4)
    local tz = groundAt(tx, ty, h.z)
    local thash = loadModel(m.model)
    if not thash then return false end

    local target = CreatePed(thash, tx, ty, tz, rand(0, 359) + 0.0, true, true, false, false)
    local t = GetGameTimer() + 5000
    while not DoesEntityExist(target) and GetGameTimer() < t do Wait(0) end
    if not DoesEntityExist(target) then return false end
    Citizen.InvokeNative(0x283978A15512B2FE, target, true) -- random outfit
    SetEntityAsMissionEntity(target, true, true)
    SetBlockingOfNonTemporaryEvents(target, true)
    Citizen.InvokeNative(0x98EFA132A4117BE1, target, m.poster.name) -- SetPedNameDebug
    Citizen.InvokeNative(0x4A48B6E03BABB4AC, target, m.poster.name) -- SetPedPromptName (shows their name when you look at them)
    if m.behaviour == "fight" then
        GiveWeaponToPed(target, joaat("WEAPON_REVOLVER_CATTLEMAN"), 60, false, true, 0, false, 0.5, 1.0, 0, false, 0.0, false)
    end
    TaskStartScenarioInPlace(target, joaat(Config.IdleScenarios[rand(1, #Config.IdleScenarios)]), -1, true, false, false, false)
    SetModelAsNoLongerNeeded(thash)
    m.target = target

    m.gang = {}
    local gangNet = {}
    for i = 1, m.gangSize do
        local gmodel = Config.TargetModels[rand(1, #Config.TargetModels)]
        local ghash = loadModel(gmodel)
        if ghash then
            local gx, gy = tx + rand(-8, 8), ty + rand(-8, 8)
            local gz = groundAt(gx, gy, tz)
            local g = CreatePed(ghash, gx, gy, gz, rand(0, 359) + 0.0, true, true, false, false)
            local t2 = GetGameTimer() + 3000
            while not DoesEntityExist(g) and GetGameTimer() < t2 do Wait(0) end
            if DoesEntityExist(g) then
                Citizen.InvokeNative(0x283978A15512B2FE, g, true)
                SetEntityAsMissionEntity(g, true, true)
                GiveWeaponToPed(g, joaat(Config.GangWeapons[rand(1, #Config.GangWeapons)]), 100, false, true, 0, false, 0.5, 1.0, 0, false, 0.0, false)
                TaskStartScenarioInPlace(g, joaat(Config.IdleScenarios[rand(1, #Config.IdleScenarios)]), -1, true, false, false, false)
                m.gang[#m.gang + 1] = g
                local net = NetworkGetNetworkIdFromEntity(g)
                SetNetworkIdExistsOnAllMachines(net, true)
                gangNet[#gangNet + 1] = net
            end
            SetModelAsNoLongerNeeded(ghash)
        end
    end

    local tnet = NetworkGetNetworkIdFromEntity(target)
    SetNetworkIdExistsOnAllMachines(tnet, true)
    TriggerServerEvent('sb_bounties:server:spawned', tnet, gangNet)
    return true
end

local function makeHostile(ped, at)
    if not DoesEntityExist(ped) or IsEntityDead(ped) then return end
    SetBlockingOfNonTemporaryEvents(ped, false)
    SetPedRelationshipGroupHash(ped, joaat("bandits"))
    ClearPedTasks(ped, true, true)
    TaskCombatPed(ped, at or PlayerPedId(), 0, 16)
end
-- the gunmen pick their man among the riders who are near
local function ridersNear()
    local t, me = { PlayerPedId() }, GetEntityCoords(PlayerPedId())
    if Mission.riders > 1 and GetResourceState('sb_posse') == 'started' then
        for _, pl in ipairs(GetActivePlayers()) do
            local ped = GetPlayerPed(pl)
            if pl ~= PlayerId() and ped ~= 0 and not IsEntityDead(ped) and #(GetEntityCoords(ped) - me) < 120.0 and exports.sb_posse:IsMember(GetPlayerServerId(pl)) then t[#t + 1] = ped end
        end
    end
    return t
end

local function enemies()
    SetRelationshipBetweenGroups(5, joaat("PLAYER"), joaat("bandits"))
    SetRelationshipBetweenGroups(5, joaat("bandits"), joaat("PLAYER"))
end
local function targetReacts()
    local m, near = Mission, ridersNear()
    enemies()
    for i, g in ipairs(m.gang) do makeHostile(g, near[(i - 1) % #near + 1]) end

    local t = m.target
    if m.behaviour == "fight" then
        makeHostile(t)
        objective("~e~" .. m.poster.name .. "~q~ is putting up a fight! Take them down - alive if you can.")
    elseif m.behaviour == "flee" then
        ClearPedTasks(t, true, true)
        SetBlockingOfNonTemporaryEvents(t, false)
        Citizen.InvokeNative(0xFD45175A6DFD7CE9, t, PlayerPedId(), 3, 0, -1.0, -1, 0) -- TaskFleePed
        objective(m.poster.name .. " is running! Lasso or hogtie them before they escape.")
    else
        objective("Aim your weapon at " .. m.poster.name .. " to make them surrender.")
        m.surrenderDeadline = GetGameTimer() + 25000
    end
end

local function startHandInStage()
    local m = Mission
    removeBlip(m.areaBlip); m.areaBlip = nil
    removeBlip(m.markBlip); m.markBlip = nil
    local b = Config.Boards[m.board]
    m.dropBlip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, b.x, b.y, b.z)
    SetBlipSprite(m.dropBlip, joaat("blip_mp_bounty_hunter_introduction"), true)
    setBlipName(m.dropBlip, m.boardLabel .. " Sheriff")
    gpsTo(b.x, b.y, b.z)
end

local function isCaptured(t)
    if not t or not DoesEntityExist(t) then return false end
    return IsPedDeadOrDying(t, true) or IsPedHogtied(t) == 1 or IsPedHogtied(t) == true or IsEntityAttached(t)
end

local function nearSheriff(pos)
    local b = Config.Boards[Mission.board]
    if #(pos - vector3(b.x, b.y, b.z)) <= Config.HandInDistance then return true end
    if b.office and #(pos - b.office) <= Config.HandInDistance then return true end
    return false
end

local function tryHandIn()
    local m = Mission
    local reply = Core.Callback.TriggerAwait('sb_bounties:handIn')
    if type(reply) == "table" and reply.ok then
        local res = reply.data
        Core.NotifySimpleTop("Bounty Collected", ("%s - %s - $%.2f"):format(res.name, res.alive and "Alive" or "Dead", res.amount) .. ((res.gold or 0) > 0 and (" + %.2f gold"):format(res.gold) or ""), 6000)
        cleanupMission(false)
        return true
    end
    tip((type(reply) == "table" and reply.msg) or "The sheriff won't take that")
    if type(reply) == "table" and reply.over then cleanupMission(true) return true end
    return false
end

RegisterCommand('handinbounty', function()
    if not Mission then return tip("You are not hunting a bounty") end
    if not isCaptured(Mission.target) then return tip(Mission.poster.name .. " must be hogtied or dead first") end
    tryHandIn()
end, false)

RegisterCommand('bountystatus', function()
    if not Mission then return tip("No active bounty") end
    local m = Mission
    local pos = GetEntityCoords(PlayerPedId())
    local b = Config.Boards[m.board]
    local t = m.target
    local msg = ("stage=%s | target exists=%s | hogtied=%s | dead=%s | attached=%s | dist to %s board=%.0fm"):format(
        tostring(m.stage), tostring(t and DoesEntityExist(t)),
        tostring(t and DoesEntityExist(t) and IsPedHogtied(t)), tostring(t and DoesEntityExist(t) and IsPedDeadOrDying(t, true)),
        tostring(t and DoesEntityExist(t) and IsEntityAttached(t)), m.boardLabel, #(pos - vector3(b.x, b.y, b.z)))
    print("[sb_bounties] " .. msg)
    tip(msg, 10000)
end, false)

-- a rider whose game does not run the target: follow what the host reports, tell when the target sees us
local function follow(m, ped, pos)
    m.target = fromNet(m.targetNet)
    local t = m.target
    if not t then return end
    if m.stage == "search" and GetGameTimer() > (m.nextSeen or 0) then
        local d = #(pos - GetEntityCoords(t))
        local seen = d <= Config.SpotDistance or (d <= 80.0 and IsPedShooting(ped)) or HasEntityBeenDamagedByEntity(t, ped, true, true)
        for _, n in ipairs(m.gangNet or {}) do local g = not seen and fromNet(n); if g and HasEntityBeenDamagedByEntity(g, ped, true, true) then seen = true end end
        if seen then m.nextSeen = GetGameTimer() + 2000; TriggerServerEvent('sb_bounties:server:seen') end
    elseif m.stage == "chase" and not (m.targetBlip and DoesBlipExist(m.targetBlip)) then
        m.targetBlip = Citizen.InvokeNative(0x23F74C2FDA6E7C61, BLIP_BOUNTY_TARGET, t)
        setBlipName(m.targetBlip, m.poster.name)
    end
    if m.stage == "chase" and m.behaviour == "surrender" and not m.surrendered and GetGameTimer() > (m.nextAim or 0)
        and #(pos - GetEntityCoords(t)) <= 20.0 and IsPlayerFreeAimingAtEntity(PlayerId(), t) then
        m.nextAim = GetGameTimer() + 2000; TriggerServerEvent('sb_bounties:server:seen')
    end
end
-- this game runs the target from now on (the one before died, fell behind or left)
local function takeOver(m)
    m.target = fromNet(m.targetNet)
    if not m.target then
        m.hostSince = m.hostSince or GetGameTimer()
        if GetGameTimer() - m.hostSince > 10000 then return lose(m.poster.name .. " got away") end
        return false
    end
    m.gang = {}
    for _, n in ipairs(m.gangNet or {}) do local g = fromNet(n); if g then m.gang[#m.gang + 1] = g end end
    for _, p in ipairs({ m.target, table.unpack(m.gang) }) do
        NetworkRequestControlOfEntity(p)
        SetEntityAsMissionEntity(p, true, true)
    end
    m.taking = nil
    if m.stage == "chase" and not m.surrendered and not isCaptured(m.target) then targetReacts() end
    return false
end

local function missionLoop()
    CreateThread(function()
        local escapeTimer = 0
        local mine = Mission
        while Mission == mine do
            local m = Mission
            local sleep = 500
            local ped = PlayerPedId()
            local pos = GetEntityCoords(ped)

            local dead = IsEntityDead(ped)
            if dead and (m.riders <= 1 or m.host) then
                if m.riders <= 1 then failMission("You died") break end
                if m.stage ~= "travel" then lose("The whole posse went down") end
            end
            if m.stage ~= "travel" and not m.host then follow(m, ped, pos)
            elseif m.taking and takeOver(m) then break end
            local running = m.host and not m.taking                   -- this game decides how the hunt goes

            -- keep the GPS line and marker on the target while you're hunting them
            if (m.stage == "search" or m.stage == "chase") and m.target and DoesEntityExist(m.target) and GetGameTimer() > (m.nextGps or 0) then
                m.nextGps = GetGameTimer() + 3000
                local tp = GetEntityCoords(m.target)
                gpsTo(tp.x, tp.y, tp.z)
                if m.markBlip and DoesBlipExist(m.markBlip) then SetBlipCoords(m.markBlip, tp.x, tp.y, tp.z) end
            end

            if m.stage == "travel" then
                if #(pos - vector3(m.hideout.x, m.hideout.y, m.hideout.z)) <= Config.SpawnDistance and not dead and GetGameTimer() > (m.nextClaim or 0) then
                    m.nextClaim = GetGameTimer() + 3000
                    if not Core.Callback.TriggerAwait('sb_bounties:claimSpawn') then
                        -- another rider brings them into the world
                    elseif Mission ~= m or m.stage ~= "travel" then
                        -- it ended, or another rider was faster, while we asked
                    elseif spawnPeds() then
                        if Mission ~= m then                              -- it ended while they came into the world
                            for _, p in ipairs({ m.target, table.unpack(m.gang) }) do if DoesEntityExist(p) then DeletePed(p) end end
                            break
                        end
                        m.stage, m.host = "search", true
                    elseif m.riders > 1 then
                        m.nextClaim = GetGameTimer() + 35000              -- let another rider try
                    else
                        failMission("The trail went cold")
                        break
                    end
                end
            elseif m.stage == "search" and running then
                if #(pos - vector3(m.search.x, m.search.y, m.search.z)) <= Config.SearchRadius and not m.saidSearch then
                    m.saidSearch = true
                    objective("Search the area for " .. m.poster.name .. ".")
                end
                if not DoesEntityExist(m.target) then
                    if m.riders > 1 then lose(m.poster.name .. " got away") end
                else
                    local d = #(pos - GetEntityCoords(m.target))
                    local seen = d <= Config.SpotDistance or m.seenByOther
                    if not seen and d <= 80.0 and IsPedShooting(ped) then seen = true end
                    if not seen and HasEntityBeenDamagedByEntity(m.target, ped, true, true) then seen = true end
                    for _, g in ipairs(m.gang) do
                        if not seen and DoesEntityExist(g) and HasEntityBeenDamagedByEntity(g, ped, true, true) then seen = true end
                    end
                    if seen then
                        m.stage = "chase"
                        m.targetBlip = Citizen.InvokeNative(0x23F74C2FDA6E7C61, BLIP_BOUNTY_TARGET, m.target)
                        setBlipName(m.targetBlip, m.poster.name)
                        removeBlip(m.areaBlip); m.areaBlip = nil
                        targetReacts()
                    end
                end
            elseif m.stage == "chase" and running then
                sleep = 250
                local t = m.target
                if not DoesEntityExist(t) then
                    if lose("The bounty got away") then break end
                elseif IsPedDeadOrDying(t, true) then
                    m.stage = "deliver"
                    m.dead = true
                    objective(m.poster.name .. " is dead. Bring the body to the " .. m.boardLabel .. " sheriff for $" .. m.poster.deadReward .. ".", 8000)
                    startHandInStage()
                elseif IsPedHogtied(t) == 1 or IsPedHogtied(t) == true then
                    m.stage = "deliver"
                    m.dead = false
                    objective("Take " .. m.poster.name .. " to the " .. m.boardLabel .. " sheriff. Put them on your horse.", 8000)
                    startHandInStage()
                else
                    -- surrender behaviour: hands up while you aim at them
                    if m.behaviour == "surrender" and not m.surrendered then
                        if m.aimedByOther or (#(pos - GetEntityCoords(t)) <= 20.0 and IsPlayerFreeAimingAtEntity(PlayerId(), t)) then
                            m.surrendered = true
                            ClearPedTasks(t, true, true)
                            SetBlockingOfNonTemporaryEvents(t, true)
                            TaskHandsUp(t, -1, ped, -1, 0)
                            objective(m.poster.name .. " surrendered. Hogtie them.")
                        elseif m.surrenderDeadline and GetGameTimer() > m.surrenderDeadline then
                            m.behaviour = "flee"
                            targetReacts()
                        end
                    end
                    -- escape check
                    if #(pos - GetEntityCoords(t)) > Config.EscapeDistance then
                        escapeTimer = escapeTimer + sleep
                        if escapeTimer >= Config.EscapeSeconds * 1000 then
                            escapeTimer = 0
                            if lose(m.poster.name .. " escaped") then break end
                        end
                    else
                        escapeTimer = 0
                    end
                end
            elseif m.stage == "deliver" and running then
                local t = m.target
                if not DoesEntityExist(t) then
                    if lose("You lost the bounty") then break end
                -- a live bounty that wriggles free runs again
                elseif not m.dead and not IsPedDeadOrDying(t, true) and not (IsPedHogtied(t) == 1 or IsPedHogtied(t) == true) and not IsEntityAttached(t) then
                    m.stage = "chase"
                    removeBlip(m.dropBlip); m.dropBlip = nil
                    clearGps()
                    m.behaviour = "flee"
                    targetReacts()
                elseif not m.dead and IsPedDeadOrDying(t, true) then
                    m.dead = true
                    objective(m.poster.name .. " died. The sheriff will only pay $" .. m.poster.deadReward .. " now.")
                end
            end
            -- hand in: any stage once the target exists and is hogtied, dead or loaded on a horse.
            -- Like story mode you just ride up to the sheriff: after a few seconds there the sheriff takes them.
            if Mission and m.stage ~= "travel" and not dead and nearSheriff(pos) then
                sleep = 0
                if isCaptured(m.target) then
                    UiPromptSetVisible(boardPrompt, false)
                    UiPromptSetVisible(handInPrompt, true)
                    UiPromptSetActiveGroupThisFrame(promptGroup, VarString(10, 'LITERAL_STRING', "Bounty: " .. m.poster.name), 0, 0, 0, 0)
                    m.inZoneSince = m.inZoneSince or GetGameTimer()
                    if not m.saidSheriff then
                        m.saidSheriff = true
                        objective("The sheriff is coming to collect " .. m.poster.name .. "...", 4000)
                    end
                    if UiPromptHasStandardModeCompleted(handInPrompt, 0) or GetGameTimer() - m.inZoneSince > 4000 then
                        if tryHandIn() then break end
                        m.inZoneSince = GetGameTimer() + 6000 -- wait before retrying
                    end
                else
                    m.inZoneSince = nil
                    if m.host and GetGameTimer() > (m.nextHint or 0) then
                        m.nextHint = GetGameTimer() + 8000
                        objective(m.poster.name .. " must be hogtied (or dead) before the sheriff takes them.")
                    end
                end
            elseif Mission then
                m.inZoneSince = nil
                m.saidSheriff = nil
            end
            -- the posse hears how it goes: at once when something changes, and again now and then
            if Mission == m and m.host and not m.taking and m.riders > 1 and m.stage ~= "travel" then
                local now = m.stage .. tostring(m.dead) .. tostring(m.surrendered) .. m.behaviour
                if now ~= m.told or GetGameTimer() > (m.tellAgain or 0) then
                    m.told, m.tellAgain = now, GetGameTimer() + 5000
                    TriggerServerEvent('sb_bounties:server:stage', m.stage, { dead = m.dead, surrendered = m.surrendered, behaviour = m.behaviour })
                end
            end
            Wait(sleep)
        end
    end)
end

-- the stage another rider's game reports
local function applyStage(d)
    local m = Mission
    m.targetNet, m.gangNet, m.riders = d.target or m.targetNet, d.gangNet or m.gangNet, d.riders or m.riders
    m.behaviour, m.surrendered = d.behaviour or m.behaviour, d.surrendered
    local was, wasDead = m.stage, m.dead
    m.stage, m.dead = d.stage, d.dead
    if was == m.stage then
        if m.dead and not wasDead and m.stage == "deliver" then objective(m.poster.name .. " died. The sheriff will only pay $" .. m.poster.deadReward .. " now.") end
        return
    end
    if m.stage == "search" then objective("The posse found the hideout. Search the area for " .. m.poster.name .. ".")
    elseif m.stage == "chase" then
        enemies()
        removeBlip(m.areaBlip); m.areaBlip = nil
        if m.dropBlip then removeBlip(m.dropBlip); m.dropBlip = nil; clearGps() end
        objective(m.behaviour == "fight" and (m.poster.name .. " is putting up a fight! Alive pays more.") or m.behaviour == "flee" and (m.poster.name .. " is running! Lasso them before they escape.") or "Aim at " .. m.poster.name .. " to make them surrender.")
    elseif m.stage == "deliver" then
        removeBlip(m.targetBlip); m.targetBlip = nil
        objective(m.dead and (m.poster.name .. " is dead. The posse brings the body to the " .. m.boardLabel .. " sheriff.") or (m.poster.name .. " is caught! The posse takes them to the " .. m.boardLabel .. " sheriff."), 8000)
        startHandInStage()
    end
end
RegisterNetEvent('sb_bounties:client:stage', function(d) if Mission and not Mission.host then applyStage(d) end end)
RegisterNetEvent('sb_bounties:client:host', function(d)
    local m = Mission
    if not m then return end
    if d.host and not m.host and d.stage ~= "travel" then
        applyStage(d)
        m.host, m.taking, m.hostSince, m.told = true, true, nil, nil
    elseif not d.host then
        m.host, m.taking = false, nil
        applyStage(d)
    end
end)
RegisterNetEvent('sb_bounties:client:seen', function()
    if not Mission or not Mission.host then return end
    if Mission.stage == "chase" then Mission.aimedByOther = true else Mission.seenByOther = true end
end)
RegisterNetEvent('sb_bounties:client:riders', function(n) if Mission then Mission.riders = n end end)
RegisterNetEvent('sb_bounties:client:where', function(x, y, z)
    local m = Mission
    if not m or m.host or (m.target and DoesEntityExist(m.target)) then return end
    if m.markBlip and DoesBlipExist(m.markBlip) then SetBlipCoords(m.markBlip, x, y, z) end
    if m.stage == "search" or m.stage == "chase" then gpsTo(x, y, z) end
end)
RegisterNetEvent('sb_bounties:client:paid', function(res)
    if not Mission then return end
    if res.amount > 0 then Core.NotifySimpleTop("Bounty Collected", ("%s - %s - your share: $%.2f"):format(res.name, res.alive and "Alive" or "Dead", res.amount) .. ((res.gold or 0) > 0 and (" + %.2f gold"):format(res.gold) or ""), 6000)
    else Core.NotifySimpleTop("Bounty Collected", res.name .. " was handed in. You were too far from the sheriff to be paid.", 6000) end
    cleanupMission(false)
end)

local startMission
RegisterNUICallback("accept", function(data, cb)
    cb("ok")
    if Mission then return tip("Finish or cancel your current bounty first (/bountycancel)") end
    local reply = Core.Callback.TriggerAwait('sb_bounties:accept', currentBoardKey, tonumber(data.id))
    closeBoard()
    if type(reply) ~= "table" or not reply.ok then return tip((type(reply) == "table" and reply.msg) or "Couldn't take that bounty") end
    startMission(reply.data)
end)
RegisterNetEvent('sb_bounties:client:join', function(d)
    if Mission then return end
    startMission(d)
    if d.stage ~= "travel" then Mission.stage = "travel"; applyStage(d) end
end)

function startMission(res)
    Mission = {
        poster = res.poster, board = res.board, boardLabel = res.boardLabel,
        hideout = res.hideout, search = res.search, behaviour = res.behaviour,
        gangSize = res.gang, model = res.model, seed = res.seed,
        stage = "travel", gang = {}, riders = res.riders or 1, host = false, targetNet = res.target, gangNet = res.gangNet,
    }
    Mission.areaBlip = Citizen.InvokeNative(0x45F13B7E0A15C880, BLIP_STYLE_AREA, res.search.x, res.search.y, res.search.z, Config.SearchRadius) -- BlipAddForRadius
    setBlipName(Mission.areaBlip, "Bounty: " .. res.poster.name)
    gpsTo(res.hideout.x, res.hideout.y, res.hideout.z)
    Mission.markBlip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, res.hideout.x, res.hideout.y, res.hideout.z) -- BlipAddForCoords
    SetBlipSprite(Mission.markBlip, joaat("blip_ambient_bounty_target"), true)
    setBlipName(Mission.markBlip, "Bounty: " .. res.poster.name)
    Core.NotifySimpleTop("Bounty Accepted", ("%s - Wanted for %s"):format(res.poster.name, res.poster.crime), 5000)
    objective(("Find %s. $%d alive, $%d dead. Search the marked area.%s"):format(res.poster.name, res.poster.reward, res.poster.deadReward, Mission.riders > 1 and " The posse shares the reward." or ""), 8000)
    missionLoop()
end

---------------------------------------------------------------------------
-- board proximity prompt
---------------------------------------------------------------------------
CreateThread(function()
    while not boardPrompt do Wait(100) end
    while true do
        local sleep = 750
        if not boardOpen and not (Mission and (Mission.stage == "deliver" or (Mission.stage == "chase" and isCaptured(Mission.target)))) then
            local pos = GetEntityCoords(PlayerPedId())
            local key, d = nearestBoard(pos, Config.BoardDistance + 1.5)
            if key then
                sleep = 0
                UiPromptSetVisible(handInPrompt, false)
                UiPromptSetVisible(boardPrompt, true)
                UiPromptSetActiveGroupThisFrame(promptGroup, VarString(10, 'LITERAL_STRING', Config.Boards[key].label .. " Bounty Board"), 0, 0, 0, 0)
                if UiPromptHasStandardModeCompleted(boardPrompt, 0) then
                    openBoard(key)
                    Wait(500)
                end
            end
        end
        Wait(sleep)
    end
end)

RegisterNetEvent('sb_bounties:client:boardsRefreshed', function()
    if boardOpen then closeBoard() end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    closeBoard()
    cleanupMission(true)
    for _, b in ipairs(BoardBlips) do removeBlip(b) end
    if boardPrompt then UiPromptDelete(boardPrompt) end
    if handInPrompt then UiPromptDelete(handInPrompt) end
end)

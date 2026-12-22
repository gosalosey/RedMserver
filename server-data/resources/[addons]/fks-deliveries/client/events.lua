---------------------------------------------------------------------------
-- Random events on the client: the server picks them, this file plays them out and reports.
--   ambush     networked bandits ahead of the wagon; clear them or escape
--   breakdown  the wagon stops working until it is repaired (hold E next to it)
--   help       someone on the roadside asks for help (hold E next to them) or is ignored
--   suspicious an offer to carry something shady: more pay, more ambushes, the law is warned
--   leak       boats: cargo spoils until the leak is fixed
-- Peds are registered on the server, which deletes them when the event or the delivery ends.
---------------------------------------------------------------------------
Events = {}

local ev                 -- { kind, token, data, peds = {}, ... }
local BANDITS = joaat('FKS_DELIV_BANDITS')
local PLAYER = joaat('PLAYER')
AddRelationshipGroup('FKS_DELIV_BANDITS')

local group = Prompts.Group()
local repairPrompt = Prompts.Make(group, Config.Keys.work, _L('work_repair'), Config.HoldTime)
local helpPrompt = Prompts.Make(group, Config.Keys.work, _L('work_help'), Config.HoldTime)

local function Alive(e) return ev ~= nil and ev == e end

local function Report(e, outcome)
    if not Alive(e) or e.reported then return end
    e.reported = true
    local ok = Server('eventResult', e.token, outcome)
    if not ok then e.reported = false end
end

local function NewPed(model, pos, heading)
    local hash = LoadModel(model)
    if not hash then return nil end
    local ped = CreatePed(hash, pos.x, pos.y, pos.z, heading or 0.0, true, true, false, false)
    local t = GetGameTimer() + 1500
    while not DoesEntityExist(ped) and GetGameTimer() < t do Wait(10) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(ped) then return nil end
    SetEntityAsMissionEntity(ped, true, true)
    PedOutfit(ped)
    return ped
end

-- a point `ahead` metres in front of the vehicle, `side` metres to its right, on the ground
local function Ahead(veh, ahead, side)
    local p = GetOffsetFromEntityInWorldCoords(veh, side or 0.0, ahead, 0.0)
    return GroundAt(p.x, p.y, p.z)
end

---------------------------------------------------------------------------
-- Kinds
---------------------------------------------------------------------------
local Run = {}

function Run.ambush(e)
    local d = e.data
    local veh = Mission.Veh()
    if not veh then return Report(e, 'robbed') end
    e.origin = GetEntityCoords(veh)
    SetRelationshipBetweenGroups(5, BANDITS, PLAYER)
    SetRelationshipBetweenGroups(5, PLAYER, BANDITS)
    local me = PlayerPedId()
    local nets = {}
    for i = 1, d.count do
        local pos = Ahead(veh, d.distance + math.random(-6, 6), (i % 2 == 0 and 1 or -1) * math.random(4, 10))
        local ped = NewPed(d.models[math.random(#d.models)], pos, GetEntityHeading(veh) + 180.0)
        if ped then
            SetPedRelationshipGroupHash(ped, BANDITS)
            SetPedAccuracy(ped, d.accuracy or 30)
            SetPedCombatAttributes(ped, 46, true)
            SetPedFleeAttributes(ped, 0, false)
            local weapon = joaat(d.weapons[math.random(#d.weapons)])
            GiveWeaponToPed(ped, weapon, 200, false, true)
            SetCurrentPedWeapon(ped, weapon, true)
            TaskCombatPed(ped, me, 0, 16)
            e.peds[#e.peds + 1] = ped
            nets[#nets + 1] = NetIdOf(ped)
        end
    end
    TriggerServerEvent('fks-deliveries:eventEntities', e.token, nets)
    Notify(_L('ambush_start'), 'warning', 8000)

    while Alive(e) and not e.reported do
        Wait(500)
        local dead = true
        for _, ped in ipairs(e.peds) do
            if DoesEntityExist(ped) and not IsEntityDead(ped) then dead = false break end
        end
        local v = Mission.Veh()
        if #e.peds > 0 and dead then
            Report(e, 'cleared')
        elseif v and #(GetEntityCoords(v) - e.origin) >= d.escape then
            Report(e, 'escaped')
        elseif IsEntityDead(PlayerPedId()) then
            Report(e, 'robbed')
        end
    end
end

local function RepairLoop(e, allowInVehicle)
    while Alive(e) do
        local sleep = 500
        local veh = Mission.Veh()
        local ped = PlayerPedId()
        if veh then
            local d = #(GetEntityCoords(ped) - GetEntityCoords(veh))
            local can = d <= (allowInVehicle and 8.0 or 4.0) and (allowInVehicle or not IsPedInAnyVehicle(ped, false))
                and not IsEntityDead(ped) and not Bridge.ProgressActive()
            if d < 30.0 then sleep = 0 end
            Prompts.Show(repairPrompt, can)
            if can then
                Prompts.Active(group, _L('hud_' .. e.kind))
                if Prompts.Done(repairPrompt, true) then
                    Prompts.Show(repairPrompt, false)
                    Mission.Work('repair')
                    Wait(300)
                end
            end
        end
        Wait(sleep)
    end
    Prompts.Show(repairPrompt, false)
end

function Run.breakdown(e)
    local veh = Mission.Veh()
    local m = Mission.Current()
    e.wheel = Vehicle.Broken(veh, true, m and m.owned)
    e.broken = veh
    Notify(_L('breakdown_start'), 'warning', 8000)
    RepairLoop(e, false)
end

function Run.leak(e)
    Notify(_L('leak_start'), 'warning', 8000)
    RepairLoop(e, true)
end

function Run.help(e)
    local d = e.data
    local veh = Mission.Veh()
    if not veh then return end
    local pos = Ahead(veh, d.distance, 7.0)
    local ped = NewPed(d.model, pos, GetEntityHeading(veh) + 90.0)
    if not ped then return end
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    if d.scenario then TaskStartScenarioInPlace(ped, joaat(d.scenario), -1, true, false, false, false) end
    e.peds[#e.peds + 1] = ped
    e.blip = Blips.Entity(ped, Config.Markers.destinationSprite, _L('hud_help'))
    TriggerServerEvent('fks-deliveries:eventEntities', e.token, { NetIdOf(ped) })
    Notify(_L('help_start'), 'inform', 8000)

    local seen = false
    while Alive(e) do
        local sleep = 500
        local me = PlayerPedId()
        local dist = #(GetEntityCoords(me) - GetEntityCoords(ped))
        if dist < 25.0 then seen = true sleep = 0 end
        local can = dist <= 2.5 and not IsPedInAnyVehicle(me, false) and not IsEntityDead(me) and not Bridge.ProgressActive()
        Prompts.Show(helpPrompt, can)
        if can then
            Prompts.Active(group, _L('hud_help'))
            if Prompts.Done(helpPrompt, true) then
                Prompts.Show(helpPrompt, false)
                Mission.Work('help')
                Wait(300)
            end
        end
        -- drove past (or never stopped): ignored
        if dist > 150.0 and (seen or GetGameTimer() - e.started > 60000) then Report(e, 'ignored') end
        Wait(sleep)
    end
    Prompts.Show(helpPrompt, false)
end

function Run.suspicious(e)
    local sure = UI.Confirm({
        title = _L('suspicious_title'),
        text = _L('suspicious_text', math.floor(((e.data.mult or 1) - 1) * 100 + 0.5)),
        ok = _L('accept'), cancel = _L('decline'),
    })
    Report(e, sure and 'accepted' or 'declined')
end

---------------------------------------------------------------------------
-- Start / end
---------------------------------------------------------------------------
local function Finish(e, outcome)
    Prompts.Show(repairPrompt, false)
    Prompts.Show(helpPrompt, false)
    if e.broken then
        -- a wagon that lost a wheel does not drive again: the repair brings a new one
        if e.wheel and outcome == 'repaired' then
            local veh = e.broken
            CreateThread(function() Vehicle.Replace(veh) end)
        else
            Vehicle.Broken(e.broken, false)
        end
    end
    Blips.Remove(e.blip)
    -- peds are deleted by the server a moment later; living bandits stop chasing now
    for _, ped in ipairs(e.peds) do
        if DoesEntityExist(ped) and not IsEntityDead(ped) then ClearPedTasks(ped) TaskWanderStandard(ped, 10.0, 10) end
    end
    SetRelationshipBetweenGroups(3, BANDITS, PLAYER)
    SetRelationshipBetweenGroups(3, PLAYER, BANDITS)
end

function Events.Clear(outcome)
    if not ev then return end
    local e = ev
    ev = nil
    Finish(e, outcome)
end

RegisterNetEvent('fks-deliveries:client:event', function(d)
    Events.Clear()
    local e = { kind = d.kind, token = d.token, data = d, peds = {}, started = GetGameTimer() }
    ev = e
    if Run[d.kind] then CreateThread(function() Run[d.kind](e) end) end
end)

RegisterNetEvent('fks-deliveries:client:eventEnd', function(tok, outcome)
    if ev and ev.token == tok then Events.Clear(outcome) end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() or not ev then return end
    for _, ped in ipairs(ev.peds) do if DoesEntityExist(ped) then DeleteEntity(ped) end end
    Blips.Remove(ev.blip)
end)

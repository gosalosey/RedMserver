---------------------------------------------------------------------------
-- The player's delivery on the client: objective, blip / GPS / marker, load and unload prompts, HUD
-- (fks-core Tracker + Sheet) and the chained offer. Everything it does goes through the server.
-- No loop runs without a delivery; with one it waits 500 ms unless the player is near the objective.
---------------------------------------------------------------------------
Mission = {}

local MC = Config.Missions
local cur                -- payload from the server + deadline (game timer)
local token              -- changes on every start / end: old loops stop
local destBlip
local lastObjective
local heldNet            -- vehicle kept after the delivery (blip only)
local routeOn            -- the player got on the vehicle: destination blip + GPS route are shown
local arrived            -- vehicle at the stop: route cleared, blip on the spot where to unload

local group = Prompts.Group()
local workPrompt = Prompts.Make(group, Config.Keys.work, _L('work_load'), Config.HoldTime)

local WORK_ANIM = { dict = 'mech_inventory@crafting@fallbacks', clip = 'full_craft_and_stow', flag = 17 }
-- loading: standing, working with the hands (camp food prep, upper body only)
local LOAD_ANIM = { dict = 'amb_camp@prop_camp_foodprep@working@veg_drop@male_b@base', clip = 'base', flag = 17 }

function Mission.Current() return cur end

function Mission.Veh() return cur and EntityFromNet(cur.netId) end

local function Left()
    return cur and math.max(0, (cur.deadline - GetGameTimer()) / 1000) or 0
end

-- where the player has to go now: coords, radius, label
local function Target()
    if not cur then return nil end
    if cur.stage == 'load' and cur.loadPier then
        return cur.loadPier, MC.pierRadius, _L('loading_point')
    elseif cur.stage == 'load' and cur.loadPoint then
        return cur.loadPoint, MC.loadRadius, _L('loading_point')
    elseif cur.stage == 'transit' then
        local s = cur.stops[cur.stop]
        if not s then return nil end
        return FD.Point(s.loc, cur.transport), FD.PointRadius(s.loc, cur.transport), FD.LocationLabel(s.loc)
    end
    return nil
end

-- boats: spot on the pier where the player stands to load / unload (nil = next to the boat)
local function Pier()
    if not cur or cur.transport ~= 'boat' then return nil end
    if cur.stage == 'load' then return cur.loadPier end
    local s = cur.stops[cur.stop]
    local l = s and Config.Locations[s.loc]
    return l and l.pier
end

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------
local function Tone(v) return v >= 80 and 'good' or (v >= 50 and 'warn' or 'bad') end

local function ObjectiveText()
    if not cur then return '' end
    if cur.stage == 'spawn' then return _L('obj_spawn') end
    if cur.stage == 'load' then return _L('obj_load') end
    local s = cur.stops[cur.stop]
    if not s then return '' end
    return _L('obj_deliver', s.qty, cur.cargoLabel, FD.LocationLabel(s.loc))
end

local EVENT_TEXT = { ambush = 'hud_ambush', breakdown = 'hud_breakdown', help = 'hud_help', suspicious = 'hud_suspicious', leak = 'hud_leak' }

function Mission.Hud()
    if not cur then return end
    local integrity = math.floor(cur.integrity or 100)
    if Config.Hud.tracker then
        local label = cur.label
        local s = cur.stage == 'transit' and cur.stops[cur.stop]
        if s then label = ('%s · %s (%d/%d)'):format(cur.label, FD.LocationLabel(s.loc), cur.stop, #cur.stops) end
        UI.Tracker({ label = label, seconds = Left(), bar = { value = integrity / 100, label = _L('integrity'), tone = Tone(integrity) } })
    end
    if Config.Hud.sheet then
        local facts = {}
        for i, st in ipairs(cur.stops) do
            facts[#facts + 1] = {
                icon = st.done and 'take' or 'box',
                text = ('%s · %d %s'):format(FD.LocationLabel(st.loc), st.qty, _L('units')),
                tone = st.done and 'good' or (cur.stage == 'transit' and i == cur.stop and 'gold' or nil),
            }
        end
        local body = {
            { type = 'text', style = 'desc', text = ObjectiveText() },
            { type = 'kv', cols = 2, items = {
                { label = _L('cargo'), value = cur.cargoLabel },
                { label = _L('remaining'), value = ('%d / %d'):format(cur.remaining or cur.qty, cur.qty) },
                { label = _L('integrity'), value = integrity .. '%', tone = integrity >= 80 and 'good' or (integrity < 50 and 'bad' or nil) },
                { label = _L('vehicle'), value = cur.vehicleLabel },
            } },
            { type = 'section', label = _L('stops') },
            { type = 'facts', items = facts },
        }
        if cur.event and EVENT_TEXT[cur.event.kind] then
            body[#body + 1] = { type = 'badges', items = { { text = _L(EVENT_TEXT[cur.event.kind]), tone = 'bad' } } }
        end
        UI.Sheet('delivery', { eyebrow = _L('title'), title = cur.label, body = body, position = Config.Hud.sheetPosition })
    end
end

local function HideHud()
    UI.Tracker(false)
    UI.Sheet('delivery', false)
end

---------------------------------------------------------------------------
-- Objective: blip, GPS route, notice
---------------------------------------------------------------------------
-- destination blip (nil = none) and, with route = true, the GPS route to it
local function SetDest(c, label, route)
    Blips.Remove(destBlip)
    destBlip = c and Blips.Point(c, Config.Markers.destinationSprite, label, Config.Markers.blipScale) or nil
    Route(route and c or nil)
end

-- Same flow as a supply run: load next to the vehicle (its own blip shows where), then the destination and its
-- route appear once the player gets on the vehicle, and on arrival the route goes and the blip marks where to unload.
local function Objective()
    routeOn, arrived = false, false
    -- loading on a pier: blip on the pier spot; otherwise the vehicle blip is enough
    SetDest(cur and cur.stage == 'load' and cur.loadPier or nil, _L('loading_point'), false)
    local text = ObjectiveText()
    if text ~= '' and text ~= lastObjective then
        lastObjective = text
        Notify(text, 'inform')
        local veh = Mission.Veh()
        if cur.stage == 'transit' and veh and GetVehiclePedIsIn(PlayerPedId(), false) ~= veh then
            Notify(_L('obj_board', cur.vehicleLabel), 'inform')
        end
    end
    local veh = Mission.Veh()
    if veh then Vehicle.Blip(veh, cur.vehicleLabel, cur.transport) end
    Mission.Hud()
end

---------------------------------------------------------------------------
-- Work (load / unload): server begin -> progress bar -> server finish
---------------------------------------------------------------------------
function Mission.Work(kind)
    local ok, sec = Server('workBegin', kind)
    if not ok then
        if sec then Notify(sec, 'error') end
        return false
    end
    local done = Bridge.Progress({
        duration = sec * 1000, label = _L('work_' .. kind), canCancel = true,
        disable = { move = true, sprint = true, combat = true, mount = true, car = true },
        anim = kind == 'load' and LOAD_ANIM or WORK_ANIM,
    })
    if not done then
        Server('workCancel')
        return false
    end
    local fine, err = Server('workFinish', kind)
    if not fine and err then Notify(err, 'error') end
    return fine
end

---------------------------------------------------------------------------
-- Loop while there is a delivery
---------------------------------------------------------------------------
local function Loop(my)
    local spawnAsked = false
    local hudAt = 0
    while token == my and cur do
        local sleep = 500
        if cur.stage == 'spawn' then
            if not spawnAsked and cur.spawn then
                spawnAsked = true
                Vehicle.Spawn(cur.spawn)
            end
        else
            local target, radius, label = Target()
            local pier = Pier()
            local ped = PlayerPedId()
            local me = GetEntityCoords(ped)
            local veh = Mission.Veh()
            if cur.stage == 'transit' and veh and target then
                -- on the vehicle: destination blip + GPS route
                if not routeOn and GetVehiclePedIsIn(ped, false) == veh then
                    routeOn = true
                    SetDest(target, label, true)
                end
                -- vehicle at the stop: route off, blip where to unload (the pier for boats that have one)
                if routeOn and not arrived and #(GetEntityCoords(veh) - target) <= radius + 2.0 then
                    arrived = true
                    SetDest(pier or target, _L('deliver_here'), false)
                    Notify(pier and _L('go_pier') or _L('arrived_unload'), 'inform')
                end
            end
            local spot = pier or target
            if spot and #(me - spot) < Config.Markers.drawDistance then
                sleep = 0
                if Config.Markers.enabled then DrawZone(target, radius) end
                local kind = cur.stage == 'load' and 'load' or 'unload'
                local can = veh and not IsPedInAnyVehicle(ped, false) and not IsEntityDead(ped) and not Bridge.ProgressActive()
                if can then
                    local vpos = GetEntityCoords(veh)
                    if pier then
                        local moored = cur.stage == 'load' and #(vpos - pier) <= MC.pierBoatDistance
                            or cur.stage ~= 'load' and #(vpos - target) <= radius + 2.0
                        can = #(me - pier) <= MC.pierRadius and moored
                    else
                        can = #(me - vpos) <= MC.workDistance and #(vpos - target) <= radius + 2.0
                    end
                end
                Prompts.Show(workPrompt, can == true)
                if can then
                    Prompts.Text(workPrompt, _L('work_' .. kind))
                    Prompts.Active(group, cur.label)
                    if Prompts.Done(workPrompt, true) then
                        Prompts.Show(workPrompt, false)
                        Mission.Work(kind)
                        Wait(300)
                    end
                end
            else
                Prompts.Show(workPrompt, false)
            end
        end
        -- re-sync the tracker clock now and then (it counts on its own in the NUI)
        if GetGameTimer() > hudAt then
            hudAt = GetGameTimer() + 30000
            Mission.Hud()
        end
        Wait(sleep)
    end
    Prompts.Show(workPrompt, false)
end

-- where the on-screen checkpoint points now: the vehicle (to load / to get back on), the stop while driving to
-- it, then the spot where to unload (the pier for boats that have one)
local function CheckpointSpot()
    local veh = Mission.Veh()
    if cur.stage == 'load' then
        if cur.loadPier then return cur.loadPier end
        return veh and GetEntityCoords(veh)
    elseif cur.stage == 'transit' then
        local target = Target()
        if not routeOn then return veh and GetEntityCoords(veh) end
        if arrived then return Pier() or target end
        return target
    end
    return nil
end

local function CheckpointLoop(my)
    while token == my and cur do
        local sleep = 500
        if Config.Checkpoint.enabled and not Bridge.ProgressActive() then
            local spot = CheckpointSpot()
            if spot then
                local me = GetEntityCoords(PlayerPedId())
                -- right on top of it: the prompt takes over
                if #(me - spot) > Config.Checkpoint.hideWithin then
                    sleep = 0
                    Checkpoint(spot, me)
                end
            end
        end
        Wait(sleep)
    end
end

local function Cleanup()
    token = nil
    cur = nil
    lastObjective = nil
    Blips.Remove(destBlip)
    destBlip = nil
    Route(nil)
    HideHud()
    Prompts.Show(workPrompt, false)
    Events.Clear()
end

---------------------------------------------------------------------------
-- Server -> client
---------------------------------------------------------------------------
RegisterNetEvent('fks-deliveries:client:mission', function(data)
    local same = cur and cur.id == data.id
    cur = data
    cur.deadline = GetGameTimer() + (data.seconds or 0) * 1000
    heldNet = nil
    Objective()
    if not same then
        token = {}
        local my = token
        CreateThread(function() Loop(my) end)
        CreateThread(function() CheckpointLoop(my) end)
    end
end)

RegisterNetEvent('fks-deliveries:client:update', function(f)
    if not cur then return end
    local stageChanged = (f.stage and f.stage ~= cur.stage) or (f.stop and f.stop ~= cur.stop)
    for k, v in pairs(f) do cur[k] = v end
    if f.event == nil then cur.event = nil end
    if f.seconds then cur.deadline = GetGameTimer() + f.seconds * 1000 end
    -- netId = answer to a wagon swap after a repair (blip and route move to the new wagon)
    if f.netId then Vehicle.Swapped(f.netId) end
    if stageChanged or f.netId then Objective() else Mission.Hud() end
end)

RegisterNetEvent('fks-deliveries:client:end', function(r)
    local net, transport = cur and cur.netId, cur and cur.transport
    Cleanup()
    Vehicle.ClearBlip()
    if r.ok and r.held and net then
        heldNet = net
        local veh = EntityFromNet(net)
        if veh then Vehicle.Blip(veh, _L('vehicle_to_return'), transport) end
        Notify(_L('return_hint', r.returnMinutes or 30), 'inform', 10000)
    end
end)

RegisterNetEvent('fks-deliveries:client:held', function()
    heldNet = nil
    if not cur then Vehicle.ClearBlip() end
end)

-- chained offer after a delivery
RegisterNetEvent('fks-deliveries:client:offer', function(o)
    CreateThread(function()
        Wait(1500)
        local c = o.contract
        local stops = {}
        for _, s in ipairs(c.stops) do stops[#stops + 1] = ('%s (%d)'):format(s.label, s.qty) end
        local text = _L('offer_text', c.qty, c.cargoLabel, c.origin, table.concat(stops, ', '), FD.Km(c.distance), FD.Money(c.reward),
            math.floor((c.chainBonus or 0) * 100 + 0.5))
        local yes = UI.Confirm({ title = _L('offer_title'), text = text, note = _L('offer_note', o.seconds), ok = _L('accept'), cancel = _L('decline') })
        local ok, err = Server('offerAnswer', o.token, yes == true)
        if yes and not ok and err then Notify(err, 'error') end
    end)
end)

---------------------------------------------------------------------------
-- Restarts: ask the server for the current delivery; fks-core back = HUD again
---------------------------------------------------------------------------
Bridge.OnLoaded(function() Server('sync') end)

AddEventHandler('onClientResourceStart', function(res)
    if res == 'fks-core' and cur then
        SetTimeout(1500, Mission.Hud)
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    Route(nil)
    Blips.Remove(destBlip)
    Vehicle.ClearBlip()
end)

-- the player gives up (company menu or /deliveries_abandon)
function Mission.Abandon()
    if not cur then return false end
    local sure = UI.Confirm({ title = _L('abandon_title'), text = _L('abandon_text'), danger = true })
    if not sure then return false end
    local ok, err = Server('abandon')
    if not ok and err then Notify(err, 'error') end
    return ok
end

RegisterCommand('deliveries_abandon', function() CreateThread(Mission.Abandon) end, false)

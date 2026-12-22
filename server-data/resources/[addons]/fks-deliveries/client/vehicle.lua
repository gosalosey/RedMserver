---------------------------------------------------------------------------
-- Mission vehicle on the client: creating the company wagon / boat, finding the player's fks-stables wagon,
-- the vehicle blip. The server checks every vehicle it is told about (model, position, owner) and deletes it.
---------------------------------------------------------------------------
Vehicle = {}

local blip

-- nearest road next to a point (wagons) - the same native fks-stables uses
local function RoadPoint(near)
    local found, node, heading = GetClosestVehicleNodeWithHeading(near.x, near.y, near.z, 1, 3.0, 0)
    if found and #(node - vector3(near.x, near.y, near.z)) < 90.0 then
        return vector4(node.x, node.y, node.z, heading)
    end
    return nil
end

-- spawn = { model, boat, coords = vector4 | nil, near = vector4 }
function Vehicle.Spawn(spawn)
    local hash = LoadModel(spawn.model)
    if not hash then
        print(('^1[fks-deliveries] invalid vehicle model %s^0'):format(tostring(spawn.model)))
        return Notify(_L('spawn_failed'), 'error')
    end
    local at = spawn.coords
    if not at and not spawn.boat then at = RoadPoint(spawn.near) end
    if not at then
        SetModelAsNoLongerNeeded(hash)
        return Notify(_L('spawn_no_road'), 'error')
    end

    RequestCollisionAtCoord(at.x, at.y, at.z)
    local veh = CreateVehicle(hash, at.x, at.y, at.z, at.w or 0.0, true, true, false, false)
    local t = GetGameTimer() + 3000
    while not DoesEntityExist(veh) and GetGameTimer() < t do Wait(10) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(veh) then return Notify(_L('spawn_failed'), 'error') end

    SetEntityAsMissionEntity(veh, true, true)
    if not spawn.boat then SetVehicleOnGroundProperly(veh) end
    local netId = NetIdOf(veh)
    TriggerServerEvent('fks-deliveries:vehicleSpawned', netId)
end

-- netId of the player's fks-stables wagon (nil when it is not out)
function Vehicle.OwnedNetId()
    if GetResourceState('sb_stables') ~= 'started' then return nil end
    local ok, veh = pcall(function() return exports.sb_stables:GetWagon() end)
    if not ok or not veh or veh == 0 or not DoesEntityExist(veh) then return nil end
    if not NetworkGetEntityIsNetworked(veh) then return nil end
    return NetworkGetNetworkIdFromEntity(veh)
end

-- transport = 'wagon' | 'boat' (each has its own sprite)
function Vehicle.Blip(entity, label, transport)
    Vehicle.ClearBlip()
    local sprite = transport == 'boat' and Config.Markers.boatSprite or Config.Markers.vehicleSprite
    if entity and sprite and sprite ~= '' then blip = Blips.Entity(entity, sprite, label) end
end

function Vehicle.ClearBlip()
    Blips.Remove(blip)
    blip = nil
end

---------------------------------------------------------------------------
-- Boats: RDR2 sinks boats in its "sink zones" (and RedM boats sometimes sink on their own). While the player
-- has a mission boat it is kept invincible and, while sailing it, the ped reset flag 364 stops the sink zones.
-- Same natives as the public fix github.com/7emper/Redm-Swimming. Every frame only while on the boat.
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local sleep = 1000
        local m = Mission.Current()
        if Config.Boats.noSink and m and m.transport == 'boat' then
            local boat = Mission.Veh()
            if boat then
                SetEntityInvincible(boat, true)
                local ped = PlayerPedId()
                if GetVehiclePedIsIn(ped, false) == boat then
                    sleep = 0
                    Citizen.InvokeNative(0xC1E8A365BF3B29F2, ped, 364, true)   -- SetPedResetFlag: no sink zones
                end
            end
        end
        Wait(sleep)
    end
end)

-- wagon breakdown: one wheel comes off (the same native R* scripts use on draft vehicles). Tries the wheels in a
-- random order until one is really gone; false when the model has no wheel that can break.
local function BreakWheel(entity)
    Citizen.InvokeNative(0x839137C40275FB77, entity, true)                         -- SetVehicleWheelsCanBreak
    local order = { 0, 1, 2, 3 }
    for i = #order, 2, -1 do
        local j = math.random(i)
        order[i], order[j] = order[j], order[i]
    end
    for _, wheel in ipairs(order) do
        Citizen.InvokeNative(0xC372B6A88F6E4AD8, entity, wheel, 100.0)            -- _BreakOffDraftWheel
        if Citizen.InvokeNative(0xCB2CA620C48BC875, entity, wheel) then return true end  -- _IsVehicleWheelDestroyed
    end
    return false
end

local function Control(entity)
    local t = GetGameTimer() + 1000
    NetworkRequestControlOfEntity(entity)
    while not NetworkHasControlOfEntity(entity) and GetGameTimer() < t do
        NetworkRequestControlOfEntity(entity)
        Wait(10)
    end
end

-- the vehicle is out of order (breakdown) or works again. Breaking takes a wheel off (Config.Events.breakdown
-- .breakWheel, never on the player's own wagon); returns true when a wheel came off. A wagon without a wheel
-- does not drive again, so the repair swaps it for a new one (Vehicle.Replace).
function Vehicle.Broken(entity, on, owned)
    if not entity or not DoesEntityExist(entity) then return false end
    Control(entity)
    local wheel = false
    if on and Config.Events.breakdown.breakWheel and not owned then wheel = BreakWheel(entity) end
    if not on then Citizen.InvokeNative(0x79811282A9D1AE56, entity) end                -- SetVehicleFixed
    SetVehicleUndriveable(entity, on)
    return wheel
end

-- the draft animals and the vehicle itself shown / hidden (the old wagon while the new one takes its place)
local function Show(entity, on)
    for harness = 0, 5 do
        local horse = Citizen.InvokeNative(0xA8BA0BAE0173457B, entity, harness)        -- _GetPedInDraftHarness
        if horse and horse ~= 0 and DoesEntityExist(horse) then SetEntityVisible(horse, on) end
    end
    SetEntityVisible(entity, on)
    SetEntityCollision(entity, on, on)
    FreezeEntityPosition(entity, not on)
end

local swap   -- { old, new } while the server checks the new wagon

-- after a repaired breakdown: a new wagon of the same model where the broken one stands. The server checks it
-- (vehicleReplaced), moves the mission to it and deletes the old one; the answer comes in Vehicle.Swapped.
function Vehicle.Replace(old)
    if not old or not DoesEntityExist(old) then return end
    Control(old)
    local model, at, heading = GetEntityModel(old), GetEntityCoords(old), GetEntityHeading(old)
    local hash = LoadModel(model)
    if not hash then return Vehicle.Broken(old, false) end
    Show(old, false)
    local veh = CreateVehicle(hash, at.x, at.y, at.z, heading, true, true, false, false)
    local t = GetGameTimer() + 3000
    while not DoesEntityExist(veh) and GetGameTimer() < t do Wait(10) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(veh) then
        Show(old, true)
        return Vehicle.Broken(old, false)
    end
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleOnGroundProperly(veh)
    swap = { old = old, new = veh }
    TriggerServerEvent('fks-deliveries:vehicleReplaced', NetIdOf(veh))
    -- no answer: back to the old wagon, fixed in place
    local mine = swap
    SetTimeout(10000, function() if swap == mine then Vehicle.Swapped(nil) end end)
end

-- the server answered with the mission vehicle (new netId = swap accepted)
function Vehicle.Swapped(netId)
    local s = swap
    if not s then return end
    swap = nil
    if netId and EntityFromNet(netId) == s.new then return end
    if DoesEntityExist(s.new) then DeleteEntity(s.new) end
    if DoesEntityExist(s.old) then
        Show(s.old, true)
        Vehicle.Broken(s.old, false)
    end
end

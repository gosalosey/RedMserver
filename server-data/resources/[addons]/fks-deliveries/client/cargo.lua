---------------------------------------------------------------------------
-- Cargo sensor: only the client has the physics, so it reports hard hits and rollovers of the mission vehicle.
-- The server decides what each report costs (cooldown, per-minute budget, fragility) and ignores the rest.
-- Runs only during the `transit` stage: 100 ms while the player drives the vehicle, 1 s otherwise.
---------------------------------------------------------------------------
local I = Config.Integrity

CreateThread(function()
    local lastSpeed, lastHit, overSince, reportedRoll = 0.0, 0, nil, 0
    while true do
        local m = Mission.Current()
        local sleep = 1000
        if m and m.stage == 'transit' then
            local veh = Mission.Veh()
            local ped = PlayerPedId()
            if veh and GetVehiclePedIsIn(ped, false) == veh then
                sleep = 100
                local now = GetGameTimer()
                local speed = GetEntitySpeed(veh)
                local drop = lastSpeed - speed
                -- a hit = big speed loss in one step while touching something
                if drop >= I.minImpact and HasEntityCollidedWithAnything(veh) and now - lastHit > I.hitCooldown * 1000 then
                    lastHit = now
                    TriggerServerEvent('fks-deliveries:impact', 'hit', drop)
                end
                lastSpeed = speed

                -- rollover (wagons): on its side for more than a second
                if m.transport == 'wagon' then
                    local rot = GetEntityRotation(veh, 2)
                    if math.abs(rot.y) > 70.0 or math.abs(rot.x) > 70.0 then
                        overSince = overSince or now
                        if now - overSince > 1200 and now - reportedRoll > 10000 then
                            reportedRoll = now
                            TriggerServerEvent('fks-deliveries:impact', 'rollover')
                        end
                    else
                        overSince = nil
                    end
                end
            else
                lastSpeed = 0.0
                overSince = nil
            end
        else
            lastSpeed = 0.0
        end
        Wait(sleep)
    end
end)

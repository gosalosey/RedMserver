-- Saloon pastimes: what is beside you, the message, the G key, and the helpers both games use.
local busy, offer, shown = false, nil, nil

function Yes(v) return v == true or v == 1 end
function Ui(t) SendNUIMessage(t) end
function Tip(m) TriggerEvent('vorp:TipRight', m, 3500) end
function Say(m) if Config.Debug then print('[sb_parlour] ' .. m) end end
function FaceTo(a, b) return math.deg(math.atan(-(b.x - a.x), b.y - a.y)) % 360.0 end
function Load(ask, loaded, what)
    ask(what)
    local till = GetGameTimer() + 5000
    while not Yes(loaded(what)) do if GetGameTimer() > till then return false end Wait(10) end
    return true
end
function Near(at, reach, models)                          -- the nearest object of any of these models
    local best, far
    for _, m in ipairs(models) do
        local o = GetClosestObjectOfType(at.x, at.y, at.z, reach, joaat(m), false, false, false)
        if o and o ~= 0 then
            local d = #(at - GetEntityCoords(o))
            if not far or d < far then best, far = o, d end
        end
    end
    return best
end
function Sitting(seat)                                    -- who is on this seat, apart from you
    for _, p in ipairs(GetGamePool('CPed')) do
        if p ~= PlayerPedId() and not Yes(IsEntityDead(p)) then
            local c = GetEntityCoords(p)
            if (c.x - seat.x) ^ 2 + (c.y - seat.y) ^ 2 < .45 ^ 2 and math.abs(c.z - seat.z) < 1.3 then return p end
        end
    end
end
function HoldControls()                                   -- keys belong to the game you play; looking round and talking stay
    DisableAllControlActions(0)
    EnableControlAction(0, 0xA987235F, true)              -- look left and right
    EnableControlAction(0, 0xD2047988, true)              -- look up and down
    EnableControlAction(0, 0x4BC9DABB, true)              -- push to talk
end
function StandUp(from)
    local me = PlayerPedId()
    if not Yes(IsEntityDead(me)) then
        ClearPedTasksImmediately(me)
        SetEntityCoordsNoOffset(me, from.x, from.y, from.z, false, false, false)
    end
    FreezeEntityPosition(me, false)
    SetAudioFlag('OpenWorldMusicDisabled', false)
    if not Yes(IsScreenFadedIn()) then DoScreenFadeIn(300) end
    if Yes(IsCamRendering(GetRenderingCam())) then RenderScriptCams(false, true, 400, true, true, 0) end
end

local function ready(me)
    return not (Yes(IsNuiFocused()) or Yes(IsPauseMenuActive()) or Yes(IsEntityDead(me)) or Yes(IsPedRagdoll(me)) or Yes(IsPedSwimming(me)))
        and Yes(IsPedOnFoot(me)) and not Yes(IsPedUsingAnyScenario(me))
end
local function start(o)
    busy = true
    local ok, e = pcall(o.kind == 'piano' and Piano.play or Knife.play, o.spot)
    if not ok then                                        -- never leave anybody stuck in a chair
        print('[sb_parlour] ' .. tostring(e))
        TriggerServerEvent('sb_parlour:leave')
        TriggerServerEvent('sb_parlour:fold')
        Ui({ action = 'piano' })
        Knife.stop()
        StandUp(GetEntityCoords(PlayerPedId()))
    end
    Wait(600)
    busy = false
end

CreateThread(function()
    Wait(3000)
    TriggerServerEvent('sb_parlour:hello')
    while true do
        local at = GetEntityCoords(PlayerPedId())
        Piano.keep(at)
        if busy or not ready(PlayerPedId()) then offer = nil
        else
            local seat = Piano.find(at)
            if seat then offer = { kind = 'piano', spot = seat }
            else
                local chair = Knife.find(at)
                offer = chair and { kind = 'knife', spot = chair } or nil
            end
        end
        Wait(350)
    end
end)
CreateThread(function()
    while true do
        local o = not busy and offer or nil
        local kind = o and o.kind or nil
        if kind ~= shown then shown = kind Ui({ action = 'aim', kind = kind }) end
        if o then
            if Yes(IsRawKeyPressed(0x47)) and ready(PlayerPedId()) then
                offer = nil
                CreateThread(function() start(o) end)
                Wait(300)
            else Wait(0) end
        else Wait(150) end
    end
end)
AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() and busy then
        Knife.stop()
        ClearPedTasksImmediately(PlayerPedId())
        FreezeEntityPosition(PlayerPedId(), false)
    end
end)

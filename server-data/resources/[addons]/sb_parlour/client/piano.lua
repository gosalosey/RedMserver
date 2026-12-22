-- The piano: finding one, sitting down, tunes and notes.
Piano = {}
local placed = {}                                         -- pianos put down by an admin: saloon -> { x, y, z, h }
local props = {}
local function quarter(a) return math.floor(a / 90.0 + .5) * 90.0 end

local function known(at)
    for _, s in ipairs(Config.Seats) do
        if #(at - vector3(s.x, s.y, s.z)) < 1.9 then return { x = s.x, y = s.y, z = s.z, h = s.w } end
    end
end
function Piano.find(at)                                   -- the seat of the piano beside you
    local seat = known(at)
    if seat then return seat end
    local piano = Near(at, 2.2, Config.Pianos)
    if not piano then return end
    local p, h = GetEntityCoords(piano), GetEntityHeading(piano)
    local bench = Near(p, 2.0, Config.Benches)
    local b
    if bench then
        b = GetEntityCoords(bench)
        h = h + quarter((FaceTo(b, p) - h + 180.0) % 360.0 - 180.0)      -- face the keys, square to the piano
    else
        b = GetOffsetFromEntityInWorldCoords(piano, 0.0, -0.75, 0.0)
    end
    if (at.x - b.x) ^ 2 + (at.y - b.y) ^ 2 > 1.7 ^ 2 then return end
    return { x = b.x, y = b.y, z = b.z + 0.5, h = h % 360.0 }
end

-- The game's own pianist makes up his own notes. The band's pianist in the moonshine shack plays to a recording and
-- makes no sound, so once you sit, you swap to his way of playing, put so your hips stay just where the game sat you.
local BAND = 'MP_MOONSHINE_BAND_WORLD_HUMAN_PIANO'
local function hips(me) return GetWorldPositionOfEntityBone(me, GetEntityBoneIndexByName(me, 'SKEL_Pelvis')) end
local function settle(me)                                 -- wait until he is down and still; where the hips are
    local p, still, till = hips(me), 0, GetGameTimer() + 5000
    while GetGameTimer() < till and still < 4 do
        Wait(100)
        local q = hips(me)
        still = #(q - p) < .01 and still + 1 or 0
        p = q
    end
    return p
end
-- Measured in game: the band's point lies .54 behind the game's own piano seat, .08 to the right and .375 higher.
local SHIFT = { right = .08, ahead = -.54, up = .375 }
local function silent(me, seat, normal)                   -- one walk-up and sit-down, as the band's pianist
    local anim = BAND .. '_SOBER_PLAYING_' .. (Yes(IsPedMale(me)) and 'MALE_A' or 'FEMALE_A')
    Citizen.InvokeNative(0x19A6BE7D9C6884D3, joaat(BAND), 9, 0, joaat(anim))
    local till = GetGameTimer() + 3000
    while not Yes(Citizen.InvokeNative(0x9427C94D2E4094A4, joaat(BAND), false)) and GetGameTimer() < till do Wait(50) end
    local r = math.rad(seat.h)
    local x = seat.x + math.cos(r) * SHIFT.right - math.sin(r) * SHIFT.ahead
    local y = seat.y + math.sin(r) * SHIFT.right + math.cos(r) * SHIFT.ahead
    -- his own walk-up lands him wrong; started from the spot itself he sits right, so: a short fade, there, sitting
    DoScreenFadeOut(350)
    Wait(400)
    ClearPedTasksImmediately(me)
    SetEntityCoordsNoOffset(me, x, y, seat.z + SHIFT.up, false, false, false)
    SetEntityHeading(me, seat.h)
    TaskStartScenarioAtPosition(me, joaat(BAND), x, y, seat.z + SHIFT.up, seat.h, -1, true, true, anim, 0.0, false)
    local got = settle(me)
    DoScreenFadeIn(400)
    if Yes(IsPedUsingScenarioHash(me, joaat(BAND))) then
        return Say(('band pianist seated, hips %.2f above the seat point'):format(got.z - seat.z))
    end
    Say('band pianist would not start: the game\'s own instead')
    normal()
end

function Piano.play(seat)
    local me = PlayerPedId()
    local npc = Sitting(seat)
    if npc then
        if Yes(IsPedAPlayer(npc)) then return Tip('Someone is playing already.') end
        for _ = 1, 20 do if Yes(NetworkHasControlOfEntity(npc)) then break end NetworkRequestControlOfEntity(npc) Wait(50) end
        ClearPedTasks(npc)                                -- the house pianist takes a break
        TaskWanderStandard(npc, 10.0, 10)
        local till = GetGameTimer() + 6000
        while Sitting(seat) and GetGameTimer() < till do Wait(100) end
        if Sitting(seat) then return Tip('The pianist won\'t budge. Try again in a moment.') end
    end
    local from = GetEntityCoords(me)
    Say(('piano seat %.2f %.2f %.2f, facing %.0f'):format(seat.x, seat.y, seat.z, seat.h))
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    Ui({ action = 'piano', tunes = {} })
    SetAudioFlag('OpenWorldMusicDisabled', true)          -- no music of the game's own under yours
    TaskStartScenarioAtPosition(me, joaat(Yes(IsPedMale(me)) and 'PROP_HUMAN_PIANO' or 'PROP_HUMAN_ABIGAIL_PIANO'), seat.x, seat.y, seat.z, seat.h, -1, true, true, 0, 0.0, false)
    Wait(1200)
    local r = math.rad(seat.h)                            -- a steady view over the shoulder instead of the game's zoom
    local function at(right, ahead, up) return seat.x + math.cos(r) * right - math.sin(r) * ahead, seat.y + math.sin(r) * right + math.cos(r) * ahead, seat.z + up end
    local cx, cy, cz = at(.95, -1.25, 1.05)
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', cx, cy, cz, 0.0, 0.0, 0.0, 50.0, false, 0)
    local lx, ly, lz = at(0.0, .45, .15)
    PointCamAtCoord(cam, lx, ly, lz)
    SetCamActive(cam, true)
    RenderScriptCams(true, true, 800, true, true, 0)
    TriggerServerEvent('sb_parlour:sit')
    while not Yes(IsEntityDead(me)) and #(GetEntityCoords(me) - vector3(seat.x, seat.y, seat.z)) < 2.5 do     -- he plays; G and he is done
        Wait(0)
        HoldControls()
        if not Yes(IsPauseMenuActive()) and Yes(IsRawKeyPressed(0x47)) then break end
    end
    TriggerServerEvent('sb_parlour:leave')
    RenderScriptCams(false, true, 500, true, true, 0)
    DestroyCam(cam, false)
    Ui({ action = 'piano' })
    StandUp(from)
end

---------------------------------------------------------------------------
-- hearing it
---------------------------------------------------------------------------
local playing = {}                                        -- player -> { x, y, z }
local function gain(p)
    local d = #(GetEntityCoords(PlayerPedId()) - vector3(p.x, p.y, p.z))
    if d >= Config.Hear then return 0.0 end
    local g = 1.0 - d / Config.Hear
    return Config.Volume * g * g
end
RegisterNetEvent('sb_parlour:tune', function(who, tune, p, since)
    if tune and tune > 0 and p then
        playing[who] = p
        Ui({ action = 'start', who = who, tune = tune, since = since or 0, gain = gain(p) })
    else
        playing[who] = nil
        Ui({ action = 'halt', who = who })
    end
end)
RegisterNetEvent('sb_parlour:note', function(key, p)
    local g = gain(p)
    if g > .01 then Ui({ action = 'note', key = key, gain = g }) end
end)
CreateThread(function()
    while true do
        local any = false
        for who, p in pairs(playing) do any = true Ui({ action = 'gain', who = who, gain = Yes(IsPauseMenuActive()) and 0.0 or gain(p) }) end
        Wait(any and 250 or 1000)
    end
end)

---------------------------------------------------------------------------
-- pianos put down with /pianospot
---------------------------------------------------------------------------
local function clear() for _, o in ipairs(props) do if DoesEntityExist(o) then DeleteEntity(o) end end props = {} end
RegisterNetEvent('sb_parlour:placed', function(list) placed = list or {} clear() end)
function Piano.keep(at)                                   -- keep them standing while you are near
    local id, spot
    for k, s in pairs(placed) do if #(at - vector3(s.x, s.y, s.z)) < 50.0 then id, spot = k, s end end
    if not spot then if #props > 0 then clear() end return end
    if #props > 0 then return end
    local a, b = joaat('p_piano02x'), joaat('p_benchpiano02x')
    if not Load(RequestModel, HasModelLoaded, a) or not Load(RequestModel, HasModelLoaded, b) then return end
    local r = math.rad(spot.h)
    local o = CreateObjectNoOffset(a, spot.x, spot.y, spot.z, false, false, false, false)
    local s = CreateObjectNoOffset(b, spot.x + math.sin(r) * .75, spot.y - math.cos(r) * .75, spot.z, false, false, false, false)
    for _, e in ipairs({ o, s }) do
        if e and e ~= 0 then SetEntityHeading(e, spot.h + 0.0) PlaceObjectOnGroundProperly(e, true) FreezeEntityPosition(e, true) props[#props + 1] = e end
    end
    Say('placed piano: ' .. id)
end
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then clear() end end)

-- Five Finger Fillet with the game's own animations. The server deals the keys, judges the stabs and holds the bet.
-- The game hangs every one of these animations on one point of the table top ("origin"), not on the chair: the player's
-- side of it has the hand at .34 m, the edge of the table at about .67 and the body at about 1.09.
Knife = {}
local D = 'mini_games@fivefingerfillet'
local KEYS = { { 0x57, 'W' }, { 0x41, 'A' }, { 0x53, 'S' }, { 0x44, 'D' } }
local GAPS = { 1, 2, 3, 4, 5, 4, 3, 2 }                   -- up the hand and back down
local HAND, EDGE, BODY = .34, .67, 1.09
local dealt, result, bet = nil, nil, 0

RegisterNetEvent('sb_parlour:deal', function(keys, why) dealt = keys or why or 'No game right now.' end)
RegisterNetEvent('sb_parlour:result', function(won, money) result = { won = won, money = money } end)

local chairs, tables = {}, {}
for _, m in ipairs(Config.Chairs) do chairs[joaat(m)] = true end
for _, m in ipairs(Config.Tables) do tables[joaat(m)] = true end

local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function around(p, reach, kinds, names)             -- pieces of furniture on this floor, nearest first
    local list, seen = {}, {}
    local function add(o)
        if not o or o == 0 or seen[o] then return end
        seen[o] = true
        local c = GetEntityCoords(o)
        local d = flat(c, p)
        if d < reach and math.abs(c.z - p.z) < 1.2 then list[#list + 1] = { o = o, c = c, d = d } end
    end
    for _, o in ipairs(GetGamePool('CObject')) do if kinds[GetEntityModel(o)] then add(o) end end
    for _, m in ipairs(names) do                          -- furniture that is part of the building
        local o = GetClosestObjectOfType(p.x, p.y, p.z, reach + .6, joaat(m), false, false, false)
        if o and o ~= 0 then add(o) end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    return list
end
local function isCards(c)
    for _, t in ipairs(Config.CardTables) do if flat(c, t) < 1.3 and math.abs(c.z - t.z) < 2.0 then return true end end
end

local function from(o, right, ahead, up)                  -- a point seen from the origin, looking the way the player looks
    local r = math.rad(o.h)
    return vector3(o.x + math.cos(r) * right - math.sin(r) * ahead, o.y + math.sin(r) * right + math.cos(r) * ahead, o.z + (up or 0.0))
end
local function ray(a, b, skip)                            -- what is in the way, if anything
    local _, hit, at = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 + 16, skip or 0, 7))
    if Yes(hit) then return at end
end

function Knife.find(at)                                   -- the side of the table you stand at
    local home
    for _, s in pairs(Config.Saloons) do if #(at - s.at) < Config.Reach then home = s end end
    if not home then return end
    local floor = at.z - 1.0
    for _, t in ipairs(around(vector3(at.x, at.y, floor), 3.2, tables, Config.Tables)) do
        local low, high = GetModelDimensions(GetEntityModel(t.o))
        local top = t.c.z + high.z
        if not isCards(t.c) and top > floor + .55 and top < floor + 1.15 then
            local turn = GetEntityHeading(t.o)
            local r = math.rad(turn)
            local mx, my = (low.x + high.x) / 2, (low.y + high.y) / 2
            local mid = vector3(t.c.x + math.cos(r) * mx - math.sin(r) * my, t.c.y + math.sin(r) * mx + math.cos(r) * my, top)
            local hx, hy = (high.x - low.x) / 2, (high.y - low.y) / 2
            local best
            for side = 0, 3 do
                local deep, wide = hy, hx                 -- from the middle to this edge, and along it
                if side % 2 == 1 then deep, wide = hx, hy end
                local o = { x = mid.x, y = mid.y, z = top, h = (turn + side * 90.0) % 360.0 }
                local h = math.rad(o.h)
                local along = (at.x - mid.x) * math.cos(h) + (at.y - mid.y) * math.sin(h)
                local room = math.max(0.0, wide - .6)     -- at a long table: where you stand, not only in the middle
                along = math.max(-room, math.min(room, along))
                local p = from(o, along, EDGE - deep)
                o.x, o.y = p.x, p.y
                local seat = from(o, 0.0, -BODY)
                local d = flat(seat, at)
                if deep > .28 and wide > .25 and d < 1.5 and (not best or d < best.d) and not Sitting({ x = seat.x, y = seat.y, z = floor + .5 }) then
                    best = { o = o, x = seat.x, y = seat.y, z = floor + .5, h = o.h, floor = floor, d = d, label = home.label }
                end
            end
            if best then return best end
        end
    end
end

RegisterCommand('knifelook', function()                   -- writes what stands around you to the log
    local at = GetEntityCoords(PlayerPedId())
    print(('[sb_parlour] looking from %.2f %.2f %.2f'):format(at.x, at.y, at.z))
    for _, o in ipairs(GetGamePool('CObject')) do
        local c = GetEntityCoords(o)
        if #(c - at) < 3.0 then
            local m = GetEntityModel(o)
            print(('[sb_parlour] model %d at %.2f %.2f %.2f%s%s'):format(m, c.x, c.y, c.z, chairs[m] and ' chair' or '', tables[m] and ' table' or ''))
        end
    end
    local s = Knife.find(at)
    print('[sb_parlour] ' .. (s and ('table found, top %.2f above the floor, facing %.0f'):format(s.o.z - s.floor, s.h) or 'no table found'))
    Tip(s and 'Knife game: table found here.' or 'Knife game: no table found here.')
end, false)

local now                                                -- the clip that runs
local function clip(me, o, name, ms, blend, loop)         -- ms: squeeze it into this time; gives back how long it takes
    local long = GetAnimDuration(D, name) * 1000.0
    if long <= 0.0 then Say('no clip ' .. name) long = 600.0 end
    TaskPlayAnimAdvanced(me, D, name, o.x, o.y, o.z, 0.0, 0.0, o.h, blend or 8.0, -8.0, -1, loop and 389 or 390, 0.0, 2, 1, 0)
    now = name
    if not ms then return long end
    SetEntityAnimSpeed(me, D, name, math.max(.45, math.min(4.0, long / ms)))
    return ms
end
local function gone(me) return Yes(IsEntityDead(me)) or Yes(IsRawKeyPressed(0x47)) end
local function hold(ms, me)                               -- wait; false: stood up or dead
    local till = GetGameTimer() + ms
    while GetGameTimer() < till do
        Wait(0)
        HoldControls()
        if gone(me) then return false end
    end
    return true
end
local function act(me, o, name, most, blend) return hold(math.min(clip(me, o, name, nil, blend), most or 6000), me) end
local function sound(name)
    local on = Knife.prop or PlayerPedId()
    if Yes(PrepareSoundset('MGFFF_Sounds', true)) then Citizen.InvokeNative(0xF1C5310FEAA36B48, Knife.noise, name, on, 'MGFFF_Sounds', false, 0)
    else Ui({ action = 'thunk', cut = name == 'KNIFE_IN_FINGER' }) end
end

local function look(o, close)                             -- from across the table: you, your hand and the knife
    local a = close and from(o, .30, .22, .50) or from(o, .50, .62, .58)
    local b = close and from(o, -.06, -.36, .04) or from(o, -.05, -.52, .16)
    local wall = ray(b, a, PlayerPedId())
    if wall and #(wall - b) > .5 then a = vector3(b.x + (wall.x - b.x) * .85, b.y + (wall.y - b.y) * .85, b.z + (wall.z - b.z) * .85) end
    local cam = CreateCamWithParams('DEFAULT_SCRIPTED_CAMERA', a.x, a.y, a.z, 0.0, 0.0, 0.0, close and 46.0 or 52.0, false, 0)
    PointCamAtCoord(cam, b.x, b.y, b.z)
    local old = Knife.cam
    if old then SetCamActiveWithInterp(cam, old, 900, 1, 1)
    else SetCamActive(cam, true) RenderScriptCams(true, true, 900, true, true, 0) end
    Knife.cam, Knife.oldcam = cam, old
    if old then SetTimeout(1200, function() DestroyCam(old, false) if Knife.oldcam == old then Knife.oldcam = nil end end) end
end

local function choose(me)                                 -- the bet and the level; nil: stood up
    local names = {}
    for i, l in ipairs(Config.Levels) do names[i] = ('%s  +%d%%'):format(l.name, math.floor(l.pays * 100)) end
    Ui({ action = 'knife', levels = names, best = GetResourceKvpInt('fillet_best'), bet = bet, most = Config.MaxBet })
    while true do
        Wait(0)
        HoldControls()
        if Yes(IsEntityDead(me)) or Yes(IsRawKeyPressed(0x47)) then return end
        local step = Yes(IsRawKeyPressed(0x45)) and 1 or Yes(IsRawKeyPressed(0x51)) and -1 or 0
        if step ~= 0 then
            bet = math.max(0, math.min(Config.MaxBet, bet + step))
            Ui({ action = 'bet', bet = bet, most = Config.MaxBet })
        end
        for i = 1, #Config.Levels do
            if Yes(IsRawKeyPressed(0x30 + i)) then
                dealt, result = nil, nil
                TriggerServerEvent('sb_parlour:knife', i, bet)
                local till = GetGameTimer() + 4000
                while not dealt and GetGameTimer() < till do Wait(0) HoldControls() end
                if type(dealt) == 'table' then return Config.Levels[i], dealt end
                Tip(dealt or 'No game right now.')
            end
        end
    end
end

-- The knife never waits for you: up, over, down into the next gap, beat after beat, and the beat gets quicker.
-- Your key has to come before the point lands. As it lands is perfect; five of those in a row and the knife shows off.
local function round(me, o, level, keys)                  -- stabs made, or nil: stood up
    local cuts, done, n, streak, at = 0, 0, 0, 0, nil     -- at: the gap the point stands in
    look(o, true)
    for c = 3, 1, -1 do
        Ui({ action = 'count', n = c })
        if not hold(650, me) then return nil end
    end
    while done < level.stabs do
        n = n + 1
        local gap, want = GAPS[done % #GAPS + 1], keys[n]
        local beat = level.from + (level.to - level.from) * done / (level.stabs - 1)
        local fancy = streak > 0 and streak % 5 == 0
        local began, hit, when = GetGameTimer(), nil, nil
        local function watch(till)                        -- false: stood up
            while GetGameTimer() < till do
                Wait(0)
                HoldControls()
                if gone(me) then return false end
                if not hit then
                    for i, k in ipairs(KEYS) do if Yes(IsRawKeyPressed(k[1])) then hit, when = i, GetGameTimer() - began break end end
                    if hit and hit ~= want then return true end
                end
            end
            return true
        end
        Ui({ action = 'ask', key = KEYS[want][2], next = keys[n + 1] and done + 1 < level.stabs and KEYS[keys[n + 1]][2] or '', ms = beat,
            done = done, stabs = level.stabs, cuts = cuts, max = Config.Cuts })
        clip(me, o, not at and 'stab_base_to_0' or (fancy and 'flourish_%d_to_0' or 'stab_%d_to_0'):format(at), beat * .5, at and 16.0 or 8.0)
        if not watch(began + beat * .5) then return nil end
        if not hit or hit == want then
            clip(me, o, (fancy and 'flourish_0_to_%d' or 'stab_0_to_%d'):format(gap), beat * .5, 16.0)
            if not watch(began + beat) then return nil end
            if not hit and not watch(began + beat + 90) then return nil end
        end
        local good = hit == want
        TriggerServerEvent('sb_parlour:stab', hit or 0)
        if good then
            local sharp = when > beat * .62
            streak = sharp and streak + 1 or 0
            done = done + 1
            at = gap
            sound('KNIFE_IN_WOOD')
            Ui({ action = 'hit', good = true, sharp = sharp, streak = streak })
        else
            cuts, streak = cuts + 1, 0
            Ui({ action = 'hit', good = false, late = not hit, cuts = cuts, max = Config.Cuts })
            local long = clip(me, o, ('stab_0_to_%d_hit_inside'):format(gap), nil, 16.0)
            sound('KNIFE_IN_FINGER')
            local health = GetEntityHealth(me)
            if health > Config.CutHealth + 20 then SetEntityHealth(me, health - Config.CutHealth, 0) end
            local out = cuts >= Config.Cuts               -- the server has closed the game already: show it to the end
            if not hold(math.min(long, 700), me) and not out then return nil end
            local ow = out and act(me, o, ('medium_fail_%02d'):format(gap), 2600) or not out and act(me, o, ('medium_small_fail_%02d'):format(gap), 1500)
            if out then return done end
            if not ow then return nil end
            at = nil
        end
    end
    act(me, o, ('solo_end_flourish_%02d'):format(at), 4000, 16.0)
    return done
end

local function sit(me, spot, from0)                       -- the chair, then the game's own way of walking up and sitting down
    local o = spot.o
    local kind = joaat(Config.SpareChair)
    Knife.hidden = {}
    for _, c in ipairs(around(vector3(spot.x, spot.y, spot.floor), .75, chairs, Config.Chairs)) do
        if #Knife.hidden == 0 then kind = GetEntityModel(c.o) end                  -- same chair as stood there, put exactly right
        Knife.hidden[#Knife.hidden + 1] = c.o
        SetEntityVisible(c.o, false)
        SetEntityCollision(c.o, false, false)
    end
    if Load(RequestModel, HasModelLoaded, kind) then
        local low = GetModelDimensions(kind)
        local c = CreateObject(kind, spot.x, spot.y, spot.floor - low.z, true, true, false)
        if c and c ~= 0 then
            SetEntityCoordsNoOffset(c, spot.x, spot.y, spot.floor - low.z, false, false, false)
            SetEntityHeading(c, (spot.h + 180.0) % 360.0)
            FreezeEntityPosition(c, true)
            SetEntityCollision(c, false, false)
            Knife.chair = c
        end
        SetModelAsNoLongerNeeded(kind)
    end
    SetPedLegIkMode(me, 0)
    ClearPedTasks(me, true, false)
    local r = math.rad(o.h)
    local right = (from0.x - spot.x) * math.cos(r) + (from0.y - spot.y) * math.sin(r) > 0
    return act(me, o, right and 'enter_right' or 'enter_left', 6000, 4.0)
end

function Knife.play(spot)
    local me = PlayerPedId()
    if Sitting(spot) then return Tip('That seat is taken.') end
    local hash = joaat(Config.Knife)
    if not Load(RequestAnimDict, HasAnimDictLoaded, D) or not Load(RequestModel, HasModelLoaded, hash) then return Tip('Try again in a moment.') end
    local start, o = GetEntityCoords(me), spot.o
    local p = from(o, -.1, -HAND)                         -- the wood under the hand, if the ray finds it close to where the model says
    local wood = ray(vector3(p.x, p.y, p.z + .12), vector3(p.x, p.y, p.z - .35), me)
    Say(('table top %.2f above the floor, ray says %s, facing %.0f'):format(o.z - spot.floor, wood and ('%.2f'):format(wood.z - spot.floor) or 'nothing', o.h))
    if wood then o.z = wood.z end
    Knife.noise = Knife.noise or GetSoundId()
    PrepareSoundset('MGFFF_Sounds', true)
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    look(o, false)
    local stay = sit(me, spot, start)
    local knife = CreateObject(hash, spot.x, spot.y, spot.floor, true, true, false)
    SetModelAsNoLongerNeeded(hash)
    if knife and knife ~= 0 then                          -- bone and grip as in the game's own script
        Knife.prop = knife
        AttachEntityToEntity(knife, me, GetPedBoneIndex(me, 7966), .046386, .01579, -.01253, -81.59428, .152559, -22.22602, false, false, false, false, 0, true, false, false)
    end
    stay = stay and act(me, o, 'idle_to_base_01', 3500)
    if Config.Debug and stay then
        clip(me, o, 'base_01', nil, 8.0, true)
        Wait(300)
        local b, h = GetEntityCoords(me), GetWorldPositionOfEntityBone(me, GetEntityBoneIndexByName(me, 'SKEL_L_Hand'))
        Say(('seated: %.2f from the seat, body %.2f above the floor, left hand %.2f above the table, %.2f from its place, playing %s'):format(
            flat(b, spot), b.z - spot.floor, h.z - o.z, flat(h, p), tostring(Yes(IsEntityPlayingAnim(me, D, 'base_01', 1)) or Yes(IsEntityPlayingAnim(me, D, 'base_01', 3)))))
    end
    while stay do
        if now ~= 'base_01' then clip(me, o, 'base_01', nil, 4.0, true) end
        local level, keys = choose(me)
        if not level then break end
        local done = round(me, o, level, keys)
        if not done then break end
        local till = GetGameTimer() + 3000
        while not result and GetGameTimer() < till do Wait(0) HoldControls() end
        local won = result ~= nil and result.won == true
        if won and done > GetResourceKvpInt('fillet_best') then SetResourceKvpInt('fillet_best', done) end
        Ui({ action = 'over', won = won, done = done, stabs = level.stabs, money = result and result.money or 0 })
        look(o, false)
        if not act(me, o, won and 'win_01' or 'lose_01', 4500) then break end
    end
    TriggerServerEvent('sb_parlour:fold')                 -- standing up in the middle of a round loses the bet
    Ui({ action = 'knife' })
    if not Yes(IsEntityDead(me)) then
        if Knife.prop then DeleteEntity(Knife.prop) Knife.prop = nil end
        local till = GetGameTimer() + math.min(4000, clip(me, o, 'base_to_exit_neutral_left_01', nil, 4.0))
        while GetGameTimer() < till and not Yes(IsEntityDead(me)) do Wait(0) HoldControls() end
    end
    Knife.stop()
    StandUp(start)
end
function Knife.stop()
    Ui({ action = 'knife' })
    if Knife.cam then
        RenderScriptCams(false, true, 400, true, true, 0)
        DestroyCam(Knife.cam, false)
        Knife.cam = nil
    end
    if Knife.prop and DoesEntityExist(Knife.prop) then DeleteEntity(Knife.prop) end
    if Knife.chair and DoesEntityExist(Knife.chair) then DeleteEntity(Knife.chair) end
    for _, c in ipairs(Knife.hidden or {}) do if DoesEntityExist(c) then SetEntityVisible(c, true) SetEntityCollision(c, true, true) end end
    Knife.prop, Knife.chair, Knife.hidden, now = nil, nil, nil, nil
    SetPedLegIkMode(PlayerPedId(), 2)
    ReleaseSoundset('MGFFF_Sounds')
    RemoveAnimDict(D)
end

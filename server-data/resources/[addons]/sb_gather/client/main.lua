-- Chopping and mining (client): the tool in hand, what you stand at, and the swing.
local N = Citizen.InvokeNative
local LMB, MOVES = 0x07B8BEAF, { 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E465B5 }        -- left click; W S A D
local held                          -- { kind, prop, head }: the tool in hand
local target                        -- { name, at, face, model, spent }: what you stand at
local working = false
local answer                        -- what the server said last
local spent = {}                    -- places with nothing left, as far as we know

local SWING = {                     -- dict and clip for the blow, and for pulling the tool back
    tree = { 'amb_work@world_human_tree_chop_new@working@pre_swing@male_a@trans', 'pre_swing_trans_after_swing',
             'amb_work@world_human_tree_chop_new@working@after_swing@male_a@trans', 'after_swing_trans_pre_swing' },
    rock = { 'amb_work@world_human_pickaxe_new@working@male_a@trans', 'pre_swing_trans_after_swing',
             'amb_work@world_human_pickaxe_new@working@male_a@trans', 'after_swing_trans_pre_swing' },
}
local FX = { tree = { 'bul_wood_splinter', 'ent_brk_wood_splinter' }, rock = { 'bul_stone', 'ent_brk_rock' } }
local impact, learned = {}, {}      -- kind -> when the blow lands (ms into the clip): measured from the last swings and kept
for kind in pairs(SWING) do impact[kind] = tonumber(GetResourceKvpString('impact_' .. kind) or '') end
local WINDOW = 200                  -- ms before and after that in which a click is a clean strike

local function ui(t) SendNUIMessage(t) end
local function tip(m) TriggerEvent('vorp:TipRight', m, 3500) end
local function fit(me)
    return not (IsPedOnMount(me) or IsPedInAnyVehicle(me, false) or IsEntityDead(me) or IsPedSwimming(me) or IsPedClimbing(me) or IsPedFalling(me) or IsPedRagdoll(me))
end

---------------------------------------------------------------------------
-- the tool
---------------------------------------------------------------------------
local function putAway()
    local h = held
    held, target = nil, nil
    if not h then return end
    local me = PlayerPedId()
    if DoesEntityExist(h.prop) then DeleteObject(h.prop) end
    N(0x58F7DB5BD8FA2288, me)                            -- cancel the walk style
    ClearPedDesiredLocoForModel(me)
    ClearPedDesiredLocoMotionType(me)
    ui({ action = 'off' })
end
local function take(kind)
    local me, k = PlayerPedId(), Config.Kinds[kind]
    if not fit(me) then return end
    local hash = joaat(k.prop)
    RequestModel(hash, false)
    local till = GetGameTimer() + 5000
    while not HasModelLoaded(hash) do if GetGameTimer() > till then return end Wait(10) end
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    local at = GetEntityCoords(me)
    local prop = CreateObject(hash, at.x, at.y, at.z, true, true, false)
    SetModelAsNoLongerNeeded(hash)
    AttachEntityToEntity(prop, me, GetPedBoneIndex(me, 7966), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true, false, false)
    N(0x923583741DC87BCE, me, 'arthur_healthy')          -- these four carry it properly, as vorp_lumberjack did
    N(0x89F5E7ADECCCB49C, me, 'carry_pitchfork')
    N(0x2208438012482A1A, me, true, true)
    N(0x3A50753042B6891B, me, 'PITCH_FORKS')
    local lo, hi = GetModelDimensions(hash)              -- the head of the tool: the far end of its longest side
    local head, best = vector3(0.0, 0.0, 0.0), -1
    if lo and hi then
        for _, v in ipairs({ vector3(lo.x, 0.0, 0.0), vector3(hi.x, 0.0, 0.0), vector3(0.0, lo.y, 0.0), vector3(0.0, hi.y, 0.0), vector3(0.0, 0.0, lo.z), vector3(0.0, 0.0, hi.z) }) do
            if #v > best then best, head = #v, v end
        end
    end
    TriggerEvent('sb_smokes:stop')                       -- both hands on the tool
    held = { kind = kind, prop = prop, head = head }
    if Config.Debug then print('[sb_gather] took the ' .. k.tool) end
    ui({ action = 'hint', text = k.hint })
end
RegisterNetEvent('sb_gather:tool', function(kind)        -- nil: it is gone
    if not kind then working = false; return putAway() end
    if working then return end
    local same = held and held.kind == kind
    putAway()
    if not same then take(kind) end
end)

---------------------------------------------------------------------------
-- what do we stand at?
---------------------------------------------------------------------------
local function ray(a, b, me)
    local _, hit, p, _, e = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 + 16 + 256, me, 7))
    if hit == 1 or hit == true then return p, e end
end
local function entryOf(kind, e) return Catalog[kind][GetEntityModel(e) & 0xFFFFFFFF] end
local function around(at, kind, reach)                   -- every tree or rock whose middle is near
    local set, list = CreateItemset(true), {}
    local n = N(0x59B57C4B06531E1E, at, reach, set, 3, Citizen.ResultAsInteger()) or 0
    for i = 0, n - 1 do
        local e = GetIndexedItemInItemset(i, set)
        local c = e and e ~= 0 and entryOf(kind, e)
        if c then list[#list + 1] = { e = e, c = c, at = GetEntityCoords(e) } end
    end
    if IsItemsetValid(set) then DestroyItemset(set) end
    return list
end
local function isSpent(kind, p)
    local now = GetGameTimer()
    for i = #spent, 1, -1 do
        local s = spent[i]
        if now > s.till then table.remove(spent, i) elseif s.kind == kind and #(s.at - p) < Config.Kinds[kind].apart then return true end
    end
    return false
end
local function flat(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function found(kind, entity, entry, face)
    -- a tree is one thing wherever you stand; a rock can be huge, so there it is the spot you work on
    local at = kind == 'tree' and GetEntityCoords(entity) or face
    if math.abs(at.z - face.z) > 4.0 or flat(at, face) > 4.0 then at = face end                                  -- long fallen logs
    return { name = entry.name, at = at, face = face, model = GetEntityModel(entity) & 0xFFFFFFFF, spent = isSpent(kind, at) }
end
local function belongs(kind, o, p)                       -- is this point on this tree or rock?
    if kind == 'tree' and math.abs(p.z - o.at.z) < 5.0 and flat(o.at, p) < (o.c.size == 3 and 2.6 or 1.5) then return true end
    if kind == 'tree' and not o.c.name:find('Log') then return false end
    local lo, hi = GetModelDimensions(GetEntityModel(o.e))
    local l = GetOffsetFromEntityGivenWorldCoords(o.e, p.x, p.y, p.z)
    return lo and l and l.x > lo.x - .3 and l.x < hi.x + .3 and l.y > lo.y - .3 and l.y < hi.y + .3 and l.z > lo.z - .3 and l.z < hi.z + .3
end
local logged = 0
local function report(me, kind, at, seen)                -- what is here, when nothing was recognised (Config.Debug): goes to the game's log
    if GetGameTimer() < logged then return end
    logged = GetGameTimer() + 2500
    local l = {}
    for _, r in ipairs(seen) do l[#l + 1] = ('ray %.1f,%.1f,%.1f e=%s m=%s'):format(r[1].x - at.x, r[1].y - at.y, r[1].z - at.z, tostring(r[2]), r[2] and r[2] ~= 0 and DoesEntityExist(r[2]) and GetEntityModel(r[2]) or '-') end
    local set = CreateItemset(true)
    local n = N(0x59B57C4B06531E1E, at, 5.0, set, 3, Citizen.ResultAsInteger()) or 0
    l[#l + 1] = 'near ' .. tostring(n)
    for i = 0, math.min(n, 14) - 1 do
        local e = GetIndexedItemInItemset(i, set)
        if e and e ~= 0 then local p = GetEntityCoords(e); l[#l + 1] = ('%s%s at %.1f,%.1f,%.1f'):format(tostring(GetEntityModel(e)), entryOf(kind, e) and '*' or '', p.x - at.x, p.y - at.y, p.z - at.z) end
    end
    if IsItemsetValid(set) then DestroyItemset(set) end
    print(('[sb_gather] %s, nothing at %.1f %.1f %.1f | %s'):format(kind, at.x, at.y, at.z, table.concat(l, ' | ')))
end
local RAYS = { { .25, .25 }, { .1, -.7 } }               -- height at you, height 2.2 m ahead
local function look(me, kind)
    local at, h, list, seen = GetEntityCoords(me), math.rad(GetEntityHeading(me)), nil, {}
    for _, z in ipairs(RAYS) do
        for _, turn in ipairs({ 0, .35, -.35, .75, -.75 }) do
            local p, e = ray(vector3(at.x, at.y, at.z + z[1]), vector3(at.x - math.sin(h + turn) * 2.2, at.y + math.cos(h + turn) * 2.2, at.z + z[2]), me)
            if p then
                seen[#seen + 1] = { p, e }
                local c = e and e ~= 0 and DoesEntityExist(e) and entryOf(kind, e)
                if c then return found(kind, e, c, p) end
                -- the ray does not always say what it hit: then it is the one this point belongs to
                list = list or around(at, kind, kind == 'rock' and 14.0 or 6.0)
                for _, o in ipairs(list) do if belongs(kind, o, p) then return found(kind, o.e, o.c, p) end end
            end
        end
    end
    local best, gap                                      -- thin saplings and small stones a ray goes past
    for _, o in ipairs(list or around(at, kind, 7.0)) do
        local dx, dy = o.at.x - at.x, o.at.y - at.y
        local d = math.sqrt(dx * dx + dy * dy)
        local reach = kind == 'tree' and (o.c.size == 3 and 3.2 or 2.2) or 1.9                                    -- trees are often planted deep
        if d < reach and math.abs(o.at.z - at.z) < (kind == 'tree' and 6.0 or 2.5) and (d < .6 or (dx * -math.sin(h) + dy * math.cos(h)) / d > 0.0) and (not gap or d < gap) then best, gap = o, d end
    end
    if best then return found(kind, best.e, best.c, vector3(best.at.x, best.at.y, kind == 'tree' and at.z or best.at.z)) end
    if Config.Debug then report(me, kind, at, seen) end
end
local towns = { tree = {}, rock = {} }
for kind, l in pairs(Config.Towns) do for _, n in ipairs(l) do towns[kind][joaat(n) & 0xFFFFFFFF] = true end end
local function inTown(kind, at)
    local t = N(0x43AD8FC02B429D33, at.x, at.y, at.z, 1) -- _GET_MAP_ZONE_AT_COORDS: the town
    return math.type(t) == 'integer' and towns[kind][t & 0xFFFFFFFF] == true
end

---------------------------------------------------------------------------
-- floating specks on what can be worked
---------------------------------------------------------------------------
local specks, effect = {}, nil                           -- entity -> { fx, at }
local function yes(v) return v == true or v == 1 end
local function dim(e)
    if specks[e] then StopParticleFxLooped(specks[e].fx, false) end
    specks[e] = nil
end
local function light(e, p)
    for _, f in ipairs(effect and { effect } or Config.Specks.effects) do
        local asset = joaat(f[1])
        if not yes(HasNamedPtfxAssetLoaded(asset)) then
            RequestNamedPtfxAsset(asset)
            local till = GetGameTimer() + 2000
            repeat Wait(50) until yes(HasNamedPtfxAssetLoaded(asset)) or GetGameTimer() > till
        end
        if yes(HasNamedPtfxAssetLoaded(asset)) then
            UseParticleFxAsset(f[1])
            local fx = StartParticleFxLoopedAtCoord(f[2], p.x, p.y, p.z, 0.0, 0.0, 0.0, Config.Specks.size, false, false, false, false)
            if fx and fx ~= 0 then
                if not effect then effect = f; print('[sb_gather] specks: ' .. f[2]) end
                specks[e] = { fx = fx, at = p }
                return
            end
        end
    end
end
local function speckAt(me, kind, o, at)                  -- where on this tree or rock, on the side you see -> nil: it cannot be worked from here
    local d = math.max(flat(o.at, at), .1)
    local dx, dy = (at.x - o.at.x) / d, (at.y - o.at.y) / d
    if kind == 'tree' then
        if isSpent(kind, o.at) then return end
        local out = math.min(d * .7, o.c.size == 3 and 1.6 or .8)
        local x, y = o.at.x + dx * out, o.at.y + dy * out
        local ok, z = GetGroundZFor_3dCoord(x, y, o.at.z + 6.0, false)
        if not yes(ok) or math.abs(z - o.at.z) > 6.5 then z = math.max(o.at.z, at.z - 1.0) end
        return vector3(x, y, z + 1.3)
    end
    local _, hi = GetModelDimensions(GetEntityModel(o.e))
    local eye = vector3(at.x, at.y, at.z + .6)
    for _, up in ipairs({ .2, hi and hi.z * .8 or .6 }) do                       -- at its middle, or else near its top (the rest is in the ground)
        local to = vector3(o.at.x, o.at.y, o.at.z + up)
        local far = #(to - eye)
        local on = far > .5 and ray(eye, eye + (to - eye) * ((far + 1.0) / far), me)
        if on and belongs(kind, o, on) then
            if isSpent(kind, on) then return end
            return vector3(on.x + dx * .3, on.y + dy * .3, on.z + .3)
        end
    end
end
local function refresh()
    local lit, n = {}, 0
    if held then
        local me, kind = PlayerPedId(), held.kind
        local at = GetEntityCoords(me)
        local list = around(at, kind, Config.Specks.distance)
        for _, o in ipairs(list) do o.d = #(o.at - at) end
        table.sort(list, function(a, b) return a.d < b.d end)
        for _, o in ipairs(list) do
            if n >= Config.Specks.most or not held or held.kind ~= kind then break end
            local p = not lit[o.e] and not inTown(kind, o.at) and speckAt(me, kind, o, at)
            if p then
                lit[o.e], n = true, n + 1
                local s = specks[o.e]
                if s and #(s.at - p) > (kind == 'tree' and 1.1 or 2.5) then dim(o.e); s = nil end                 -- you walked round it
                if not s then light(o.e, p) end
            end
        end
    end
    for e in pairs(specks) do if not lit[e] or not held then dim(e) end end
end
CreateThread(function()
    while true do
        if held and not working or not held and next(specks) then
            local ok, err = pcall(refresh)
            if not ok then print('[sb_gather] specks: ' .. tostring(err)); Wait(5000) end
        end
        Wait(600)
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then for e in pairs(specks) do dim(e) end end
end)

---------------------------------------------------------------------------
-- working
---------------------------------------------------------------------------
local function remember(at, secs)
    if at and held then spent[#spent + 1] = { kind = held.kind, at = vector3(at.x, at.y, at.z), till = GetGameTimer() + (secs or 60) * 1000 } end
end
local special                       -- the place the server says looks special
RegisterNetEvent('sb_gather:rich', function(at) special = at and vector3(at.x, at.y, at.z) end)
RegisterNetEvent('sb_gather:go', function(left, need) answer = { go = true, left = left, need = need } end)
RegisterNetEvent('sb_gather:left', function(left, need) ui({ action = 'left', left = left, need = need }) end)
RegisterNetEvent('sb_gather:no', function(at, secs)
    answer, working = { go = false }, false
    if at and held then remember(at, secs); tip(Config.Kinds[held.kind].done) end
end)
RegisterNetEvent('sb_gather:done', function(at, got, secs)
    remember(at, secs)
    answer = { done = true }
    ui({ action = 'done', got = got })
end)

local function chips(kind, p)
    local asset = joaat('core')
    if not HasNamedPtfxAssetLoaded(asset) then return RequestNamedPtfxAsset(asset) end                            -- next blow
    for _, name in ipairs(FX[kind]) do
        UseParticleFxAsset('core')
        StartNetworkedParticleFxNonLoopedAtCoord(name, p.x, p.y, p.z, 0.0, 0.0, 0.0, 1.0, false, false, false)
    end
end
local function load(dict)
    RequestAnimDict(dict)
    local till = GetGameTimer() + 3000
    while not HasAnimDictLoaded(dict) do if GetGameTimer() > till then return false end Wait(0) end
    return true
end
local function play(me, dict, clip) TaskPlayAnim(me, dict, clip, 4.0, -4.0, -1, 0, 0.0, false, 0, false, '', false) end
local function length(dict, clip, other)
    local s = GetAnimDuration(dict, clip)
    return s and s > .2 and s < 6 and math.floor(s * 1000) or other
end
local function leaving(me)                               -- walking off is how you stop
    for _, c in ipairs(MOVES) do if IsControlPressed(0, c) or IsDisabledControlPressed(0, c) then return true end end
    return not held or not fit(me)
end
local function mute() DisableControlAction(0, LMB, true) end

local function placeAt(me, t, reach)                     -- step up to it and face it
    local at = GetEntityCoords(me)
    local dx, dy, d = at.x - t.face.x, at.y - t.face.y, flat(at, t.face)
    if d < .05 then dx, dy, d = math.sin(math.rad(GetEntityHeading(me))), -math.cos(math.rad(GetEntityHeading(me))), 1 end
    dx, dy = dx / d, dy / d
    local heading = math.deg(math.atan(dx, -dy)) % 360.0
    if math.abs(d - reach) > .25 then
        TaskGoStraightToCoord(me, t.face.x + dx * reach, t.face.y + dy * reach, at.z, 1.0, 1500, heading, .1, 0)
        local till = GetGameTimer() + 1500
        repeat Wait(0); mute() until GetGameTimer() > till or math.abs(flat(GetEntityCoords(me), t.face) - reach) < .15
        ClearPedTasks(me)
    end
    TaskTurnPedToFaceCoord(me, t.face.x, t.face.y, t.face.z, 600)
    local till = GetGameTimer() + 600
    while GetGameTimer() < till do Wait(0); mute() end
    SetEntityHeading(me, heading)
end

local function learn(kind, samples)                      -- the blow lands where the head of the tool, at its very fastest, suddenly stops
    local top, n = 0.0, nil
    for i, s in ipairs(samples) do if s[2] > top then top, n = s[2], i end end
    if not n or top < 3.5 then return end
    for i = n + 1, #samples do
        if samples[i][2] < top * .4 then
            local l = learned[kind] or {}
            learned[kind] = l
            l[#l + 1] = samples[i][1]
            if #l > 5 then table.remove(l, 1) end
            local order = { table.unpack(l) }
            table.sort(order)
            impact[kind] = math.floor(order[(#order + 1) // 2])
            if #l >= 3 then SetResourceKvp('impact_' .. kind, tostring(impact[kind])) end
            if Config.Debug then print(('[sb_gather] %s: the blow lands at %d ms (%d), fastest %.1f m/s'):format(kind, samples[i][1], impact[kind], top)) end
            return
        end
    end
end
local function swing(me, kind, t)                        -- one blow -> go on?
    local s = SWING[kind]
    local len = length(s[1], s[2], 1300)
    local lands = math.min(impact[kind] or math.floor(len * .55), len)
    local from, clicked, began, struck, prev, prevAt, samples = GetGameTimer(), nil, false, false, nil, 0, {}
    local function time()                                -- ms into the clip: read from the animation itself, which starts a little later than it is asked to
        local p = GetEntityAnimCurrentTime(me, s[1], s[2])
        if p and p > 0.0 and p < .9 then from, began = GetGameTimer() - math.floor(p * len), true end
        return GetGameTimer() - from
    end
    local function sample(now)                           -- speed by the real clock; not while the pose still blends in
        local p, real = held and GetOffsetFromEntityInWorldCoords(held.prop, held.head.x, held.head.y, held.head.z), GetGameTimer()
        if not p or real <= prevAt then return end
        if prev and now > 250 then samples[#samples + 1] = { now, #(p - prev) / (real - prevAt) * 1000 } end
        prev, prevAt = p, real
    end
    play(me, s[1], s[2])
    local shown = false
    while true do
        Wait(0); mute()
        local now = time()
        if not working or now > 250 and leaving(me) then return false end
        if not shown and (began or now > 200) then shown = true; ui({ action = 'swing', ms = lands, at = now, window = WINDOW }) end
        if not clicked and IsDisabledControlJustPressed(0, LMB) then clicked = now end
        sample(now)
        if not struck and now >= lands then
            struck = true
            chips(kind, t.face)
            ui({ action = 'hit', kind = kind, volume = Config.Sound })
        end
        if struck and now > lands + WINDOW then break end
        if now > 6000 then return false end
    end
    local clean = clicked ~= nil and math.abs(clicked - lands) <= WINDOW
    if clean then ui({ action = 'clean' }) end
    TriggerServerEvent('sb_gather:strike', clean)
    while time() < len - 80 do
        Wait(0); mute(); sample(GetGameTimer() - from)
        if not working or leaving(me) then return false end
    end
    learn(kind, samples)
    if answer and answer.done then return false end
    play(me, s[3], s[4])
    local till = GetGameTimer() + math.min(length(s[3], s[4], 900), 1600) - 80
    while GetGameTimer() < till do Wait(0); mute(); if not working or leaving(me) then return false end end
    return not (answer and answer.done)
end

local function work()
    local me, kind, t = PlayerPedId(), held.kind, target
    local k = Config.Kinds[kind]
    working, answer = true, nil
    TriggerServerEvent('sb_gather:start', kind, t.at, t.model)
    local till = GetGameTimer() + 3000
    while not answer and working and GetGameTimer() < till do Wait(0); mute() end
    if working and answer and answer.go and held then
        ui({ action = 'work', name = t.name, verb = k.busy, left = answer.left, need = answer.need })
        RequestNamedPtfxAsset(joaat('core'))
        if load(SWING[kind][1]) and load(SWING[kind][3]) then
            placeAt(me, t, k.reach)
            while held and working and swing(me, kind, t) do end
        end
        ClearPedTasks(me)
        if not (answer and answer.done) then TriggerServerEvent('sb_gather:stop'); ui({ action = 'rest' }) end
    end
    working, target = false, nil
end

CreateThread(function()                                  -- looking, a few times a second and only with the tool in hand
    while true do
        Wait(held and 150 or 700)
        if held and not working then
            local me = PlayerPedId()
            if not fit(me) then putAway()
            else
                local t = look(me, held.kind)
                if t then t.town = inTown(held.kind, t.at) end
                if held and not working then target = t end
            end
        end
    end
end)
CreateThread(function()                                  -- our own line on the screen: the game hides a prompt whose button is muted
    local told, asked
    while true do
        local t = target
        if t and held and not working and not t.spent and not t.town and (not asked or #(asked - t.at) > .8) then asked = t.at; special = nil; TriggerServerEvent('sb_gather:feel', held.kind, t.at) end
        local show = held and t and not working and not IsNuiFocused() and not IsPauseMenuActive()
        local text = show and (t.spent and 'Nothing left here' or t.town and 'Not in town' or Config.Kinds[held.kind].verb) or nil
        local glint = text and special and not t.spent and not t.town and #(special - t.at) < .8 and Config.Rich[held.kind].hint or nil
        local key = text and t.name .. text .. (glint or '')
        if told ~= key then told = key; ui({ action = 'aim', name = show and t.name or nil, text = text, glint = glint, free = show and not t.spent and not t.town }) end
        if show then
            mute()                                       -- no punching the tree
            if not t.spent and not t.town and (IsDisabledControlJustPressed(0, LMB) or IsControlJustPressed(0, LMB)) then
                told = nil; ui({ action = 'aim' })           -- out of the way of the work panel; shown again afterwards
                work()
            end
            Wait(0)
        else Wait(100) end
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if working then ClearPedTasks(PlayerPedId()) end
    putAway()
end)

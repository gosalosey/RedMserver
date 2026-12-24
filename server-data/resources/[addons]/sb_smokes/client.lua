-- Smoking and chewing (client): light up, click for a drag, F to put it away.
local Core = exports.vorp_core:GetCore()
local LMB, KEY_F, MOUSE = 0x07B8BEAF, 0x46, 0x01
local MUTED = { LMB, 0x07CE1E61, 0xF84FA74F, 0xB2F377E8 }   -- no punching or aiming with it: attack, aim, melee
local LOOP, ONCE = 1 + 16 + 32, 16 + 32                  -- loop / once, upper body, as a second layer: you keep walking and turning
local now                                                -- { kind, i, a, prop, left }: what you have going
local ending = false

local function yes(v) return v == true or v == 1 end
local function tip(m) Core.NotifyRightTip(m, 4000) end
local function ui(t) SendNUIMessage(t) end
local function there(e) return e and e ~= 0 and yes(DoesEntityExist(e)) end

local function dict(d)
    if not yes(HasAnimDictLoaded(d)) then
        RequestAnimDict(d)
        local till = GetGameTimer() + 3000
        while not yes(HasAnimDictLoaded(d)) do if GetGameTimer() > till then print('[sb_smokes] no animation ' .. d) return false end Wait(10) end
    end
    return true
end
local function play(clip, flag)
    if not dict(clip[1]) then return false end
    TaskPlayAnim(PlayerPedId(), clip[1], clip[2], 1.5, -1.5, -1, flag, 0.0, false, 0, false, '', false)   -- slow blends: no jerk between poses
    return true
end
local function length(clip, other)
    local s = dict(clip[1]) and GetAnimDuration(clip[1], clip[2])
    return s and s > .5 and s < 30 and math.floor(s * 1000) or other
end
local function hold(prop, h)
    local me = PlayerPedId()
    AttachEntityToEntity(prop, me, GetEntityBoneIndexByName(me, h[1]), h[2], h[3], h[4], h[5], h[6], h[7], true, true, false, true, 1, true, false, false)
end
local function make(model)
    local h = joaat(model)
    if not yes(IsModelValid(h)) then print('[sb_smokes] no model ' .. model) return end
    RequestModel(h, false)
    local till = GetGameTimer() + 4000
    while not yes(HasModelLoaded(h)) do if GetGameTimer() > till then return end Wait(10) end
    local p = GetEntityCoords(PlayerPedId())
    local e = CreateObject(h, p.x, p.y, p.z - 3.0, true, true, false, false, false)
    SetModelAsNoLongerNeeded(h)
    if there(e) then SetEntityCollision(e, false, false) return e end
end
local function asset(name)
    local h = joaat(name)
    if yes(HasNamedPtfxAssetLoaded(h)) then return true end
    RequestNamedPtfxAsset(h)
    return false
end

local function fit(me)                                   -- can you hold it at all?
    return not (yes(IsEntityDead(me)) or yes(IsPedRagdoll(me)) or yes(IsPedSwimming(me)) or yes(IsPedClimbing(me)) or yes(IsPedFalling(me)))
end
local function drinking(me) return yes(Citizen.InvokeNative(0xEC7E480FF8BD0BED, me)) end                      -- IS_PED_RUNNING_TASK_ITEM_INTERACTION: a coffee
local function armed(me)
    local _, w = GetCurrentPedWeapon(me, true, 0, true)
    return w and w ~= 0 and (w & 0xFFFFFFFF) ~= (joaat('WEAPON_UNARMED') & 0xFFFFFFFF)
end

local function clear()                                   -- at once, whatever is going on
    local n = now
    now, ending = nil, false
    ui({ off = true })
    if not n then return end
    if n.fx then StopParticleFxLooped(n.fx, false) end
    if there(n.prop) then SetEntityAsMissionEntity(n.prop, true, true); DeleteEntity(n.prop) end
    local me = PlayerPedId()
    if n.clip then StopAnimTask(me, n.clip[1], n.clip[2], 1.0) end
    ClearPedSecondaryTask(me)
    for d in pairs(n.used) do RemoveAnimDict(d) end
end
local function run(n, clip, flag) n.clip = clip; n.used[clip[1]] = true; return play(clip, flag) end

local function pass(n, ms, each)                         -- lets time go by -> false when it was cut short
    local from = GetGameTimer()
    while now == n and GetGameTimer() - from < ms do
        for _, c in ipairs(MUTED) do DisableControlAction(0, c, true) end
        local me = PlayerPedId()
        if not fit(me) or drinking(me) then clear() return false end
        if each then each(GetGameTimer() - from) end
        Wait(0)
    end
    return now == n
end
local function show(n) ui({ verb = n.i.verb, left = n.left, away = n.i.tin and 'Spit it out' or 'Put it out' }) end

local function putAway(n)
    if now ~= n or ending then return end
    ending = true
    ui({ off = true })
    TriggerServerEvent('sb_smokes:done', n.left)
    local dropped = false
    if n.a.away and run(n, n.a.away, ONCE) then
        pass(n, n.a.awayTime, function(t)
            if n.i.tin and t > n.a.awayTime * .7 and not dropped then dropped = true; n.breathe()
            elseif not n.i.tin and t > n.a.drop and not dropped then
                dropped = true
                if n.fx then StopParticleFxLooped(n.fx, false); n.fx = nil end
                if there(n.prop) then DetachEntity(n.prop, true, true); SetEntityCollision(n.prop, true, true); SetEntityVelocity(n.prop, 0.0, 0.0, -1.0) end
            end
        end)
    end
    if now == n then
        local butt = dropped and n.prop
        if there(butt) then n.prop = nil; SetTimeout(8000, function() if there(butt) then SetEntityAsMissionEntity(butt, true, true); DeleteEntity(butt) end end) end
        clear()
    end
end

local function drag(n)
    local clip = n.a.puffs[math.random(#n.a.puffs)]
    local ms, out = length(clip, 6000), false
    ui({ off = true })
    asset(n.i.fx)
    if not run(n, clip, ONCE) then clear() return end
    if not pass(n, ms - 150, function(t) if not out and t > ms * n.i.when then out = true; n.breathe() end end) then return end
    n.left = n.left - 1
    TriggerServerEvent('sb_smokes:puff')
    if Config.Stamina then
        local me = PlayerPedId()
        Citizen.InvokeNative(0xC6258F41D86676E0, me, 1, math.floor(math.min(100, GetAttributeCoreValue(me, 1) + n.i.stamina)))           -- _SET_ATTRIBUTE_CORE_VALUE
    end
    if n.left <= 0 then tip(n.i.last); return putAway(n) end
    run(n, n.a.base, LOOP)
    show(n)
end

local function smoke(kind)
    local i, me = Config.Items[kind], PlayerPedId()
    local a = not yes(IsPedMale(me)) and i.female or i.male
    local n = { kind = kind, i = i, a = a, left = i.puffs, used = {} }
    now, ending = n, false
    TriggerEvent('sb_gather:tool')                       -- an axe in hand goes away first
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    asset(i.fx)
    function n.breathe()                                 -- a breath of smoke, or the spit, that everybody sees
        if not asset(i.fx) then return end
        UseParticleFxAsset(i.fx)
        StartNetworkedParticleFxNonLoopedOnEntity(i.breath, PlayerPedId(), 0.0, 0.16, 0.66, 0.0, 0.0, 0.0, 1.0, false, false, false)
    end
    n.prop = make(i.prop)
    if now ~= n then if there(n.prop) then DeleteEntity(n.prop) end return end
    if not n.prop then tip('That did not work. Try again in a moment.'); TriggerServerEvent('sb_smokes:done', n.left); return clear() end
    -- lighting up, or a pinch out of the tin
    local step = 0
    if i.tin then SetEntityVisible(n.prop, false) end
    if not a.steps or i.tin then hold(n.prop, a.hold) end
    if a.light and run(n, a.light, ONCE) then
        local fine = pass(n, a.lightTime, function(t)
            local s = a.steps and a.steps[step + 1]
            if s and t >= s[1] then step = step + 1; hold(n.prop, { s[2], s[3], s[4], s[5], s[6], s[7], s[8] }) end
            if i.tin then SetEntityVisible(n.prop, t > a.tinFrom and t < a.tinTo) end
        end)
        if not fine then return end
    end
    if i.tin then SetEntityAsMissionEntity(n.prop, true, true); DeleteEntity(n.prop); n.prop = nil
    else
        hold(n.prop, a.hold)
        if asset(i.fx) then
            UseParticleFxAsset(i.fx)
            n.fx = StartNetworkedParticleFxLoopedOnEntity(i.smoke, n.prop, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, false, false, false)
        end
    end
    run(n, a.base, LOOP)
    show(n)
    local lost, began = 0, GetGameTimer()
    while now == n do
        Wait(0)
        for _, c in ipairs(MUTED) do DisableControlAction(0, c, true) end
        me = PlayerPedId()
        if not fit(me) or drinking(me) then clear() break end
        if armed(me) and GetGameTimer() - began > 1500 then clear() break end                                 -- drew a gun: it is thrown away
        local free = not yes(IsNuiFocused()) and not yes(IsPauseMenuActive())
        if free and (yes(IsRawKeyPressed(KEY_F)) or yes(IsControlJustPressed(0, 0x3B24C470))) then putAway(n)
        elseif free and (yes(IsDisabledControlJustPressed(0, LMB)) or yes(IsRawKeyPressed(MOUSE))) then drag(n)
        elseif not yes(IsEntityPlayingAnim(me, a.base[1], a.base[2], 3)) then
            if lost == 0 then lost = GetGameTimer() elseif GetGameTimer() - lost > 2500 then lost = 0; run(n, a.base, LOOP) end     -- something else was playing
        else lost = 0 end
    end
end

RegisterNetEvent('sb_smokes:ask', function(id)           -- the server asks before it takes the item
    local me, no = PlayerPedId(), nil
    if now then no = 'Finish what you have first.'
    elseif not fit(me) or drinking(me) then no = 'You can\'t do that now.' end
    if no then tip(no) end
    TriggerServerEvent('sb_smokes:answer', id, no == nil)
end)
RegisterNetEvent('sb_smokes:start', function(kind)
    if not Config.Items[kind] or now then return end
    local ok, err = pcall(smoke, kind)
    if not ok then print('[sb_smokes] ' .. tostring(err)); clear() end
end)
AddEventHandler('sb_smokes:stop', function() if now then clear() end end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then clear() end end)

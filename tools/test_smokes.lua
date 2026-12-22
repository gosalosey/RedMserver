-- Runs the real server and client of sb_smokes in a pretend game.   lua tools/test_smokes.lua <list of the game's animations>
local D = 'E:/VORPCore-Fivem/server-data/resources/[addons]/sb_smokes/'
local n, bad = 0, 0
local function ok(c, m) n = n + 1; if not c then bad = bad + 1; print('FAIL ' .. m) end end
local clock, threads = 0, {}
local function go(f, ...) local co = coroutine.create(f); local g, w = coroutine.resume(co, ...); assert(g, w); if coroutine.status(co) ~= 'dead' then threads[#threads + 1] = { co = co, at = clock + math.max(w or 0, 10) } end end
local function run(ms)
    local till = clock + ms
    while clock < till do
        clock = clock + 10
        local due = {}
        for i = #threads, 1, -1 do if threads[i].at <= clock then due[#due + 1] = table.remove(threads, i) end end
        for _, t in ipairs(due) do local g, w = coroutine.resume(t.co); assert(g, w); if coroutine.status(t.co) ~= 'dead' then t.at = clock + math.max(w or 0, 10); threads[#threads + 1] = t end end
    end
end
local bag, usable, tips, ui, props, shown, fx, clips, keys, me = {}, {}, {}, nil, {}, {}, {}, {}, {}, { male = true, core = 50 }
local ps, current, breaths = 0, nil, {}
local function env()
    local E = setmetatable({ H = {} }, { __index = _G })
    E.GetGameTimer = function() return clock end
    E.Wait = function(ms) coroutine.yield(ms) end
    E.SetTimeout = function(ms, f) go(function() coroutine.yield(ms); f() end) end
    E.GetCurrentResourceName = function() return 'sb_smokes' end
    E.RegisterNetEvent = function(k, f) E.H[k] = f end; E.AddEventHandler = E.RegisterNetEvent
    E.exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function(a, b) tips[#tips + 1] = type(a) == 'string' and a or b end } end },
        vorp_inventory = { registerUsableItem = function(_, k, f) usable[k] = f end, closeInventory = function() end, canCarryItem = function() return true end,
            subItemById = function(_, _, id) if (bag[id] or 0) < 1 then return false end bag[id] = bag[id] - 1 return true end, addItem = function(_, _, k, c) bag[k] = (bag[k] or 0) + c end } }
    return E
end
local S, C = env(), env()
S.TriggerClientEvent = function(k, _, ...) go(C.H[k], ...) end
C.TriggerServerEvent = function(k, ...) S.source = 1; go(S.H[k], ...) end
C.TriggerEvent = function(k) if k == 'sb_gather:tool' then me.tool = nil end end
local function no() return false end
for _, k in ipairs { 'SetCurrentPedWeapon', 'RequestAnimDict', 'RemoveAnimDict', 'RequestModel', 'SetModelAsNoLongerNeeded', 'SetEntityCollision', 'RequestNamedPtfxAsset', 'SetEntityVelocity', 'DisableControlAction', 'UseParticleFxAsset', 'SetEntityAsMissionEntity' } do C[k] = no end
for _, k in ipairs { 'HasAnimDictLoaded', 'IsModelValid', 'HasModelLoaded', 'HasNamedPtfxAssetLoaded' } do C[k] = function() return 1 end end
for _, k in ipairs { 'IsEntityDead', 'IsPedRagdoll', 'IsPedSwimming', 'IsPedClimbing', 'IsPedFalling', 'IsNuiFocused', 'IsPauseMenuActive' } do C[k] = function() return me[k] and 1 or 0 end end
C.joaat = function(s) return #s * 7 + s:byte(1) end
C.PlayerPedId = function() return 1 end; C.IsPedMale = function() return me.male and 1 or 0 end
C.GetEntityCoords = function() return { x = 0, y = 0, z = 0 } end; C.GetEntityBoneIndexByName = function() return 5 end
C.CreateObject = function() ps = ps + 1; props[ps + 100] = 'free'; return ps + 100 end
C.DoesEntityExist = function(e) return props[e] and 1 or 0 end; C.DeleteEntity = function(e) props[e] = nil; shown[e] = nil end
C.AttachEntityToEntity = function(e) assert(props[e]); props[e] = 'held' end; C.DetachEntity = function(e) props[e] = 'free' end
C.SetEntityVisible = function(e, v) shown[e] = v end
C.GetAnimDuration = function() return 4.0 end
C.TaskPlayAnim = function(_, d, a, _, _, _, flag) clips[d .. ' ' .. a] = true; current = d .. ' ' .. a; assert(flag & 24 == 24, 'upper body') end
C.IsEntityPlayingAnim = function(_, d, a) return current == d .. ' ' .. a and 1 or 0 end
C.StopAnimTask, C.ClearPedSecondaryTask = no, function() current = nil end
C.StartNetworkedParticleFxLoopedOnEntity = function(k, e) assert(props[e]); fx[#fx + 1] = k; return #fx end; C.StopParticleFxLooped = function(h) assert(fx[h]); fx[h] = false end
C.StartNetworkedParticleFxNonLoopedOnEntity = function(k) breaths[#breaths + 1] = k end
C.GetCurrentPedWeapon = function() return 1, me.gun and 999 or C.joaat('WEAPON_UNARMED') end
C.GetAttributeCoreValue = function() return me.core end
C.Citizen = { InvokeNative = function(h, _, _, v) if h == 0xC6258F41D86676E0 then assert(math.type(v) == 'integer'); me.core = v elseif h == 0xEC7E480FF8BD0BED then return me.coffee and 1 or 0 end end }
C.IsRawKeyPressed = function(k) local v = keys[k]; keys[k] = nil; return v and 1 or 0 end
C.IsControlJustPressed, C.IsDisabledControlJustPressed = no, no
C.SendNUIMessage = function(m) ui = not m.off and m or nil end
for _, E in ipairs { S, C } do assert(loadfile(D .. 'config.lua', 't', E))(); assert(loadfile(D .. (E == S and 'server.lua' or 'client.lua'), 't', E))() end
local function use(k) usable[k]({ source = 1, item = { id = k } }) end
local function live() local c = 0; for _ in pairs(props) do c = c + 1 end return c end
local function lit() for _, h in ipairs(fx) do if h then return true end end return false end
local CLICK, F = 0x01, 0x46
for _, male in ipairs { true, false } do me.male = male
    for kind, i in pairs(C.Config.Items) do
        local w = kind .. (male and ' (him)' or ' (her)')
        bag[kind], me.core, me.tool = 5, 50, 'axe'; use(kind); run(20)
        ok(bag[kind] == 4 and live() == 1 and not me.tool, w .. ' taken and in hand'); ok(not ui, w .. ' no keys while lighting')
        use(kind); run(50); ok(bag[kind] == 4 and tips[#tips]:find('Finish'), w .. ' one at a time')
        if i.tin then ok(not shown[ps + 100], 'tin hidden'); run(4000); ok(shown[ps + 100], 'tin shown') end
        run(13000); ok(ui and ui.left == i.puffs and ui.verb == i.verb, w .. ' ready'); ok(live() == (i.tin and 0 or 1) and lit() == not i.tin, w .. ' smoking')
        for d = 1, i.puffs do
            local b = #breaths; keys[CLICK] = true; run(500); ok(not ui, w .. ' busy'); run(4000)
            ok(#breaths == b + 1, w .. ' breathes out'); if d < i.puffs then ok(ui.left == i.puffs - d, w .. ' counts ' .. d) end
        end
        ok(me.core > 50 and me.core <= 100, w .. ' stamina'); ok(tips[#tips] == i.last, w .. ' finished'); run(16000)
        ok(live() == 0 and not lit() and not ui and not current, w .. ' tidy'); ok(bag[kind] == 4, w .. ' used up')
        use(kind); run(14000); keys[CLICK] = true; run(5000); keys[F] = true; run(16000); ok(live() == 0 and not ui and bag[kind] == 3, w .. ' put away half done')
        use(kind); run(14000); keys[F] = true; run(16000); ok(live() == 0 and bag[kind] == 3 and tips[#tips]:find('satchel'), w .. ' untouched one comes back')
        S.source = 1; S.H['sb_smokes:done'](i.puffs); ok(bag[kind] == 3, w .. ' but only once')
    end
end
for _, why in ipairs { 'IsEntityDead', 'IsPedSwimming', 'IsPedRagdoll', 'coffee', 'gun' } do
    bag.cigar = 1; use('cigar'); run(9000); ok(ui, why .. ' before'); me[why] = true; run(300); ok(not ui and live() == 0 and not lit(), why .. ' ends it');
    if why ~= 'gun' then bag.cigar = 1; use('cigar'); run(100); ok(bag.cigar == 1, why .. ' refuses') end
    me[why] = nil
end
bag.cigarette = 1; use('cigarette'); run(9000); current = 'eating'; run(4000); ok(current:find('smoking'), 'back to it after a bite')
me.IsNuiFocused = true; keys[CLICK] = true; run(300); ok(ui and ui.left == 8, 'no drag while clicking in a window'); me.IsNuiFocused = nil; keys = {}
C.H['sb_smokes:stop'](); ok(live() == 0 and not ui, 'an axe ends it'); run(100)
bag.cigar = 0; use('cigar'); run(500); ok(live() == 0, 'none left, nothing happens')
if arg[1] then                                          -- does the game know every clip?
    local known, d = {}, nil
    for _, f in ipairs(arg) do for l in io.lines(f) do d = l:match('%["(.-)"%]') or d; local a = l:match('^%s+"(.-)"'); if a and d then known[d .. ' ' .. a] = true end end end
    for c in pairs(clips) do ok(known[c], 'not in the list of animations: ' .. c) end
end
print(bad == 0 and ('all %d checks passed'):format(n) or ('%d of %d FAILED'):format(bad, n)); os.exit(bad == 0)

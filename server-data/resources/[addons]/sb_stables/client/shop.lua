-- At the stable (client): the stable hand, the window and the animal or wagon on show.
local N = Citizen.InvokeNative
local INT = Citizen.ResultAsInteger()
local here, open = nil, false           -- the stable we stand at / the window is open
local show = { n = 0 }                  -- what is on show: { ent, kind, model, gear, turn, dist }
local cam
local waiting, reqId = {}, 0
local blips, hands = {}, {}

local function ask(what, data)          -- to the server and back -> { ok, msg, state, id }
    reqId = reqId + 1
    local id, p = reqId, promise.new()
    waiting[id] = p
    TriggerServerEvent('sb_stables:do', what, data or {}, id)
    SetTimeout(10000, function() if waiting[id] then waiting[id] = nil; p:resolve({ ok = false, msg = 'The stable hand did not answer. Try again.' }) end end)
    return Citizen.Await(p)
end
RegisterNetEvent('sb_stables:done', function(id, ok, msg, state, made)
    local p = id and waiting[id]
    if not p then return end
    waiting[id] = nil
    p:resolve({ ok = ok, msg = msg, state = state, id = made })
end)

---------------------------------------------------------------------------
-- on show
---------------------------------------------------------------------------
local function clearShow()
    show.n = show.n + 1                                  -- anything still loading gives up
    local e = show.ent
    show.ent = nil
    if e and DoesEntityExist(e) then if show.kind == 'wagon' then DeleteVehicle(e) else DeletePed(e) end end
end
-- a flat, open piece of ground outside, near the stable: nothing overhead, no walls or fences around
local SOLID = 1 + 16 + 256                               -- buildings, objects, plants
local function probe(x1, y1, z1, x2, y2, z2)
    local _, hit, p = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(x1, y1, z1, x2, y2, z2, SOLID, PlayerPedId(), 7))
    return (hit == 1 or hit == true) and p or nil
end
local function openGround(door, x, y, clear, road)       -- -> height of the ground, when it is good
    local top = door[3] + 30.0
    local g = probe(x, y, top, x, y, door[3] - 10.0)
    if not g or g.z > door[3] + 1.5 or g.z < door[3] - 5.0 then return nil end                                   -- a roof or a tree, or too far down
    if not road and IsPointOnRoad(x, y, g.z, 0) then return nil end
    local wet, level = GetWaterHeight(x, y, g.z + 2.0)
    if wet and level and level > g.z - .1 then return nil end
    for i = 0, 11 do
        local c, s = math.cos(math.rad(i * 30)), math.sin(math.rad(i * 30))
        for _, h in ipairs({ .6, 1.5 }) do if probe(x, y, g.z + h + .3, x + c * clear, y + s * clear, g.z + h + .3) then return nil end end
        local near = probe(x + c * 1.8, y + s * 1.8, top, x + c * 1.8, y + s * 1.8, door[3] - 10.0)
        if not near or math.abs(near.z - g.z) > .3 then return nil end
        local out = probe(x + c * clear * .8, y + s * clear * .8, top, x + c * clear * .8, y + s * clear * .8, door[3] - 10.0)
        if not out or math.abs(out.z - g.z) > 1.0 then return nil end
    end
    return g.z
end
local function findStage(stable)                         -- kept once found
    if stable.stage then return stable.stage end
    if stable.show then                                  -- chosen by hand, often at the height of a person: down to the ground
        local x, y, z = table.unpack(stable.show)
        local g = probe(x, y, z + 1.0, x, y, z - 3.0)
        if not g then return { x, y, z - 1.0 } end       -- not loaded yet: look again next time
        stable.stage = { x, y, g.z }
        return stable.stage
    end
    local d, n = stable.door, 0
    for _, try in ipairs({ { 6.5, false }, { 5.2, false }, { 5.2, true }, { 4.2, true } }) do
        for r = 10, 46, 3 do
            for i = 0, 23 do
                local a = math.rad(i * 15)
                local x, y = d[1] + math.cos(a) * r, d[2] + math.sin(a) * r
                local z = openGround(d, x, y, try[1], try[2])
                if z then stable.stage = { x, y, z }; return stable.stage end
                n = n + 1
                if n % 30 == 0 then Wait(0) end
            end
        end
    end
end
-- the camera stands on the side `look` is on; when a wall is close there, on the side with the most room
local VIEW = { horse = { dist = 4.8, near = 2.2, far = 9.0, size = 2.1, up = 1.15 }, wagon = { dist = 8.0, near = 4.5, far = 14.0, size = 3.4, up = 1.3 } }
local function spot()
    local wagon, g, d, v = show.kind == 'wagon', show.stage, here.door, VIEW[show.kind] or VIEW.horse
    if g then return g, { g[1] * 2 - d[1], g[2] * 2 - d[2] }, v end                                              -- outside: seen with the stable behind it
    return wagon and here.wagon or here.horse, wagon and here.wagonLook or here.look, v
end
local function room(mid, angle, want)                    -- how far back there is before a wall
    local up = show.pitch or .16
    local flat = want * math.cos(up)
    local to = vector3(mid.x + math.cos(angle) * flat, mid.y + math.sin(angle) * flat, mid.z + want * math.sin(up))
    local _, hit, p = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(mid.x, mid.y, mid.z, to.x, to.y, to.z, SOLID, 0, 7))
    if hit == 1 or hit == true then return math.max(1.6, math.min(want, #(p - mid) - .25)), to end
    return want, to
end
local function pickSide()                                -- sets show.angle -> how many degrees away from the usual side
    local s, l, v = spot()
    local mid, base = vector3(s[1], s[2], s[3] + v.up), math.atan(l[2] - s[2], l[1] - s[1])
    local best, off = -1e9, 0
    for _, d in ipairs({ 0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90, 120, -120, 150, -150, 180 }) do
        local score = room(mid, base + math.rad(d), v.dist) - math.abs(d) * .006
        if score > best + 1e-6 then best, off = score, d end
    end
    show.angle = base + math.rad(off)
    return off
end
local function frame()
    if not cam or not here then return end
    if not show.angle then pickSide() end
    local s, _, v = spot()
    local mid, want = vector3(s[1], s[2], s[3] + v.up), show.dist or v.dist
    local free, to = room(mid, show.angle, want)
    local at = mid + (to - mid) * (free / want)
    -- no room to go further back: a wider view shows as much
    local fov = math.max(30.0, math.min(85.0, math.deg(2 * math.atan(v.size * want / v.dist / free))))
    local side = free * math.tan(math.rad(fov / 2)) * .72                      -- the window covers the left: stand right of the middle
    SetCamCoord(cam, at.x, at.y, at.z)
    SetCamFov(cam, fov)
    PointCamAtCoord(cam, mid.x + math.sin(show.angle) * side, mid.y - math.cos(show.angle) * side, mid.z - .05)
end
local function stats(model, level)
    local hash, p, t = joaat(model), Rules.perks(level or 1), {}
    for i, v in ipairs({ { 'Speed', 5, p.speed }, { 'Acceleration', 6, p.accel }, { 'Handling', 4, p.handling }, { 'Health', 0, p.health }, { 'Stamina', 1, p.stamina } }) do
        t[i] = { v[1], N(0x958DD43D41F89A47, hash, v[2], INT) or 0, v[3] }                                      -- GET_DEFAULT_ATTRIBUTE_RANK
    end
    return t
end
local function preview(d)
    if not open or not here then return end
    clearShow()
    local n = show.n
    local hash = Horse.load(d.model)
    if not hash or n ~= show.n or not open then return end
    local wagon = d.kind == 'wagon'
    if show.kind ~= d.kind or not show.turn then
        show.kind, show.dist, show.pitch = d.kind, nil, nil
        local off = pickSide()
        show.turn = (show.stage and math.deg(show.angle) - 20.0 or (spot())[4] + off) % 360.0                    -- side on, its head a little towards you
    end
    local s = spot()
    show.model = d.model
    local e
    if wagon then e = CreateVehicle(hash, s[1], s[2], s[3], show.turn, false, true, true, true)
    else e = CreatePed(hash, s[1], s[2], s[3], show.turn, false, true, true, true) end
    local till = GetGameTimer() + 3000
    while not DoesEntityExist(e) and GetGameTimer() < till do Wait(0) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(e) then return end
    if n ~= show.n or not open then if wagon then DeleteVehicle(e) else DeletePed(e) end return end
    show.ent, show.gear = e, {}
    SetEntityInvincible(e, true)
    if not wagon then
        for cat, h in pairs(d.gear or {}) do show.gear[cat] = h end
        Horse.dress(e, d.gender, show.gear)
        SetBlockingOfNonTemporaryEvents(e, true)
        N(0x6585D955A68452A5, e)                                                                                 -- clean
    end
    N(0x9587913B9E772D29, e, true)                                                                               -- on the ground
    FreezeEntityPosition(e, true)
    if show.stage then SetEntityCollision(e, false, false) end                                                   -- people passing by walk on
    frame()
    if not wagon then SendNUIMessage({ action = 'stats', model = d.model, stats = stats(d.model, d.level) }) end
end
local function try(cat, hash)                            -- tack held up against the horse on show
    local e = show.ent
    if not e or show.kind ~= 'horse' or not DoesEntityExist(e) or type(cat) ~= 'string' then return end
    local was = show.gear[cat]
    if was and was ~= hash then Horse.takeOff(e, was) end
    show.gear[cat] = hash
    if hash then Horse.wear(e, hash) end
end

---------------------------------------------------------------------------
-- the window
---------------------------------------------------------------------------
local function catalog(stable)
    local c = { horses = {}, wagons = {}, tack = {}, levels = Config.Levels, supplies = Config.Supplies, cashRate = Config.Trade.cash, maxHorses = Config.MaxHorses, maxWagons = Config.MaxWagons, vet = Config.VetPrice }
    local key = Rules.stock(stable)
    for _, h in ipairs(Catalog.horses) do
        local e = Rules.horse[h[1]:lower()]
        if e.at[key] then c.horses[#c.horses + 1] = { model = e.model, breed = e.breedName, coat = e.coat, kind = e.kind, note = e.note, price = e.price, rare = e.rare } end
    end
    for _, w in ipairs(Config.Wagons) do
        local e = Rules.wagon[w[1]:lower()]
        if e.at[key] then c.wagons[#c.wagons + 1] = { model = e.model, name = e.name, price = e.price, cargo = e.cargo } end
    end
    for _, t in ipairs(Catalog.tack) do c.tack[#c.tack + 1] = { key = t.key, label = t.label, items = t.items } end
    return c
end
local function close()
    if not open then return end
    open, Horse.shopping = false, false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    clearShow()
    show.kind, show.dist, show.turn, show.angle, show.pitch, show.stage = nil, nil, nil, nil, nil, nil
    if cam then RenderScriptCams(false, false, 0, true, true, 0); DestroyCam(cam, true); cam = nil end
    FreezeEntityPosition(PlayerPedId(), false)
    DisplayRadar(true)
end
local function openShop(stable)
    if open then return end
    local r = ask('open')
    if not r.ok or not r.state then return Horse.tip(r.msg or 'The stable is closed for a moment. Try again.') end
    local stage = findStage(stable)
    if open or here ~= stable then return end
    show.stage = stage
    open, Horse.shopping = true, true
    FreezeEntityPosition(PlayerPedId(), true)
    DisplayRadar(false)
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    show.kind = 'horse'
    frame()
    SetCamActive(cam, true)
    RenderScriptCams(true, not stage, 700, true, true, 0)
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'open', stable = stable.name, catalog = catalog(stable), state = r.state })
    CreateThread(function()                              -- a warm light on whatever is on show
        while open do
            Wait(0)
            local s, a = spot(), show.angle or 0.0
            N(0xD2D9E04C0DF927F4, s[1] + 0.0, s[2] + 0.0, s[3] + 3.5, 255, 220, 175, 11.0, 6.0)                  -- DRAW_LIGHT_WITH_RANGE
            N(0xD2D9E04C0DF927F4, s[1] + math.cos(a) * 3.5, s[2] + math.sin(a) * 3.5, s[3] + 2.2, 255, 232, 205, 9.0, 5.0)      -- and from where you look
            if IsEntityDead(PlayerPedId()) then close() end
        end
    end)
end

RegisterNUICallback('close', function(_, cb) cb('ok'); close() end)
RegisterNUICallback('preview', function(d, cb) cb('ok'); preview(d) end)
RegisterNUICallback('clear', function(_, cb) cb('ok'); clearShow() end)
RegisterNUICallback('try', function(d, cb) cb('ok'); try(d.cat, d.hash and math.tointeger(d.hash) or nil) end)
RegisterNUICallback('turn', function(d, cb)
    cb('ok')
    if show.ent and DoesEntityExist(show.ent) then show.turn = ((show.turn or 0.0) + (tonumber(d.by) or 0.0)) % 360.0; SetEntityHeading(show.ent, show.turn + 0.0) end
    local up = tonumber(d.up) or 0
    if up ~= 0 then show.pitch = math.max(-.1, math.min(1.2, (show.pitch or .16) + up)); frame() end
end)
RegisterNUICallback('zoom', function(d, cb)
    cb('ok')
    local v = VIEW[show.kind] or VIEW.horse
    show.dist = math.max(v.near, math.min(v.far, (show.dist or v.dist) + (tonumber(d.by) or 0) * .4))
    frame()
end)
RegisterNUICallback('do', function(d, cb)
    if not open or type(d.what) ~= 'string' then return cb({ ok = false }) end
    cb(ask(d.what, d.data))
end)
RegisterNUICallback('bring', function(d, cb)             -- choose it and have it brought to the door
    if not open then return cb({ ok = false }) end
    local r = ask('active', { id = d.id })
    cb(r)
    if r.ok then close(); Wait(600); Horse.call(d.kind == 'wagon' and 'wagon' or 'horse') end
end)
RegisterNetEvent('sb_stables:refresh', function()
    if not open then return end
    Wait(400)
    local r = ask('open')
    if open and r.state then SendNUIMessage({ action = 'state', state = r.state }) end
end)

---------------------------------------------------------------------------
-- the stables on the map and at the door
---------------------------------------------------------------------------
local group = GetRandomIntInRange(0, 0xffffff)
local prompt
local function inReach(s, r) return #(GetEntityCoords(PlayerPedId()) - vector3(s.door[1], s.door[2], s.door[3])) < r end
CreateThread(function()
    prompt = UiPromptRegisterBegin()
    UiPromptSetControlAction(prompt, Config.Keys.stable)
    UiPromptSetText(prompt, VarString(10, 'LITERAL_STRING', 'Horses, tack and wagons'))
    UiPromptSetEnabled(prompt, true); UiPromptSetVisible(prompt, true)
    UiPromptSetStandardMode(prompt, true)
    UiPromptSetGroup(prompt, group, 0)
    UiPromptRegisterEnd(prompt)
    for _, s in ipairs(Config.Stables) do
        if s.open ~= false then
            local b = N(0x554D9D53F696D002, 1664425300, s.door[1], s.door[2], s.door[3])                         -- _BLIP_ADD_FOR_COORDS
            SetBlipSprite(b, Config.BlipSprite, true)
            N(0x9CB1A1623062F402, b, s.name)
            blips[#blips + 1] = b
        end
    end
    while true do
        local sleep = 800
        if not open then
            here = nil
            for i, s in ipairs(Config.Stables) do
                if s.open ~= false then
                    local near = inReach(s, 60.0)
                    if near and not hands[i] then
                        local hash = Horse.load(Config.NpcModel)
                        if hash then
                            local p = CreatePed(hash, s.npc[1], s.npc[2], s.npc[3], s.npc[4], false, true, true, true)
                            N(0x283978A15512B2FE, p, true)
                            SetEntityCanBeDamaged(p, false); SetEntityInvincible(p, true)
                            SetBlockingOfNonTemporaryEvents(p, true)
                            FreezeEntityPosition(p, true)
                            SetModelAsNoLongerNeeded(hash)
                            hands[i] = p
                        end
                    elseif hands[i] and not inReach(s, 90.0) then DeletePed(hands[i]); hands[i] = nil end
                    if near and inReach(s, 2.5) then here = s end
                end
            end
            if here and not IsNuiFocused() and not IsEntityDead(PlayerPedId()) and not IsPedOnMount(PlayerPedId()) and not IsPedInAnyVehicle(PlayerPedId(), false) then
                sleep = 0
                UiPromptSetActiveGroupThisFrame(group, VarString(10, 'LITERAL_STRING', here.name), 0, 0, 0, 0)
                if UiPromptHasStandardModeCompleted(prompt, 0) then openShop(here); Wait(500) end
            end
        end
        Wait(sleep)
    end
end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    if open then close() end
    for _, p in pairs(hands) do DeletePed(p) end
    for _, b in ipairs(blips) do RemoveBlip(b) end
    UiPromptDelete(prompt)
end)

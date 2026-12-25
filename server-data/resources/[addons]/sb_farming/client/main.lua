-- Farming (client): draws garden plots (mounded beds and plants, spawned here only), places a plot from its item
-- (a see-through copy follows where you look), and G at a plot opens its screen.
local plots, spawned = {}, {}            -- id -> info from the server; id -> { beds = {}, plants = {}, veg = {}, sig }
local placing, uiOpen = false, false
local function Yes(v) return v == true or v == 1 end
local K = { ENTER = 0xC7B5340A, BACK = 0x156F7119, WHEEL_UP = 0xCC1075A7, WHEEL_DOWN = 0xFD0F0C2C, WHEEL_UP2 = 0xF78D7337, WHEEL_DOWN2 = 0xD0842EDF,
    ATTACK = 0x07CE1E61, AIM = 0xF84FA74F, MELEE = 0xB2F377E8, G = 0x760A9C6F }
local BLOCK = { K.ENTER, K.BACK, K.WHEEL_UP, K.WHEEL_DOWN, K.WHEEL_UP2, K.WHEEL_DOWN2, K.ATTACK, K.AIM, K.MELEE }
local VK_G = 0x47
local PLANTS_VEG = 1 + 2 + 4 + 8 + 16 + 32 + 256
local function tapped(k) return Yes(IsDisabledControlJustPressed(0, k)) or Yes(IsControlJustPressed(0, k)) end
local function tip(msg, ms) TriggerEvent('vorp:TipRight', msg, ms or 4000) end

local function rotate(x, y, h) local r = math.rad(h) return x * math.cos(r) - y * math.sin(r), x * math.sin(r) + y * math.cos(r) end
local function spotOff(size, i) local col, row = (i - 1) % size, (i - 1) // size return col - (size - 1) / 2, row - (size - 1) / 2 end
local function load(name)
    local h = joaat(name)
    if not Yes(IsModelValid(h)) then return nil end
    RequestModel(h)
    local till = GetGameTimer() + 4000
    while not Yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(10) end
    return h
end
local heights = {}
local function heightOf(h)
    if not heights[h] then local mn, mx = GetModelDimensions(h) heights[h] = (mn and mx) and math.max(0.1, mx.z - mn.z) or 0.6 end
    return heights[h]
end
-- crop models are whole patches, often wider than their 1 m spot: line them up with the rows and slide them in
-- so that every bit of the plant stays inside the fence (returns the plot-local spot for the model's origin and its heading)
local dims = {}
local function fitSpot(h, ox, oy, p, i)
    local flip = i % 2 == 0                            -- every other plant turned round, for a less copied look
    local hd = p.h + (flip and 180 or 0)
    if not h then return ox, oy, hd end
    if not dims[h] then local mn, mx = GetModelDimensions(h) dims[h] = (mn and mx) and { mn.x, mx.x, mn.y, mx.y } or { -0.4, 0.4, -0.4, 0.4 } end
    local d = dims[h]
    local x0, x1, y0, y1 = d[1], d[2], d[3], d[4]
    if flip then x0, x1, y0, y1 = -d[2], -d[1], -d[4], -d[3] end
    local cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
    local R = p.size / 2 + Config.Fence.gap - 0.2      -- inside the fence, with a little room
    local function clamp(v, half) if half >= R then return 0 end return math.max(-R + half, math.min(R - half, v)) end
    local wx, wy = clamp(ox, hx), clamp(oy, hy)        -- where the middle of the plant goes
    return wx - cx, wy - cy, hd
end
-- a crop too wide for the fence: use the first of its narrower models (config `alts`) that fits, else the narrowest
local picked = {}
local function fits(c, size)
    local key = c.plant .. ':' .. size
    if picked[key] then return picked[key] end
    local R = size / 2 + Config.Fence.gap - 0.2
    local best, bw = c.plant, nil
    for _, name in ipairs({ c.plant, table.unpack(c.alts or {}) }) do
        local h = load(name)
        if h then
            local mn, mx = GetModelDimensions(h)
            local w = (mn and mx) and math.max(mx.x - mn.x, mx.y - mn.y) or 1.0
            if w <= 2 * R then best = name break end
            if not bw or w < bw then best, bw = name, w end
        end
    end
    picked[key] = best
    return best
end
local function obj(name, x, y, z, hd, solid)
    local h = load(name)
    if not h then return nil end
    local o = CreateObjectNoOffset(h, x, y, z, false, false, false, false)
    if not o or o == 0 then return nil end
    SetEntityHeading(o, hd + 0.0)
    FreezeEntityPosition(o, true)
    if not solid then SetEntityCollision(o, false, false) end
    SetModelAsNoLongerNeeded(h)
    return o, h
end
local function del(e) if e and DoesEntityExist(e) then DeleteObject(e) end end
local function groundZ(x, y, z)
    local ok, gz = GetGroundZFor_3dCoord(x, y, z + 2.0, false)
    if Yes(ok) and gz and gz ~= 0 then return gz end
end

---------------------------------------------------------------------------
-- drawing a plot
---------------------------------------------------------------------------
-- the model for a plant by how far along it is (it rises out of the bed as it grows)
local function look(c, g)
    if g < 0.25 then return Config.Sprout, 0.4 + 0.6 * g / 0.25 end
    if c.young and g < 0.6 then return c.young, 0.5 + 0.5 * (g - 0.25) / 0.35 end
    if c.fruit then return c.plant, 0.5 + 0.5 * g end
    return c.plant, (c.young and 0.65 or 0.35) + (c.young and 0.35 or 0.65) * math.min(1, (g - (c.young and 0.6 or 0.25)) / (c.young and 0.4 or 0.75))
end
local function clearPlants(e) for _, o in pairs(e.plants) do del(o.e) del(o.f) end e.plants = {} end
local function despawn(id)
    local e = spawned[id]
    if not e then return end
    clearPlants(e)
    for _, b in pairs(e.beds) do del(b) end
    for _, g in pairs(e.ground) do del(g) end
    for _, f in ipairs(e.fence) do del(f) end
    for _, v in ipairs(e.veg) do Citizen.InvokeNative(0x9CF1836C03FB67A2, v, 0) end
    spawned[id] = nil
end
local function sigOf(p) local t = { p.wet and 'w' or 'd' } for i, s in ipairs(p.slots) do t[#t + 1] = s and (s.crop .. s.g) or '-' end return table.concat(t, ',') end
local function draw(p)
    local e = spawned[p.id]
    if not e then
        e = { beds = {}, plants = {}, veg = {}, ground = {}, fence = {} }
        spawned[p.id] = e
        -- the little picket fence round the worked ground: sections along each side, a post at each corner
        local r = p.size / 2 + Config.Fence.gap
        local k = math.ceil(2 * r)
        local function at(lx, ly) local dx, dy = rotate(lx, ly, p.h) local x, y = p.x + dx, p.y + dy return x, y, groundZ(x, y, p.z) or p.z end
        for s = 0, k - 1 do
            local t = -r + (s + .5) * (2 * r / k)
            for _, side in ipairs({ { t, -r, 0 }, { -t, r, 180 }, { -r, -t, 270 }, { r, t, 90 } }) do
                local x, y, z = at(side[1], side[2])
                e.fence[#e.fence + 1] = obj(Config.Fence.section, x, y, z, p.h + side[3])
            end
        end
        for _, c in ipairs({ { -r, -r }, { r, -r }, { r, r }, { -r, r } }) do local x, y, z = at(c[1], c[2]) e.fence[#e.fence + 1] = obj(Config.Fence.post, x, y, z, p.h) end
        local r = p.size / 2
        local function cull(x, y, z, rad) e.veg[#e.veg + 1] = Citizen.InvokeNative(0xFA50F79257745E74, x + 0.0, y + 0.0, z + 0.0, rad + 0.0, 1, PLANTS_VEG, 0, Citizen.ResultAsInteger()) end
        cull(p.x, p.y, p.z, r * 1.42 + 0.8)
        for i = 1, p.size * p.size do local ox, oy = spotOff(p.size, i) local dx, dy = rotate(ox, oy, p.h) cull(p.x + dx, p.y + dy, p.zs[i] or p.z, 1.2) end
    end
    local sig = sigOf(p)
    if e.sig == sig then return end
    e.sig = sig
    local bed = (p.wet and Config.Row.wet or Config.Row.dry):format(p.size)
    local soil = p.wet and Config.Ground.wet or Config.Ground.dry
    if e.groundModel ~= soil then                      -- worked ground filling the fence, one 1 m tile at a time
        for _, g in pairs(e.ground) do del(g) end
        e.ground = {}
        local m = p.size + 2                             -- reaches right out to the fence
        for a = 0, m - 1 do
            for b = 0, m - 1 do
                local lx, ly = a - (m - 1) / 2, b - (m - 1) / 2
                local dx, dy = rotate(lx, ly, p.h)
                local x, y = p.x + dx, p.y + dy
                e.ground[#e.ground + 1] = obj(soil, x, y, (groundZ(x, y, p.z) or p.z) - 0.01, p.h)
            end
        end
        e.groundModel = soil
    end
    for i = 1, p.size * p.size do
        local ox, oy = spotOff(p.size, i)
        local dx, dy = rotate(ox, oy, p.h)
        local x, y, z = p.x + dx, p.y + dy, p.zs[i] or p.z
        local col = (i - 1) % p.size
        if e.bedModel ~= bed and i <= p.size then         -- one row per column, laid through the middle of its spots
            local mz = 0 for r = 0, p.size - 1 do mz = mz + (p.zs[r * p.size + col + 1] or p.z) end
            local rx, ry = rotate(ox, 0, p.h)
            del(e.beds[i]) e.beds[i] = obj(bed, p.x + rx, p.y + ry, mz / p.size, p.h, true)
        end
        local s, o = p.slots[i], e.plants[i]
        local c = s and Config.Crops[s.crop]
        if not c then if o then del(o.e) del(o.f) e.plants[i] = nil end
        else
            local m, f = look(c, s.g)
            if m == c.plant and c.alts then m = fits(c, p.size) end
            local base = z + 0.18
            if not o or o.m ~= m or o.crop ~= s.crop then
                if o then del(o.e) del(o.f) end
                o = { crop = s.crop, m = m }
                local px, py, hd = fitSpot(load(m), ox, oy, p, i)
                local wx, wy = rotate(px, py, p.h)
                o.x, o.y = p.x + wx, p.y + wy
                o.e, o.h = obj(m, o.x, o.y, base, hd)
                e.plants[i] = o
            end
            if o.e then SetEntityCoordsNoOffset(o.e, o.x, o.y, base - (1 - f) * heightOf(o.h), false, false, false) end
            if c.fruit and s.g >= 0.4 then
                local fx, fy = rotate(ox + 0.28, oy, p.h)
                if not o.f then o.f, o.fh = obj(c.fruit, p.x + fx, p.y + fy, base, p.h + i * 70) end
                if o.f then SetEntityCoordsNoOffset(o.f, p.x + fx, p.y + fy, base - 0.1 - (1 - math.min(1, (s.g - 0.4) / 0.6)) * heightOf(o.fh), false, false, false) end
            elseif o.f then del(o.f) o.f = nil end
        end
    end
    e.bedModel = bed
end

RegisterNetEvent('sb_farming:sync', function(list)
    for id in pairs(spawned) do despawn(id) end
    plots = {}
    for _, p in ipairs(list) do plots[p.id] = p end
end)
RegisterNetEvent('sb_farming:plot', function(p) plots[p.id] = p if spawned[p.id] then draw(p) end end)
RegisterNetEvent('sb_farming:remove', function(id) plots[id] = nil despawn(id) end)
CreateThread(function()
    Wait(3000)
    TriggerServerEvent('sb_farming:hello')
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for id, p in pairs(plots) do
            local d = #(me - vector3(p.x, p.y, p.z))
            if d <= Config.Stream then if not spawned[id] then draw(p) end
            elseif d > Config.Stream + 20 and spawned[id] then despawn(id) end
        end
        Wait(1000)
    end
end)

---------------------------------------------------------------------------
-- placing a plot: a see-through copy follows where you look
---------------------------------------------------------------------------
local function camera()
    local c, r = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local z, x = math.rad(r.z), math.rad(r.x)
    return c, vector3(-math.sin(z) * math.cos(x), math.cos(z) * math.cos(x), math.sin(x))
end
RegisterNetEvent('sb_farming:place', function(key)
    local kind = Config.Plots[key]
    if placing or uiOpen or not kind then return end
    local ped = PlayerPedId()
    if Yes(IsPedOnMount(ped)) or Yes(IsPedInAnyVehicle(ped, false)) then return tip('Get down to place a garden plot.') end
    placing = true
    local n = kind.size * kind.size
    local ghosts = {}
    for i = 1, kind.size do local o = obj(Config.Row.dry:format(kind.size), 0, 0, -100, 0) if o then SetEntityAlpha(o, 150, false) ghosts[i] = o end end
    local heading = GetEntityHeading(ped)
    SendNUIMessage({ action = 'place', show = true, label = kind.label })
    while placing do
        Wait(0)
        for _, k in ipairs(BLOCK) do DisableControlAction(0, k, true) end
        ped = PlayerPedId()
        if Yes(IsEntityDead(ped)) then break end
        if tapped(K.WHEEL_UP) or tapped(K.WHEEL_UP2) then heading = (heading + 7.5) % 360 end
        if tapped(K.WHEEL_DOWN) or tapped(K.WHEEL_DOWN2) then heading = (heading - 7.5) % 360 end
        local from, dir = camera()
        local to = from + dir * 12.0
        local _, hit, at = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 1, ped, 7))
        local okSpot = Yes(hit) and at and #(GetEntityCoords(ped) - at) <= 8.0
        local zs, lo, hi = {}, math.huge, -math.huge
        if okSpot then
            for i = 1, n do
                local ox, oy = spotOff(kind.size, i)
                local dx, dy = rotate(ox, oy, heading)
                local z = groundZ(at.x + dx, at.y + dy, at.z) or at.z
                zs[i] = z
                lo, hi = math.min(lo, z), math.max(hi, z)
                if ghosts[i] then local gx, gy = rotate(ox, 0, heading) SetEntityCoordsNoOffset(ghosts[i], at.x + gx, at.y + gy, z, false, false, false) SetEntityHeading(ghosts[i], heading) end
            end
            if hi - lo > 1.0 then okSpot = false end
        end
        for _, g in pairs(ghosts) do SetEntityAlpha(g, okSpot and 170 or 70, false) if not okSpot and not Yes(hit) then SetEntityCoordsNoOffset(g, 0, 0, -100, false, false, false) end end
        if tapped(K.ENTER) then
            if okSpot then
                local mz = 0 for _, z in ipairs(zs) do mz = mz + z end
                TriggerServerEvent('sb_farming:placed', key, at.x, at.y, mz / n, heading, zs)
                break
            else tip('Aim at flat ground close to you.') end
        end
        if tapped(K.BACK) then tip('Placing cancelled.') break end
    end
    for _, g in pairs(ghosts) do del(g) end
    placing = false
    SendNUIMessage({ action = 'place', show = false })
end)

---------------------------------------------------------------------------
-- G at a plot: its screen
---------------------------------------------------------------------------
local openId
local function nearestPlot()
    local ped = PlayerPedId()
    local me = GetEntityCoords(ped)
    local best, bd
    for id, p in pairs(plots) do
        local d = #(vector2(me.x, me.y) - vector2(p.x, p.y)) - p.size * 0.7
        if d < Config.Reach and math.abs(me.z - p.z) < 3 and (not bd or d < bd) then best, bd = id, d end
    end
    return best
end
local function closeUi()
    if not uiOpen then return end
    uiOpen, openId = false, nil
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'view', show = false })
end
RegisterNetEvent('sb_farming:view', function(v)
    if not uiOpen then uiOpen = true SetNuiFocus(true, true) end
    openId = v.id
    SendNUIMessage({ action = 'view', show = true, v = v })
end)
RegisterNetEvent('sb_farming:closeView', closeUi)
RegisterNUICallback('close', function(_, cb) closeUi() cb('ok') end)
RegisterNUICallback('act', function(d, cb)
    if openId and type(d) == 'table' then TriggerServerEvent('sb_farming:act', openId, d.action, d.slot, d.crop) end
    cb('ok')
end)
RegisterNetEvent('sb_farming:pour', function()
    local ped = PlayerPedId()
    CreateThread(function()
        TaskStartScenarioInPlaceHash(ped, joaat('WORLD_HUMAN_BUCKET_POUR_LOW'), 4000, true, 0, -1.0, false)
        Wait(4000)
        if not uiOpen then ClearPedTasks(ped) end
    end)
end)
RegisterNetEvent('sb_farming:harvested', function(list) SendNUIMessage({ action = 'toast', list = list }) end)
RegisterNetEvent('sb_farming:fillHere', function()
    local atWell = false
    if GetResourceState('sb_water') == 'started' then local ok, v = pcall(function() return exports.sb_water:AtWell() end) atWell = ok and v == true end
    if not atWell and not Yes(IsEntityInWater(PlayerPedId())) then return tip('Stand in a river or lake, or at a well or pump, to fill the jug.') end
    TriggerServerEvent('sb_farming:fill')
end)

local hintShown
CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local id = (not placing and not uiOpen and not Yes(IsPedOnMount(ped)) and not Yes(IsPedInAnyVehicle(ped, false))) and nearestPlot() or nil
        if id ~= hintShown then hintShown = id SendNUIMessage({ action = 'hint', show = id ~= nil }) end
        if id then
            if Yes(IsRawKeyPressed(VK_G)) or tapped(K.G) then TriggerServerEvent('sb_farming:open', id) Wait(500) end
            Wait(0)
        else
            if uiOpen and openId and plots[openId] then
                local p = plots[openId]
                if #(GetEntityCoords(ped) - vector3(p.x, p.y, p.z)) > Config.Reach + p.size + 2 then closeUi() end
            end
            Wait(300)
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for id in pairs(spawned) do despawn(id) end
    if uiOpen then SetNuiFocus(false, false) end
end)

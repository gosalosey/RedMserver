-- The gunsmith's close-up: the weapon lies on a clear piece of the counter, the camera comes down over it, and the
-- player turns and flips it with the mouse. client.lua makes the weapon object and calls GunView / GunViewStop.
local LOOK_LR, LOOK_UD, GRAB = 0xA987235F, 0xD2047988, 0x07CE1E61
local WHEEL_DOWN, WHEEL_UP = 0x8BDE7443, 0x62800C92
local OFF = { LOOK_LR, LOOK_UD, GRAB, WHEEL_DOWN, WHEEL_UP, 0xF84FA74F, 0xB2F377E8, 0xD9D0E1C0, 0x8FFC75D6, 0xAC4BD4F1,
    0xCEFD9220, 0xFD0F0C2C, 0xCC1075A7, 0x4D8FB4C1, 0xFDA83190 }  -- look, shoot, wheel, aim, hit, jump, run, weapon wheel, mount, switch, walk
local FOV, TILT, STEP = 45.0, math.rad(50), .1
local view                                                        -- the one that is open

local function yes(v) return v == true or v == 1 end        -- the game may answer 0 for no
local function ray(a, b, skip)
    local _, hit, at = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 + 16, skip, 7))
    if yes(hit) then return at end
end

-- One corner of the weapon after flipping (around the barrel) and turning. `side`: the barrel lies along y instead of x.
local function spin(p, flip, turn, side)
    local c, s, x, y, z = math.cos(flip), math.sin(flip), p.x, p.y, p.z
    if side then x, z = x * c + z * s, -x * s + z * c else y, z = y * c - z * s, y * s + z * c end
    c, s = math.cos(turn), math.sin(turn)
    return vector3(x * c - y * s, x * s + y * c, z)
end

-- What the weapon covers when it is held like this: its lowest point, and a test for "is this spot under it".
local function shape(v, flip, turn)
    local low, a1, a2, b1, b2 = 9, 9, -9, 9, -9
    for i = 0, 7 do
        local p = spin(vector3(i % 2 == 0 and -v.half.x or v.half.x, i // 2 % 2 == 0 and -v.half.y or v.half.y, i // 4 == 0 and -v.half.z or v.half.z), flip, 0, v.side)
        low, a1, a2, b1, b2 = math.min(low, p.z), math.min(a1, p.x), math.max(a2, p.x), math.min(b1, p.y), math.max(b2, p.y)
    end
    local c, s, m = math.cos(turn), math.sin(turn), STEP * .6
    return low, function(dx, dy)
        local a, b = dx * c + dy * s, -dx * s + dy * c
        return a > a1 - m and a < a2 + m and b > b1 - m and b < b2 + m
    end
end

-- Feel out the counter from above: how high everything on it is, around `at`.
local function feel(v, at, floor)
    local cells, count = {}, {}
    for i = -13, 13 do
        for j = -4, 4 do
            local x, y = at.x + v.right.x * i * STEP + v.out.x * j * STEP, at.y + v.right.y * i * STEP + v.out.y * j * STEP
            local p = ray(vector3(x, y, floor + 1.8), vector3(x, y, floor + .5), v.obj)
            cells[#cells + 1] = { x = x, y = y, z = p and p.z, i = i, j = j }
            if p and p.z > floor + .7 and p.z < floor + 1.3 then
                local k = math.floor(p.z / .04 + .5)
                count[k] = (count[k] or 0) + 1
            end
        end
    end
    local best, top = 0, nil
    for k, n in pairs(count) do if n > best then best, top = n, k * .04 end end
    if best < 8 then return cells, nil end
    local near, sum = 0, 0                                        -- the exact height
    for _, c in ipairs(cells) do if c.z and math.abs(c.z - top) < .03 then near, sum = near + 1, sum + c.z end end
    return cells, near > 0 and sum / near or top
end

-- The spot where the weapon lies with the least in its way.
local function place(v, cells, top, turn)
    local _, under = shape(v, v.flip, turn)
    local best, spot = 1e9, nil
    for _, c in ipairs(cells) do
        if c.z and math.abs(c.z - top) < .04 then
            local bad = math.abs(c.i) * .25 + math.abs(c.j) * .25
            for _, o in ipairs(cells) do
                if under(o.x - c.x, o.y - c.y) then
                    if not o.z or o.z < top - .04 then bad = bad + 1 elseif o.z > top + .04 then bad = bad + 6 end
                end
            end
            if math.abs(c.i) > 11 then bad = bad + 20 end         -- beyond this nothing was felt
            if bad < best then best, spot = bad, c end
        end
    end
    return spot
end

local function support(v, flip, turn)                             -- the highest thing under the weapon
    local low, under = shape(v, flip, turn)
    local z = v.top
    for _, c in ipairs(v.cells) do if c.z and c.z > z and under(c.x - v.x, c.y - v.y) then z = c.z end end
    return z - low + .015
end

function GunViewStop()
    local v = view
    if not v then return end
    view = nil
    RenderScriptCams(false, true, 500, true, true, 0)
    SetCamActive(v.cam, false)
    DestroyCam(v.cam, false)
    ResetEntityAlpha(v.ped)
    if v.held then ResetEntityAlpha(v.held) end
end

-- obj: the weapon object; at: about where it should lie; heading: the way the clerk looks, so towards the customer
function GunView(obj, at, heading)
    GunViewStop()
    if not obj or obj == 0 or not yes(DoesEntityExist(obj)) then return end
    local lo, hi = GetModelDimensions(GetEntityModel(obj))
    local w, ped = math.rad(heading), PlayerPedId()
    local v = { obj = obj, ped = ped, out = vector3(-math.sin(w), math.cos(w), 0.0), zoom = 1.0, flip = math.rad(90) }
    v.right = vector3(-v.out.y, v.out.x, 0.0)                     -- to the right as the customer sees it
    if not lo or #(hi - lo) < .05 then lo, hi = vector3(-.2, -.03, -.1), vector3(.5, .03, .1) end
    v.mid, v.half = (lo + hi) * .5, (hi - lo) * .5
    v.side = v.half.y > v.half.x
    v.turn = v.side and w - math.rad(90) or w
    local long = math.max(v.half.x, v.half.y) * 2
    local floor = GetEntityCoords(ped).z - 1.0
    SetEntityCollision(obj, false, false)
    FreezeEntityPosition(obj, true)
    local cells, top = feel(v, at, floor)
    local spot = top and place(v, cells, top, v.turn)
    v.cells = spot and cells or {}
    v.x, v.y, v.top = spot and spot.x or at.x, spot and spot.y or at.y, spot and top or floor + 1.3  -- no counter felt: hold it up in the air
    v.z = support(v, v.flip, v.turn)
    v.dist = math.min(1.7, math.max(.45, long * 1.24))
    local function camAt(d)
        local aim = vector3(v.x, v.y, v.z) - v.right * (.235 * d)  -- the menu is on the left, so the weapon goes right of the middle
        return aim + v.out * (d * math.cos(TILT)) + vector3(0.0, 0.0, d * math.sin(TILT)), aim
    end
    local from = vector3(v.x, v.y, v.z + .1)
    local wall = ray(from, camAt(v.dist), obj)
    if wall then v.dist = math.max(v.dist * .6, math.min(v.dist, #(wall - from) - .1)) end
    local c = camAt(v.dist)
    v.cam = CreateCamWithParams("DEFAULT_SCRIPTED_CAMERA", c.x, c.y, c.z, 0.0, 0.0, 0.0, FOV, false, 0)
    view = v
    SetCamActive(v.cam, true)
    RenderScriptCams(true, true, 700, true, true, 0)
    SetEntityAlpha(ped, 0, false)                                 -- only on this screen: your own head is not in the way
    local held = GetCurrentPedWeaponEntityIndex(ped, 0)
    if held and held ~= 0 then v.held = held SetEntityAlpha(held, 0, false) end
    FreezeEntityPosition(ped, true)

    CreateThread(function()
        local d = v.dist
        while view == v and yes(DoesEntityExist(obj)) do
            for _, k in ipairs(OFF) do DisableControlAction(0, k, true) end
            if yes(IsDisabledControlPressed(0, GRAB)) then
                v.turn = v.turn + GetDisabledControlNormal(0, LOOK_LR) * .12
                v.flip = v.flip + GetDisabledControlNormal(0, LOOK_UD) * .12
            end
            if yes(IsDisabledControlJustPressed(0, WHEEL_UP)) then v.zoom = math.max(.5, v.zoom - .1) end
            if yes(IsDisabledControlJustPressed(0, WHEEL_DOWN)) then v.zoom = math.min(1.3, v.zoom + .1) end
            for key, t in pairs({ ["1"] = { .17, 0 }, ["2"] = { -.17, 0 }, ["3"] = { 0, -.35 }, ["4"] = { 0, .35 } }) do
                if yes(IsControlJustPressed(0, Config.General.keys[key])) then v.turn, v.flip = v.turn + t[1], v.flip + t[2] end
            end
            local want = support(v, v.flip, v.turn)               -- it never sinks into the counter or what stands on it
            v.z = want > v.z and v.z + (want - v.z) * .5 or v.z + (want - v.z) * .15
            d = d + (math.max(.3, v.dist * v.zoom) - d) * .15
            local o = vector3(v.x, v.y, v.z) - spin(v.mid, v.flip, v.turn, v.side)
            local flip, turn = math.deg(v.flip) % 360, math.deg(v.turn) % 360
            SetEntityCoordsNoOffset(obj, o.x, o.y, o.z, false, false, false)
            SetEntityRotation(obj, v.side and 0.0 or flip, v.side and flip or 0.0, turn, 2, true)
            local p, aim = camAt(d)
            SetCamCoord(v.cam, p.x, p.y, p.z)
            PointCamAtCoord(v.cam, aim.x, aim.y, aim.z)
            DrawLightWithRange(v.x + v.out.x * .4, v.y + v.out.y * .4, v.z + .8, 255, 235, 205, 3.0, 8.0)
            Wait(0)
        end
        if view == v then GunViewStop() end
    end)
end

AddEventHandler("onResourceStop", function(name) if name == GetCurrentResourceName() then GunViewStop() end end)

-- gunview.lua at pretend counters: the weapon lies clear of the cash register, never sinks in, and faces the camera.
local n = 0 local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end
local V = {}
V.__index = V
local function vec(x, y, z) return setmetatable({ x = x + 0.0, y = y + 0.0, z = z + 0.0 }, V) end
V.__add = function(a, b) return vec(a.x + b.x, a.y + b.y, a.z + b.z) end
V.__sub = function(a, b) return vec(a.x - b.x, a.y - b.y, a.z - b.z) end
V.__mul = function(a, k) return vec(a.x * k, a.y * k, a.z * k) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end

local function case(name, heading, lo, hi, counter)
    local E = setmetatable({}, { __index = _G })
    local W = math.rad(heading)
    local out, right = vec(-math.sin(W), math.cos(W), 0), vec(-math.cos(W), -math.sin(W), 0)
    local at, feet = vec(100, 200, 51.3), 50.0
    local held, norm, tap, thread, obj, cam, alpha, frozen = false, {}, {}, nil, {}, {}, {}, false
    -- the world: counter top at 1.0 m, a cash register right where the weapon used to appear
    local function height(x, y)
        local d = vec(x, y, 0) - vec(at.x, at.y, 0)
        local r, o = dot(d, right), dot(d, out)
        if not counter or math.abs(o) > .35 then return nil end
        if math.abs(r) < .2 and math.abs(o) < .2 then return feet + 1.45 end
        return feet + 1.0
    end
    E.vector3 = vec
    E.Config = { General = { keys = { ["1"] = 1, ["2"] = 2, ["3"] = 3, ["4"] = 4 } } }
    E.PlayerPedId = function() return 1 end E.DoesEntityExist = function(e) return e == 7 and 1 or 0 end
    E.GetEntityCoords = function() return vec(100, 201, feet + 1) end E.GetEntityModel = function() return 5 end
    E.GetModelDimensions = function() return lo, hi end
    E.SetEntityCollision = function() end E.FreezeEntityPosition = function(e, on) if e == 1 then frozen = on end end
    E.StartExpensiveSynchronousShapeTestLosProbe = function(x, y, z, x2, y2, z2) if x == x2 and y == y2 then return { height(x, y), x, y } end return {} end
    E.GetShapeTestResult = function(h) if h[1] then return 2, 1, vec(h[2], h[3], h[1]) end return 2, false, vec(0, 0, 0) end
    E.CreateCamWithParams = function() return 3 end E.SetCamActive = function() end E.DestroyCam = function() cam.gone = true end
    E.RenderScriptCams = function(on) cam.on = on end
    E.SetEntityAlpha = function(e, a) alpha[e] = a end E.ResetEntityAlpha = function(e) alpha[e] = nil end
    E.GetCurrentPedWeaponEntityIndex = function() return 9 end
    E.DisableControlAction = function() end E.IsDisabledControlPressed = function() return held and 1 or 0 end
    E.GetDisabledControlNormal = function(_, k) return norm[k] or 0.0 end
    E.IsDisabledControlJustPressed = function(_, k) return tap[k] and 1 or 0 end E.IsControlJustPressed = function(_, k) return tap[k] and 1 or 0 end
    E.SetEntityCoordsNoOffset = function(_, x, y, z) obj.at = vec(x, y, z) end
    E.SetEntityRotation = function(_, p, r, y, order) assert(order == 2) obj.rot = { math.rad(p), math.rad(r), math.rad(y) } end
    E.SetCamCoord = function(_, x, y, z) cam.at = vec(x, y, z) end E.PointCamAtCoord = function(_, x, y, z) cam.aim = vec(x, y, z) end
    E.DrawLightWithRange = function() end E.AddEventHandler = function() end E.GetCurrentResourceName = function() return "x" end
    E.CreateThread = function(f) thread = coroutine.create(f) end E.Wait = function() coroutine.yield() end
    assert(loadfile("E:/VORPCore-Fivem/server-data/resources/[VORP]/vorp_weaponsv2/client/gunview.lua", "t", E))()
    local function frames(k) for _ = 1, k do if coroutine.status(thread) ~= "dead" then assert(coroutine.resume(thread)) end end end
    -- the game's own rotation: roll about y first, then pitch about x, then yaw about z
    local function world(p, turnOnly)
        local a, b, c = obj.rot[1], obj.rot[2], obj.rot[3]
        local x, y, z = p.x, p.y, p.z
        x, z = x * math.cos(b) + z * math.sin(b), -x * math.sin(b) + z * math.cos(b)
        y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
        x, y = x * math.cos(c) - y * math.sin(c), x * math.sin(c) + y * math.cos(c)
        return turnOnly and vec(x, y, z) or obj.at + vec(x, y, z)
    end
    local function deepest()                                  -- how far any point of the weapon's box is inside something
        local worst = -9
        for i = 0, 20 do for j = 0, 2 do for k = 0, 2 do
            local p = world(vec(lo.x + (hi.x - lo.x) * i / 20, lo.y + (hi.y - lo.y) * j / 2, lo.z + (hi.z - lo.z) * k / 2))
            local g = height(p.x, p.y) if g then worst = math.max(worst, g - p.z) end
        end end end
        return worst
    end
    local function screen(p)                                  -- where a point shows: 0 left .. 1 right, 0 top .. 1 bottom
        local f = cam.aim - cam.at f = f * (1 / #f)
        local r = vec(f.y, -f.x, 0) r = r * (1 / #r)
        local u = vec(r.y * f.z - r.z * f.y, r.z * f.x - r.x * f.z, r.x * f.y - r.y * f.x)
        local d, t = p - cam.at, math.tan(math.rad(22.5))
        return .5 + dot(d, r) / dot(d, f) / (2 * t * 16 / 9), .5 - dot(d, u) / dot(d, f) / (2 * t)
    end
    E.GunView(7, at, heading) frames(60)
    ok(cam.on and frozen and alpha[1] == 0 and alpha[9] == 0, name .. ": camera on, player out of the way")
    ok(deepest() < .001, name .. ": not inside the register or the counter: " .. deepest())
    local mid = world((lo + hi) * .5)
    if counter then ok(mid.z < feet + 1.12, name .. ": lies on the counter, not on the register: " .. mid.z - feet) end
    local x, y = screen(mid) ok(x > .55 and x < .75 and y > .4 and y < .6, name .. (": in view %.2f %.2f"):format(x, y))
    for _, p in ipairs({ lo, hi, vec(lo.x, hi.y, hi.z), vec(hi.x, lo.y, lo.z) }) do x, y = screen(world(p)) ok(x > .3 and x < 1 and y > 0 and y < 1, name .. (": all of it in view, right of the menu %.2f %.2f"):format(x, y)) end
    ok(dot(world(vec(0, 0, 1), true), out) < -.99, name .. ": top side away from you, so upright on the screen")
    ok(#(cam.at - mid) < 2 and dot(cam.at - mid, out) > 0 and cam.at.z > mid.z + .3, name .. ": close by, above, from your side")
    held = true                                               -- drag it about every which way
    local worst = -9
    for i = 1, 400 do norm[0xA987235F], norm[0xD2047988] = math.sin(i / 17) * .5, math.cos(i / 29) * .5 frames(1) if i % 20 == 0 then norm = {} frames(12) worst = math.max(worst, deepest()) end end
    ok(worst < .02, name .. ": never sinks in while turning: " .. worst)
    held = false local a, b = obj.rot[1] + obj.rot[2], obj.rot[3] norm[0xA987235F] = 1.0 frames(5) norm = {}
    ok(math.abs(obj.rot[3] - b) < 1e-6, name .. ": stays put unless you hold the button")
    local far = #(cam.at - cam.aim) tap = { [0x62800C92] = true } frames(3) tap = {} frames(40) ok(#(cam.at - cam.aim) < far * .8, name .. ": wheel zooms in")
    tap = { [0x8BDE7443] = true } frames(30) tap = {} frames(60) ok(#(cam.at - cam.aim) < far * 1.35, name .. ": zooms out only so far")
    tap = { ["1"] = true } tap = { [1] = true } frames(1) tap = {} frames(1) ok(math.abs(obj.rot[3] - b) > .1, name .. ": keys turn it too")
    E.GunViewStop() frames(2)
    ok(cam.on == false and cam.gone and alpha[1] == nil and alpha[9] == nil and coroutine.status(thread) == "dead", name .. ": all put back")
end
local shops = { 2.82, 44.58, 350.17, 91.34, 103.15 }
for _, h in ipairs(shops) do
    case("pistol " .. h, h, vec(-.08, -.02, -.1), vec(.25, .02, .06), true)
    case("rifle " .. h, h, vec(-.35, -.03, -.13), vec(.8, .03, .08), true)
    case("y-barrel " .. h, h, vec(-.03, -.35, -.13), vec(.03, .8, .08), true)
    case("no counter " .. h, h, vec(-.35, -.03, -.13), vec(.8, .03, .08), false)
end
print(n .. " close-up checks passed")

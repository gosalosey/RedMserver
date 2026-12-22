-- lua test_water.lua: sb_water's client and server in a pretend game
local R = "E:/VORPCore-Fivem/server-data/resources/[addons]/sb_water/"
local n, bad = 0, 0
local function ok(c, t) n = n + 1 if not c then bad = bad + 1 print("FAIL " .. t) end end
local function vec(x, y, z) return { x = x, y = y, z = z } end

local function game()
    local g = { me = vec(0, 0, 10), yaw = 0, water = {}, objs = {}, inWater = false, keys = {}, ui = {}, server = {}, tips = {}, now = 0,
        swim = false, mounted = false, interior = 0, pan = false, anims = {}, scen = {}, moving = false, cleared = 0, washed = 0 }
    local E = setmetatable({}, { __index = _G })
    E.Config = nil
    assert(loadfile(R .. "config.lua", "t", E))()
    E.joaat = function(s) return s end
    E.Citizen = { InvokeNative = function(h, x, y, z) -- water natives
            if h == 0x5BA7A68A346A5A91 then for _, w in ipairs(g.water) do if x >= w.x1 and x <= w.x2 and y >= w.y1 and y <= w.y2 then return 7 end end return 0 end
            if h == 0xDCF3690AA262C03F then for _, w in ipairs(g.water) do if x >= w.x1 and x <= w.x2 and y >= w.y1 and y <= w.y2 then return true, w.h end end return false, 0.0 end
            if h == 0x2B3451FA1E3142E2 then return 0, 0.0 end
            error("native " .. h) end, ResultAsInteger = function() end, PointerValueFloat = function() end }
    E.GetEntityCoords = function(e) if e == 1 then return g.me end return g.objs[e].at end
    E.PlayerPedId = function() return 1 end
    E.GetGameplayCamRot = function() return vec(0, 0, g.yaw) end
    E.GetClosestObjectOfType = function(x, y, z, r, model)
        for id, o in pairs(g.objs) do if o.model == model and math.sqrt((o.at.x - x) ^ 2 + (o.at.y - y) ^ 2) <= r then return id end end return 0 end
    E.GetInteriorFromEntity = function() return g.interior end
    E.IsEntityInWater = function() return g.inWater end
    E.IsPedOnFoot = function() return not g.mounted end E.IsEntityDead = function() return false end E.IsPedSwimming = function() return g.swim end
    E.IsPedFalling = function() return false end E.IsPedRagdoll = function() return false end E.IsPedClimbing = function() return false end
    E.IsPedOnMount = function() return g.mounted end E.IsPedInAnyVehicle = function() return false end
    E.IsNuiFocused = function() return false end E.IsPauseMenuActive = function() return false end
    E.GetResourceState = function() return "started" end
    E.exports = { sb_goldpan = { offering = function() return g.pan end } }
    E.SendNUIMessage = function(t) g.ui[#g.ui + 1] = t.ask or false end
    E.IsRawKeyPressed = function(k) local v = g.keys[k] g.keys[k] = nil return v end
    E.GetGameTimer = function() return g.now end
    E.Wait = function(ms) g.now = g.now + ms coroutine.yield() end
    local threads = {}
    E.CreateThread = function(f) threads[#threads + 1] = coroutine.create(f) end
    E.AddEventHandler = function() end E.TriggerEvent = function(k, m) if k == "vorp:TipRight" then g.tips[#g.tips + 1] = m end end
    E.TriggerServerEvent = function(k) g.server[#g.server + 1] = k end
    E.SetCurrentPedWeapon = function() end E.TaskTurnPedToFaceEntity = function() end E.IsPedMale = function() return true end
    E.DoesAnimDictExist = function() return true end E.RequestAnimDict = function() end E.HasAnimDictLoaded = function() return true end E.RemoveAnimDict = function() end
    E.TaskPlayAnim = function(_, d) g.anims[#g.anims + 1] = d end E.TaskStartScenarioInPlaceHash = function(_, s) g.scen[#g.scen + 1] = s end
    E.GetEntityHeading = function() return 0.0 end E.ClearPedTasks = function() g.cleared = g.cleared + 1 end
    E.IsControlPressed = function() return g.moving end E.IsDisabledControlPressed = function() return false end
    E.ClearPedEnvDirt = function() g.washed = g.washed + 1 end E.ClearPedDamageDecalByZone = function() end E.ClearPedBloodDamage = function() end E.ClearPedWetness = function() end
    assert(loadfile(R .. "client.lua", "t", E))()
    g.run = function(ms) local till = g.now + ms
        while g.now < till do local before = g.now
            for i = #threads, 1, -1 do local t = threads[i] if coroutine.status(t) == "dead" then table.remove(threads, i) else assert(coroutine.resume(t)) end end
            if g.now == before then g.now = g.now + 1 end end end
    g.shown = function() return g.ui[#g.ui] end
    return g
end

-- camera yaw 0 looks along +y. A river 1.5 to 6 m ahead, its surface 1 m below the feet.
local g = game() g.water = { { x1 = -50, x2 = 50, y1 = 1.2, y2 = 6, h = 9.0 } } g.run(600)
ok(g.shown() and g.shown():find("Drink") and g.shown():find("Wash"), "looking at a river from the bank: G Drink, Z Wash up")
g.yaw = 180 g.run(600) ok(not g.shown(), "back turned to the river: nothing")
g.yaw = 0 g.water[1].h = 2.0 g.run(600) ok(not g.shown(), "water far down a cliff: nothing")
g.water[1].h = 9.0 g.mounted = true g.run(600) ok(not g.shown(), "on a horse: nothing") g.mounted = false
g.interior = 5 g.run(600) ok(not g.shown(), "indoors: nothing") g.interior = 0
g.pan = true g.run(600) ok(not g.shown(), "gold pan offering G in the water: the drink prompt steps aside") g.pan = false
g.run(600) ok(g.shown(), "back again")
-- drink: G, wait it out
g.keys[0x47] = true g.run(1200) ok(#g.scen == 1, "drink at a river: kneels and drinks")
g.run(6500) ok(g.server[#g.server] == "sb_water:drink" and g.cleared >= 1, "after 6 s the drink counts")
-- drink, but walk off
local sent = #g.server g.run(1000) g.keys[0x47] = true g.run(1500) g.moving = true g.run(1000) g.moving = false g.run(6000)
ok(#g.server == sent, "walked off: the drink does not count")
-- wash
g.run(1000) g.keys[0x5A] = true g.run(9000) ok(g.washed == 1 and g.tips[#g.tips] == "You washed up.", "wash at the river: clean")
-- standing in the water, looking anywhere
local h = game() h.inWater = true h.yaw = 90 h.run(600) ok(h.shown(), "standing in a creek: prompt")
h.swim = true h.run(600) ok(not h.shown(), "swimming: nothing")
-- a trough
local t = game() t.objs[50] = { model = "p_watertrough01x", at = vec(0, 1.2, 10) } t.run(600) ok(t.shown(), "trough in front: prompt")
t.yaw = 180 t.run(600) ok(not t.shown(), "trough behind you: nothing")
t.yaw = 0 t.objs[50].at = vec(0, 3.5, 10) t.run(600) ok(not t.shown(), "trough too far: nothing")
t.objs[50].at = vec(0, 1.2, 10) t.run(600) t.keys[0x47] = true t.run(8000)
ok(#t.anims >= 1 and t.anims[1]:find("table") and t.server[#t.server] == "sb_water:drink", "drink at a trough: standing version, counts")
local b = game() b.objs[9] = { model = "p_barrelwater01x", at = vec(0.3, 1.0, 10) } b.run(600) ok(b.shown(), "water barrel: prompt")
local d = game() d.run(600) ok(not d.shown(), "dry land: nothing")

-- server: one drink in 20 s counts
local S = setmetatable({}, { __index = _G }) assert(loadfile(R .. "config.lua", "t", S))()
local ev, out, clock = {}, {}, 0
S.RegisterNetEvent = function(k, f) ev[k] = f end S.AddEventHandler = function() end S.GetGameTimer = function() return clock end
S.TriggerClientEvent = function(k, src, a, b) out[#out + 1] = { k = k, a = a, b = b } end
assert(loadfile(R .. "server.lua", "t", S))()
local function drink(src) S.source = src ev["sb_water:drink"]() end
drink(3) ok(out[1].k == "vorpmetabolism:changeValue" and out[1].a == "Thirst" and out[1].b == 200, "a drink quenches thirst 200")
clock = 5000 out = {} drink(3) ok(#out == 1 and out[1].k == "vorp:TipRight", "again after 5 s: not counted")
drink(4) ok(out[2].k == "vorpmetabolism:changeValue", "someone else can drink")
clock = 21000 out = {} drink(3) ok(out[1].k == "vorpmetabolism:changeValue", "after 20 s it counts again")
print(("%d water checks, %d failed"):format(n, bad)) os.exit(bad == 0 and 0 or 1)

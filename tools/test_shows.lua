-- lua test_shows.lua: sb_shows' server (tickets, money) and client (ticket man, film and stage start/stop) in a pretend game
local R = "E:/VORPCore-Fivem/server-data/resources/[addons]/sb_shows/"
local n, bad = 0, 0
local function ok(c, t) n = n + 1 if not c then bad = bad + 1 print("FAIL " .. t) end end
local V = {}
V.__index = V
V.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = (a.z or 0) - (b.z or 0) }, V) end
V.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + (a.z or 0) ^ 2) end
local function v3(x, y, z) return setmetatable({ x = x, y = y, z = z, xy = setmetatable({ x = x, y = y }, V) }, V) end
local function v4(x, y, z, w) local t = v3(x, y, z) t.w = w return t end

local function cfg(E) E.vector3, E.vector4 = v3, v4 assert(loadfile(R .. "config.lua", "t", E))() end

-- ===== server =====
local function server()
    local s = { at = v3(0, 0, 0), money = 5.0, tips = {}, sent = {}, saved = nil, admin = false }
    local E = setmetatable({}, { __index = _G })
    cfg(E)
    local handlers, cmds = {}, {}
    E.exports = { vorp_core = { GetCore = function() return { getUser = function()
        return { getGroup = s.admin and "admin" or "user", getUsedCharacter = { money = s.money, removeCurrency = function(_, amt) s.money = s.money - amt end } } end } end } }
    E.LoadResourceFile = function() return nil end
    E.SaveResourceFile = function(_, _, d) s.saved = d end
    E.GetCurrentResourceName = function() return "sb_shows" end
    E.json = { decode = function() return nil end, encode = function(t) return t end }
    E.RegisterNetEvent = function(k, f) handlers[k] = f end
    E.AddEventHandler = function(k, f) handlers[k] = f end
    E.RegisterCommand = function(k, f) cmds[k] = f end
    E.GetPlayerPed = function() return 5 end
    E.GetEntityCoords = function() return s.at end
    E.GetEntityHeading = function() return 90.0 end
    E.IsPlayerAceAllowed = function() return false end
    E.TriggerClientEvent = function(k, to, a, b, c) if k == "vorp:TipRight" then s.tips[#s.tips + 1] = a else s.sent[#s.sent + 1] = { k, to, a, b, c } end end
    assert(loadfile(R .. "server.lua", "t", E))()
    s.fire = function(k, ...) E.source = 1 local f = handlers[k] local env = setmetatable({ source = 1 }, { __index = E }) source = 1 f(...) end
    s.cmd = function(k) cmds[k](1) end
    s.last = function() return s.sent[#s.sent] end
    return s, E
end

local s, SE = server()
local val = SE.Config.Houses[1]
s.at = v3(val.seller.x + 10, val.seller.y, val.seller.z)
s.fire("sb_shows:buy", "valentine")
ok(#s.sent == 0 and s.money == 5.0, "buying from 10 m away: nothing happens, no money taken")
s.at = v3(val.seller.x + 1, val.seller.y, val.seller.z)
s.fire("sb_shows:buy", "valentine")
ok(math.abs(s.money - 4.5) < 1e-9, "buying at the ticket man: 50 cents taken")
ok(s.last()[1] == "sb_shows:ticket" and s.last()[3] == "valentine", "the ticket is sent to the player")
ok(s.tips[#s.tips]:find("Today:"), "the tip names the film on the bill")
s.fire("sb_shows:buy", "valentine")
ok(math.abs(s.money - 4.5) < 1e-9 and s.tips[#s.tips]:find("already have"), "a second ticket is not sold while one is good")
s.fire("sb_shows:used", "valentine")
s.fire("sb_shows:buy", "valentine")
ok(math.abs(s.money - 4.0) < 1e-9, "after the ticket was used, a new one can be bought")
s.fire("sb_shows:buy", "nowhere") ok(math.abs(s.money - 4.0) < 1e-9, "an unknown theatre: nothing")
s.fire("sb_shows:buy", 42) ok(math.abs(s.money - 4.0) < 1e-9, "junk from the client: nothing")
local s2, SE2 = server() s2.money = 0.2
local rl = SE2.Config.Houses[4] s2.at = v3(rl.seller.x, rl.seller.y, rl.seller.z)
s2.fire("sb_shows:buy", "saintdenis_raleur")
ok(s2.money == 0.2 and #s2.sent == 0 and s2.tips[1]:find("not have enough"), "too little money: no ticket, nothing taken")
s2.money = 3 s2.fire("sb_shows:buy", "saintdenis_raleur") ok(math.abs(s2.money - 2) < 1e-9, "the stage show costs $1")
-- moving the ticket man
s2.at = v3(rl.hall.x + 3, rl.hall.y, rl.hall.z) s2.cmd("showseller")
ok(s2.saved == nil, "a non-admin cannot move the ticket man")
s2.admin = true s2.cmd("showseller")
ok(s2.saved and s2.saved.saintdenis_raleur and math.abs(s2.saved.saintdenis_raleur.x - (rl.hall.x + 3)) < 1e-6, "an admin moves the nearest ticket man and it is saved")
s2.at = v3(rl.hall.x + 3, rl.hall.y, rl.hall.z) s2.fire("sb_shows:used", "saintdenis_raleur") s2.money = 3
s2.fire("sb_shows:buy", "saintdenis_raleur") ok(math.abs(s2.money - 2) < 1e-9, "tickets are then sold at the new spot")
-- film on the bill: the same for everyone in the same 10 minutes
local films = {}
for _, t in ipairs({ 0, 599, 600 }) do
    local real = os.time
    os.time = function() return t end
    local s3, SE3 = server() s3.at = v3(val.seller.x, val.seller.y, val.seller.z)
    s3.fire("sb_shows:buy", "valentine") films[#films + 1] = s3.last()[5]
    os.time = real
end
ok(films[1] == films[2] and films[2] ~= films[3], "the film changes every 10 minutes, the same for everyone in between")

-- ===== client =====
local function client()
    local g = { me = v3(0, 0, 0), now = 0, ui = {}, tips = {}, server = {}, keys = {}, natives = {}, peds = {}, objs = {}, deleted = 0,
        linked = true, curtainVisible = true, doorsReg = {} }
    local E = setmetatable({}, { __index = _G })
    cfg(E)
    E.joaat = function(x) return x end
    local nextId = 100
    E.Citizen = { InvokeNative = function(h, ...)
        local a = { ... }
        g.natives[#g.natives + 1] = { h, a }
        if h == 0x707032835FF09AE7 then return g.linked end
        if h == 0x3EE32F7964C40FE6 then return false end
        if h == 0xB6762A85EE29AA60 then return 7 end
        if h == 0xC153C43EA202C8C1 then return g.doorsReg[a[1]] or false end
        if h == 0x1F1F957154EC51DF then return true end
        if h == 0x0556C784FA056628 then return 3 end
    end, ResultAsInteger = function() end }
    E.PlayerPedId = function() return 1 end
    E.GetEntityCoords = function(e) if e == 1 then return g.me end return v3(0, 0, 0) end
    E.IsModelValid = function() return true end E.RequestModel = function() end E.HasModelLoaded = function() return true end E.SetModelAsNoLongerNeeded = function() end
    E.DoesAnimDictExist = function() return true end E.RequestAnimDict = function() end E.HasAnimDictLoaded = function() return true end
    E.CreatePed = function(m) nextId = nextId + 1 g.peds[nextId] = m return nextId end
    E.CreateObjectNoOffset = function(m) nextId = nextId + 1 g.objs[nextId] = m return nextId end
    E.DoesEntityExist = function(e) return g.peds[e] ~= nil or g.objs[e] ~= nil or e == 900 end
    E.DeletePed = function(e) g.peds[e] = nil g.deleted = g.deleted + 1 end
    E.DeleteObject = function(e) g.objs[e] = nil end
    E.PlaceEntityOnGroundProperly = function() end E.SetEntityRotation = function() end E.SetBlipSprite = function(b, s) g.blips = (g.blips or 0) + 1 g.blipSprite = s end E.RemoveBlip = function() end E.RegisterCommand = function(n, fn) g.cmds = g.cmds or {} g.cmds[n] = fn end E.SetEntityCoordsNoOffset = function() end E.SetEntityHeading = function() end E.FreezeEntityPosition = function() end E.SetEntityInvincible = function() end
    E.SetBlockingOfNonTemporaryEvents = function() end E.SetPedCanRagdoll = function() end
    E.TaskPlayAnim = function() end E.TaskPlayAnimAdvanced = function(p, d, c) g.lastAnim = c end
    E.GetAnimDuration = function() return 20.0 end
    E.GetClosestObjectOfType = function() return 900 end
    E.SetEntityVisible = function(e, v) if e == 900 then g.curtainVisible = v end end
    E.GetInteriorAtCoords = function() return 0 end
    E.IsPedOnMount = function() return false end E.IsNuiFocused = function() return false end
    E.IsRawKeyPressed = function(k) local v = g.keys[k] g.keys[k] = nil return v end
    E.SendNUIMessage = function(t) g.ui[#g.ui + 1] = t.ask or false end
    E.GetGameTimer = function() return g.now end
    local threads, handlers, wake = {}, {}, {}
    E.Wait = function(ms) wake[coroutine.running()] = g.now + math.max(ms, 1) coroutine.yield() end
    E.CreateThread = function(f) local t = coroutine.create(f) threads[#threads + 1] = t wake[t] = g.now end
    E.RegisterNetEvent = function(k, f) handlers[k] = f end
    E.AddEventHandler = function(k, f) handlers[k] = f end
    E.TriggerEvent = function(k, m) if k == "vorp:TipRight" then g.tips[#g.tips + 1] = m end end
    E.TriggerServerEvent = function(k, a) g.server[#g.server + 1] = { k, a } end
    E.print = function() end
    assert(loadfile(R .. "client.lua", "t", E))()
    g.cfg = E.Config
    g.fire = function(k, ...) handlers[k](...) end
    g.run = function(ms) local till = g.now + ms   -- each loop sleeps until its own wake time
        while true do
            local t, at = nil, math.huge
            for _, th in ipairs(threads) do if coroutine.status(th) ~= "dead" and wake[th] < at then t, at = th, wake[th] end end
            if not t or at > till then g.now = till return end
            g.now = math.max(g.now, at)
            assert(coroutine.resume(t))
        end end
    g.shown = function() return g.ui[#g.ui] end
    g.count = function(h) local c = 0 for _, x in ipairs(g.natives) do if x[1] == h then c = c + 1 end end return c end
    g.sent = function(k) for _, x in ipairs(g.server) do if x[1] == k then return x end end end
    g.npeds = function() local c = 0 for _ in pairs(g.peds) do c = c + 1 end return c end
    return g
end

local g = client()
g.doorsReg[1373799284] = true   -- the door-lock script manages this one
g.run(100)
ok(g.sent("sb_shows:hello"), "the client asks the server where the ticket men stand")
ok(g.blips == 4 and g.blipSprite == "blip_ambient_theatre", "a theatre marker on the map at all four theatres")
local unlocked = {} for _, x in ipairs(g.natives) do if x[1] == 0x6BAB9442830C7F53 then unlocked[x[2][1]] = x[2][2] end end
ok(unlocked[1735175816] == 0 and unlocked[212326452] == 0, "theatre doors are unlocked")
ok(unlocked[1373799284] == nil, "a door the door-lock script manages is left alone")
local H = g.cfg.Houses
local vh = H[1]
g.me = v3(vh.seller.x + 30, vh.seller.y, vh.seller.z) g.run(2000)
ok(g.npeds() == 1, "the ticket man appears when you come near")
g.me = v3(vh.seller.x + 1, vh.seller.y, vh.seller.z) g.run(600)
ok(g.shown() and g.shown():find("Buy a ticket") and g.shown():find("0.50"), "at the ticket man: G Buy a ticket ($0.50)")
g.keys[0x47] = true g.run(600)
ok(g.sent("sb_shows:buy") and g.sent("sb_shows:buy")[2] == "valentine", "pressing G asks the server for a ticket")
-- walking into the tent without a ticket
local g2 = client() g2.run(100)
g2.me = v3(vh.hall.x, vh.hall.y, vh.hall.z) g2.run(1500)
ok(g2.tips[#g2.tips] and g2.tips[#g2.tips]:find("Buy a ticket"), "inside without a ticket: told to buy one")
ok(g2.count(0xDEC6B25F5DC8925B) == 0, "inside without a ticket: no film")
-- with a ticket
g.fire("sb_shows:ticket", "valentine", 1800, 2) g.run(600)
ok(g.shown() and g.shown():find("have a ticket"), "with a ticket the prompt says go on in")
g.me = v3(vh.hall.x, vh.hall.y, vh.hall.z) g.run(1500)
local pl for _, x in ipairs(g.natives) do if x[1] == 0xDEC6B25F5DC8925B then pl = x[2][2] end end
ok(pl == g.cfg.Films[2].list, "inside with a ticket: the film on the ticket plays")
ok(g.count(0xC0A145540254A840) > 50, "the film is drawn every frame")
local proj = false for _, m in pairs(g.objs) do if m == vh.screen then proj = true end end
ok(proj, "the screen object is made (as the game script does) before the film is linked")
g.me = v3(vh.hall.x + 40, vh.hall.y, vh.hall.z) g.run(1500)
ok(g.sent("sb_shows:used"), "walking out uses the ticket up")
local off = false for i = #g.natives, 1, -1 do local x = g.natives[i] if x[1] == 0x593FAF7FC9401A56 then off = x[2][1] == -1 break end end
ok(off, "walking out stops the film")
proj = false for _, m in pairs(g.objs) do if m == vh.screen then proj = true end end
ok(not proj, "the screen object is taken away")
local draws = g.count(0xC0A145540254A840) g.run(1000) ok(g.count(0xC0A145540254A840) == draws, "no drawing after the film stopped")
g.me = v3(vh.hall.x, vh.hall.y, vh.hall.z) g.run(1500)
ok(g.count(0xDEC6B25F5DC8925B) == 1, "coming back in needs a new ticket")
-- screen not found
local g3 = client() g3.linked = false g3.run(100)
g3.fire("sb_shows:ticket", "blackwater", 1800, 1)
g3.me = v3(H[2].hall.x, H[2].hall.y, H[2].hall.z) g3.run(5000)
ok(g3.tips[#g3.tips] and g3.tips[#g3.tips]:find("projector will not start"), "screen missing: a plain message, no error")
ok(g3.count(0xC0A145540254A840) == 0, "screen missing: nothing drawn")
local said = 0 for _, t in ipairs(g3.tips) do if t:find("projector will not start") then said = said + 1 end end
ok(said == 1, "screen missing: the message comes once, not over and over (got " .. said .. ")")
g3.run(65000) said = 0 for _, t in ipairs(g3.tips) do if t:find("projector will not start") then said = said + 1 end end
ok(said == 2, "and it tries again after a minute")
-- the stage
local g4 = client() g4.run(100)
local rh = H[4]
g4.fire("sb_shows:ticket", "saintdenis_raleur", 1800, 1)
g4.me = v3(rh.hall.x, rh.hall.y, rh.hall.z) g4.run(2000)
local dancers = 0 for _, m in pairs(g4.peds) do if m:find("cancan") then dancers = dancers + 1 end end
ok(dancers == 5, "the stage: five cancan dancers")
ok(not g4.curtainVisible, "the curtain is raised")
ok(g4.lastAnim == "cancandance_male", "the first number plays")
g4.run(21000) ok(g4.lastAnim == "cancandance_p2_male", "when it ends the second number follows")
g4.me = v3(rh.hall.x + 50, rh.hall.y, rh.hall.z) g4.run(1500)
dancers = 0 for _, m in pairs(g4.peds) do if m:find("cancan") then dancers = dancers + 1 end end
ok(dancers == 0 and g4.curtainVisible, "walking out: dancers gone, curtain back")
-- ticket expires while inside
local g5 = client() g5.run(100)
g5.fire("sb_shows:ticket", "saintdenis_fontana", 3, 1)
g5.me = v3(H[3].hall.x, H[3].hall.y, H[3].hall.z) g5.run(1500)
ok(g5.count(0xDEC6B25F5DC8925B) == 1, "Fontana: the film plays")
g5.run(3000) ok(g5.sent("sb_shows:used"), "the ticket runs out: the show ends")

print(("%d checks, %d failed"):format(n, bad))
os.exit(bad == 0 and 0 or 1)

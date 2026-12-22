-- keepparts.lua in a pretend game. Two kinds of game: one where the player's parts show on the model, one where they do not.
local n = 0 local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end
local function game(shows)
  local E = setmetatable({}, { __index = _G })
  local g = { now = 0, worn = {}, on = {}, objs = {}, ped = 0, obj = 0, dead = false, asked = 0, log = {}, db = {}, refuse = nil, later = {} }
  g.E = E
  E.joaat = function(s) return #s * 1000 + s:byte(-1) end
  E.LocalPlayer = { state = { IsInSession = true } }
  E.Wait = function(ms) g.now = g.now + ms if ms >= 250 then coroutine.yield() end end
  E.GetGameTimer = function() return g.now end
  E.SetTimeout = function(ms, f) g.later[#g.later + 1] = { g.now + ms, f } end
  E.CreateThread = function(f) g.main = coroutine.create(f) end
  E.TriggerServerEvent = function(k, t) assert(k == "vorp_weapons:partsLog" and #t < 200) g.log[#g.log + 1] = t end
  E.PlayerPedId = function() return 1 end E.IsEntityDead = function() return g.dead and 1 or 0 end
  E.DoesEntityExist = function(e) for _, o in pairs(g.objs) do if o.e == e then return 1 end end return 0 end
  E.IsModelInCdimage = function() return 1 end E.RequestModel = function() end E.HasModelLoaded = function() return 1 end E.SetModelAsNoLongerNeeded = function() end
  E.HasPedGotWeapon = function(_, h) return g.on[h] and 1 or 0 end
  E.GetCurrentPedWeapon = function(_, _, at) local o = g.objs[at] return o and 1 or 0, o and o.h end
  E.GetCurrentPedWeaponEntityIndex = function(_, at) return g.objs[at] and g.objs[at].e or 0 end
  local function by(e) for _, o in pairs(g.objs) do if o.e == e then return o end end error("no such model") end
  E.Citizen = { InvokeNative = function(k, e, c, h)
    if k == 0x74C9090FDD1BB48E then
      if e == 1 then g.ped = g.ped + 1 if c ~= g.refuse then g.on[h][c] = true if shows then for _, o in pairs(g.objs) do if o.h == h then o.p[c] = true end end end end
      else g.obj = g.obj + 1 for _, at in ipairs({ 0, 1 }) do ok(not g.objs[at] or g.objs[at].e ~= e, "never touch a gun in the hand") end if c ~= g.refuse then by(e).p[c] = true end end
    elseif k == 0x76A18844E743BF91 then return by(e).p[c] and 1 or 0
    elseif k == 0xBBC67A6F965C688A then return g.on[h][c] and 1 or 0 else error("unknown native") end end }
  E.exports = { vorp_core = { GetCore = function() return { Callback = { TriggerAwait = function(_, ids) g.asked = g.asked + 1 local t = {} for _, i in ipairs(ids) do t[#t + 1] = { id = i, comps = g.db[i] } end return t end } } end }, vorp_inventory = { equippedWeapons = function() return g.worn end } }
  assert(loadfile("E:/VORPCore-Fivem/server-data/resources/[VORP]/vorp_weaponsv2/client/keepparts.lua", "t", E))()
  g.run = function(s) for _ = 1, s * 4 do assert(coroutine.resume(g.main)) for i = #g.later, 1, -1 do local l = g.later[i] if g.now >= l[1] then table.remove(g.later, i) l[2]() end end end end
  local id = 100 g.model = function(name) id = id + 1 return { e = id, h = E.joaat(name), p = {} } end
  return g
end
local function parts(...) local t = {} for i, v in ipairs({ ... }) do t[i] = { name = v, model = 9 } end return t end
for _, shows in ipairs({ true, false }) do
  local g = game(shows) local E = g.E local C, S, P = E.joaat("CARCANO"), E.joaat("PUMP"), E.joaat("PISTOL_M")
  g.db = { [4] = parts(1, 2), [5] = parts(3), [6] = parts(4), [7] = parts(5), [8] = parts(4) }
  g.worn = { { id = 4, name = "CARCANO" }, { id = 5, name = "PUMP" }, { id = 6, name = "PISTOL_M" } } g.on = { [C] = {}, [S] = {}, [P] = {} }
  g.objs = { [9] = g.model("CARCANO"), [10] = g.model("PUMP"), [2] = g.model("PISTOL_M") } g.run(6)
  ok(g.objs[9].p[1] and g.objs[9].p[2] and g.objs[10].p[3] and g.objs[2].p[4], "login: the parts show on every gun") ok(not g.objs[9].p[3] and not g.objs[2].p[1], "each its own")
  ok(g.ped == 4, "the player re-grips once at most") ok(#g.log == 3, "logged once a gun")
  local p, o = g.ped, g.obj g.run(120) ok(g.ped == p and g.obj == o and g.asked == 1, "then left alone")
  for i = 1, 3 do g.objs[9] = nil g.objs[0] = g.model("CARCANO") g.run(12) g.objs[0] = nil g.objs[9] = g.model("CARCANO") g.run(12) end ok(g.obj - o <= 2, "at most one touch (its 2 parts) per equip")
  ok(g.ped == p, "without touching the player")
  o = g.obj for _ = 1, 40 do g.objs[9] = g.model("CARCANO") g.run(.25) end ok(g.obj - o == 0, "a model that keeps changing is not chased: " .. g.obj - o)
  g.run(15) g.dead = true g.run(2) g.on = { [C] = {}, [S] = {}, [P] = {} } g.objs = { [9] = g.model("CARCANO") } g.dead = false g.run(6) ok(g.objs[9].p[1] and g.ped == p + 4, "back after death, once")
  g.refuse = 8 p, o = g.ped, g.obj E.PartsChanged(5, parts(8)) g.objs[10] = g.model("PUMP") g.run(120) ok(g.ped - p == 1 and g.obj - o <= 1, "a refused part: one try each way") g.refuse = nil
  -- two of the same, different parts
  g.run(12) g.on = { [P] = {} } g.worn = { { id = 6, name = "PISTOL_M" }, { id = 7, name = "PISTOL_M", used2 = true } } g.objs = { [0] = g.model("PISTOL_M"), [1] = g.model("PISTOL_M") } p, o = g.ped, g.obj
  for _ = 1, 30 do g.objs[1] = g.model("PISTOL_M") g.run(2) end ok(g.ped == p and g.obj == o, "both in the hands, the left one replaced all the time: nothing is touched")
  g.objs = { [2] = g.model("PISTOL_M"), [3] = g.model("PISTOL_M") } g.run(6) g.objs = { [0] = g.objs[2], [1] = g.objs[3] }
  ok(g.objs[0].p[4] and g.objs[1].p[5] and not g.objs[0].p[5] and not g.objs[1].p[4] and g.ped == p, "two of the same: each its own")
  g.worn = {} g.run(3) -- both put away and taken again
  g.worn = { { id = 6, name = "PISTOL_M" }, { id = 8, name = "PISTOL_M", used2 = true } } g.objs = { [2] = g.model("PISTOL_M"), [3] = g.model("PISTOL_M") } g.run(8)
  ok(g.objs[2].p[4] and g.objs[3].p[4], "two of the same with the same parts, in the holsters")
  g.worn = {} g.run(3) g.on = { [P] = {} } g.objs = { [0] = g.model("PISTOL_M"), [1] = g.model("PISTOL_M") } p, o = g.ped, g.obj
  g.worn = { { id = 6, name = "PISTOL_M" }, { id = 8, name = "PISTOL_M", used2 = true } } for _ = 1, 30 do g.objs[1] = g.model("PISTOL_M") g.run(2) end
  ok(g.ped - p == 1 and g.obj == o, "login with two pistols in the hands: one give, nothing after")
  g.worn = { { id = 6, name = "PISTOL_M" } } g.run(8) ok(g.ped - p == 1, "one put away: the other keeps its parts, no second give")
end
print(n .. " keep-parts checks passed")

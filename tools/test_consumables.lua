-- Runs the real server and client code of vorp_metabolism (and the healing half of vorp_medic) with a pretend game.
local R = "E:/VORPCore-Fivem/server-data/resources/[VORP]/"
local pass, fail = 0, 0
local function check(ok, what) if ok then pass = pass + 1 else fail = fail + 1 print("FAIL " .. what) end end
local clock, threads = 0, {}
local function run(f, ...) local co = coroutine.create(f) local ok, e = coroutine.resume(co, ...) assert(ok, e)
  if coroutine.status(co) ~= "dead" then threads[#threads+1] = { co = co, at = clock + (e or 0) } end end
local function advance(ms) local goal = clock + ms
  while clock < goal do clock = clock + 10
    local due = {} for i = #threads, 1, -1 do if threads[i].at <= clock then due[#due+1] = table.remove(threads, i) end end
    for _, t in ipairs(due) do local ok, e = coroutine.resume(t.co) assert(ok, e)
      if coroutine.status(t.co) ~= "dead" then t.at = clock + (e or 0) threads[#threads+1] = t end end end end
local tips, saved, props, anims, bag, models, usable = {}, 0, {}, 0, {}, {}, {}
local health, cores, dead, broken, overlap, created = 100, { [0]=50, [1]=50 }, false, false, 0, 0
local function live() local n = 0 for _ in pairs(props) do n = n + 1 end return n end
local function env(server)
  local E = setmetatable({}, { __index = _G }) E._G = E
  E.H = {} E.source = 7
  E.Wait = function(ms) coroutine.yield(ms) end
  E.CreateThread = function(f) run(f) end
  E.GetGameTimer = function() return clock end
  E.RegisterNetEvent = function(n, f) if f then E.H[n] = f end end E.AddEventHandler = E.RegisterNetEvent
  E.GetCurrentResourceName = function() return "vorp_metabolism" end
  E.exports = { vorp_core = { GetCore = function() return {
      NotifyRightTip = function(a) tips[#tips+1] = a end, NotifyTip = function(_, a) tips[#tips+1] = a end,
      getUser = function() return { getUsedCharacter = { status = "", setStatus = function() saved = saved + 1 end } } end } end },
    vorp_inventory = { registerUsableItem = function(_, n, f) usable[n] = f end, closeInventory = function() end,
      subItemById = function(_, _, id) if (bag[id] or 0) < 1 then return false end bag[id] = bag[id] - 1 return true end,
      canCarryItem = function() return true end, addItem = function(_, _, n, c) bag[n] = (bag[n] or 0) + c end } }
  E.json = { encode = function() return "{}" end, decode = function() return { Hunger = 100, Thirst = 100, Metabolism = 0 } end }
  return E
end
local sv, cl = env(true), env(false)
local function fire(E, n, ...) assert(E.H[n], "no handler " .. n) run(E.H[n], ...) end
sv.TriggerClientEvent = function(n, _, ...) fire(cl, n, ...) end
cl.TriggerServerEvent = function(n, ...) fire(sv, n, ...) end
local noop = function() end
for _, n in ipairs{"AnimpostfxPlay","AnimpostfxStop","RequestAnimDict","RemoveAnimDict","SetModelAsNoLongerNeeded","AttachEntityToEntity","ClearPedSecondaryTask","StopAnimTask","ClearPedTasks","PlaySoundFrontend","EnableAttributeOverpower","SendNUIMessage","TaskItemInteraction_2"} do cl[n] = noop end
cl.PlayerPedId = function() return 1 end cl.PlayerId = function() return 0 end cl.IsPlayerDead = function() return dead end
cl.GetEntityCoords = function() return { x=0, y=0, z=0 } end cl.joaat = function(s) return s end
cl.IsModelValid = function() return not broken end cl.RequestModel = function(h) models[h] = clock + 300 end
cl.HasModelLoaded = function(h) return models[h] and clock >= models[h] end cl.HasAnimDictLoaded = function() return not broken end
cl.CreateObject = function(h) assert(models[h] and clock >= models[h], "object made before its model loaded") created = created + 1 props[created] = h if live() > 2 then overlap = overlap + 1 end return created end
cl.DoesEntityExist = function(p) return props[p] ~= nil end cl.DeleteEntity = function(p) props[p] = nil end
cl.TaskPlayAnim = function() anims = anims + 1 end cl.GetEntityBoneIndexByName = function() return 1 end
cl.IsPedMale = function() return true end
cl.GetAttributeCoreValue = function(_, c) return cores[c] end cl.GetEntityHealth = function() return health end cl.SetEntityHealth = function(_, h) health = h end
local interact = 0
cl.Citizen = { InvokeNative = function(h, _, c, v) if h == 0xC6258F41D86676E0 then assert(math.type(v) == "integer" and v <= 100) cores[c] = v elseif h == 0xEC7E480FF8BD0BED then return clock < interact and 1 or false end end }
cl.PROPS = {} local hud = 0 cl.NUIEvents = { UpdateHUD = function() hud = hud + 1 end } cl.PlayerStatus = {}
for _, E in ipairs{ sv, cl } do for _, f in ipairs{ "config.lua", "extra_items.lua", "languages/translation.lua" } do assert(loadfile(R.."vorp_metabolism/"..f, "t", E))() end end
assert(loadfile(R.."vorp_metabolism/server/server.lua", "t", sv))()
assert(loadfile(R.."vorp_metabolism/client/useItemsActions.lua", "t", cl))()
local function use(n) usable[n]({ source = 7, item = { id = n, mainid = n, label = n } }) end
-- before the character is loaded: refused, kept
cl.H["vorpmetabolism:StartFunctions"] = noop
bag.steak = 1 use("steak") check(bag.steak == 1, "kept while loading")
for _, v in ipairs(cl.Config.ItemsToUse) do local n = v.Name
  cl.PlayerStatus = { Hunger = 100, Thirst = 100, Metabolism = 0 } health, cores[0], cores[1] = 100, 40, 40
  cl.H.x = nil bag[n] = 3 local h0, s0, a0, c0 = hud, saved, anims, created interact = clock + 4000
  use(n) advance(50)
  check(bag[n] == 2, n .. " taken once")
  check(cl.PlayerStatus.Hunger == math.min(1000, 100 + (v.Hunger or 0)) and cl.PlayerStatus.Thirst == math.min(1000, 100 + (v.Thirst or 0)), n .. " food/water")
  check((v.Hunger or 0) + (v.Thirst or 0) + (v.OuterCoreHealth or 0) > 0, n .. " does something")
  check(health == 100 + (v.OuterCoreHealth or 0), n .. " health")
  check(hud > h0 and saved > s0, n .. " shown and saved at once")
  advance(700) check(created > c0, n .. " has its prop")
  if v.Animation ~= "coffee" and v.Animation ~= "stew" then check(anims == a0 + 1, n .. " animation") end
  use(n) advance(50) check(bag[n] == 2, n .. " second one refused and kept while busy")
  advance(9000) check(live() == 0, n .. " prop cleaned up")
  use(n) advance(50) check(bag[n] == 1, n .. " works again afterwards") advance(9000)
end
-- a long coffee, then food: cup put down first
interact = clock + 60000 bag.consumable_coffee = 1 bag.steak = 5 use("consumable_coffee") advance(4500) check(live() == 1, "still holding the cup")
use("steak") advance(1000) check(bag.steak == 4 and live() == 1, "cup put down, steak eaten") advance(9000) check(live() == 0, "all tidy")
dead = true use("steak") advance(100) check(bag.steak == 4, "kept when dead") dead = false advance(3000)
broken = true use("steak") advance(10000) check(bag.steak == 3, "still feeds without a model") broken = false
use("steak") advance(50) check(bag.steak == 2, "not stuck after that") advance(9000)
bag.steak = 0 use("steak") advance(50) local h = cl.PlayerStatus.Hunger check(tips[#tips], "x") bag.steak = 1 use("steak") advance(50) check(bag.steak == 0, "not stuck after an empty stack")
check(overlap == 0, "never two things at once")
print(#cl.Config.ItemsToUse .. " items", pass .. " passed", fail .. " failed") os.exit(fail == 0)

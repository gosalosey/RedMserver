-- Runs the real reload code of vorp_inventory (client) and the real box-opening code of vorp_weaponsv2 (server) with a pretend gun.
local R = "E:/VORPCore-Fivem/server-data/resources/[VORP]/"
local function read(f) return (io.open(R .. f, "rb"):read("a"):gsub("\r", "")) end
local function cut(t, a, b) local i = assert(t:find(a, 1, true), a) local j = assert(t:find(b, i, true), b) return t:sub(i, j - 1) end
local n = 0
local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end

local E = setmetatable({}, { __index = _G }) E._G = E
E.joaat = function(s) return s end E.GetHashKey = E.joaat
-- server
local S = setmetatable({}, { __index = _G })
assert(load(read("vorp_weaponsv2/config/ammo.lua"), "cfg", "t", (function() S.Config = {} return S end)()))()
local belt, cbs, satchel, saved = {}, {}, {}, nil
S.Core = { Callback = { Register = function(k, f) cbs[k] = f end } } S.AddEventHandler = function() end
S.inventory = {
  getItem = function(_, _, name) if (satchel[name] or 0) > 0 then return { id = name } end end,
  subItemById = function(_, _, id) if (satchel[id] or 0) < 1 then return false end satchel[id] = satchel[id] - 1 return true end,
  addItem = function(_, _, k, c) satchel[k] = (satchel[k] or 0) + c end,
  getUserAmmo = function() return belt end,
  addBullets = function(_, _, k, q) if k == "AMMO_SHOTGUN_EXPRESS_EXPLOSIVE" then return false end belt[k] = (belt[k] or 0) + q for a, v in pairs(belt) do E.PLAYER_AMMO_INFO.ammo[a] = v end return true end }
assert(load(cut(read("vorp_weaponsv2/server/server.lua"), "local boxes, opening", "local function contain("), "srv", "t", S))()
-- client
local gun = { kind = "AMMO_REVOLVER", clip = 0, max = 6, total = 0 }
local tips, rec, time, reloading = {}, {}, 0, 0
E.PLAYER_AMMO_INFO = { ammo = {} } E.CACHE = { Ped = 1, Player = 1, Weapon = "WEAPON_REVOLVER" } E.LANG = setmetatable({}, { __index = function(_, k) return k end })
E.CONFIG = { RELOAD_WAIT = 0 } E.SHARED_DATA = { AMMO_TYPE_HASH = setmetatable({}, { __index = function(_, k) return k end }),
  AMMO_TYPES = { G = { AMMO_REVOLVER = 1, AMMO_REVOLVER_EXPRESS = 1, AMMO_REVOLVER_SPLIT_POINT = 1 } } }
E.CORE = { NotifyRightTip = function(m) tips[#tips + 1] = m end, Callback = { TriggerAwait = function(k, ...) local r cbs[k](1, function(v) r = v end, ...) return r end } }
local weapon = { getUsed = function() return true end, getUsed2 = function() return false end, getName = function() return "WEAPON_REVOLVER" end, getDefaultClipSize = function() return 6 end,
  addAmmoToClip = function(_, k, a) rec[k] = math.min(6, (rec[k] or 0) + a) belt[k] = math.max(0, (belt[k] or 0) - a) end }
E.PLAYER_INVENTORY = { WEAPONS = { [5] = weapon } } E.NUI_SERVICE = { INVENTORY = { UPDATE_WEAPON = function() end } } E.UTILS = {} E.LocalPlayer = { state = {} }
E.SendNUIMessage = function() end E.TriggerServerEvent = function(k, w) if k == "vorpinventory:updateweapons" then for _, v in pairs(w) do rec[v.ammoTypeName] = math.max(0, (rec[v.ammoTypeName] or 0) - v.fired) end end end
E.GetWeapontypeGroup = function() return "G" end E.IsAmmoTypeValidForWeapon = function() return 1 end
E.GetCurrentPedWeaponEntityIndex = function(_, p) return p == 0 and 77 or "WEAPON_UNARMED" end
E.GetCurrentPedWeapon = function() return true, "WEAPON_REVOLVER" end E.GetCurrentPedWeaponAmmoType = function() return gun.kind end
E.GetAmmoInClip = function() return true, gun.clip end E.GetMaxAmmoInClip = function() return gun.max end E.GetAmmoInPedWeapon = function() return gun.total end
E.SetAmmoTypeForPedWeapon = function(_, _, k) gun.kind = k end E.SetPedAmmo = function(_, _, a) gun.total = a end E.AddAmmoToPedByType = function(_, _, a) gun.total = gun.total + a end
E.MakePedReload = function() gun.clip = math.min(gun.max, gun.total) reloading = 3 end E.IsPedReloading = function() reloading = reloading - 1 return reloading > 0 end E.TaskReloadWeapon = function() end
E.IsPlayerFreeAiming = function() return false end E.DisableControlAction = function() end E.GetGameTimer = function() time = time + 1 return time end E.Wait = function() end E.SetTimeout = function(_, f) f() end
local src = cut(read("vorp_inventory/client/services/ammoService.lua"), "    local WEAPONS_UPDATE ", "    CreateThread(function()\n        repeat Wait(5000) until LocalPlayer.state.IsInSession\n\n        local DisableControlAction")
src = src:gsub("`([^`]*)`", 'joaat("%1")'):gsub("%?%.", ".") .. "\nreturn reloadWeapon, function(k) WEAPONS_UPDATE[5] = k end, function() return isReloading end, beltShow"
E.AddEventHandler = function(k, f) E["on_" .. k] = f end E.CreateThread = function() end E.HasPedGotWeapon = function() return 1 end E.GetObjectIndexFromEntityIndex = function(e) return e end
E.IsPedArmed = function() return 1 end E.IsWeaponMeleeWeapon = function() return 0 end E.IsWeaponThrowable = function() return 0 end
local R_key, shots, stuck, show = assert(load(src, "ammo", "t", E))()
local function set(kind, clip, b, s) gun = { kind = kind, clip = clip, max = 6, total = clip } belt = b satchel = s rec = { [kind] = clip } E.PLAYER_AMMO_INFO.ammo = {} for k, v in pairs(b) do E.PLAYER_AMMO_INFO.ammo[k] = v end tips = {} end
local function same() for k, v in pairs(belt) do if E.PLAYER_AMMO_INFO.ammo[k] ~= v then return false end end return true end

set("AMMO_REVOLVER", 0, {}, { ammorevolvernormal = 14 }) R_key()
ok(gun.clip == 6 and satchel.ammorevolvernormal == 13 and belt.AMMO_REVOLVER == 94 and same(), "empty belt: opens one box and reloads")
gun.clip, gun.total = 0, 0 shots({ ammoTypeName = "AMMO_REVOLVER", fired = 6 }) R_key()
ok(gun.clip == 6 and satchel.ammorevolvernormal == 12 and belt.AMMO_REVOLVER == 188 and same(), "every R stacks one more box")
gun.clip, gun.total = 4, 4 shots({ ammoTypeName = "AMMO_REVOLVER", fired = 2 }) R_key()
ok(gun.clip == 6 and belt.AMMO_REVOLVER == 286 and rec.AMMO_REVOLVER == 6 and same(), "topping up costs two, not six")
R_key() ok(gun.clip == 6 and belt.AMMO_REVOLVER == 386 and satchel.ammorevolvernormal == 10 and #tips >= 1, "full gun: still stacks the belt")
for _ = 1, 9 do R_key() end ok(belt.AMMO_REVOLVER == 986 and satchel.ammorevolvernormal == 4 and gun.clip == 6, "stacks up to the most a belt holds: " .. belt.AMMO_REVOLVER)
set("AMMO_REVOLVER", 1, { AMMO_REVOLVER = 2 }, {}) R_key()
ok(gun.clip == 3 and gun.total == 3 and belt.AMMO_REVOLVER == 0 and same(), "last two bullets go in, the one in the gun stays")
set("AMMO_REVOLVER", 2, { AMMO_REVOLVER = 3 }, { ammorevolvernormal = 1 }) R_key()
ok(gun.clip == 6 and satchel.ammorevolvernormal == 0 and belt.AMMO_REVOLVER == 99, "short belt: box opened first")
set("AMMO_REVOLVER", 0, {}, { ammorevolverexpress = 2 }) R_key()
ok(gun.clip == 6 and gun.kind == "AMMO_REVOLVER_EXPRESS" and satchel.ammorevolverexpress == 1, "only express ammo: uses that")
set("AMMO_REVOLVER", 0, { AMMO_REVOLVER_SPLIT_POINT = 9 }, { ammorevolverexpress = 2 }) R_key()
ok(gun.kind == "AMMO_REVOLVER_SPLIT_POINT" and gun.clip == 6 and satchel.ammorevolverexpress == 2, "other kind already in the belt goes first")
set("AMMO_REVOLVER", 3, {}, { ammorevolverexpress = 2 }) R_key()
ok(gun.clip == 3 and gun.kind == "AMMO_REVOLVER" and satchel.ammorevolverexpress == 2 and #tips == 1, "kinds are never mixed in a clip")
set("AMMO_REVOLVER", 0, {}, { ammoriflenormal = 5 }) R_key()
ok(gun.clip == 0 and satchel.ammoriflenormal == 5 and tips[1] == "You have no ammo for this gun." and not stuck(), "wrong ammo: says so, not stuck")
satchel.ammorevolvernormal = 1 R_key() ok(gun.clip == 6, "works right after buying some")
local a0 = belt.AMMO_REVOLVER cbs["vorp_weapons:openBox"](1, function(v) ok(v == false, "made-up ammo refused") end, { "AMMO_FREE", 5, {} }) ok(belt.AMMO_REVOLVER == a0, "nothing for free")
satchel.ammoshotgunexplosive = 1 cbs["vorp_weapons:openBox"](1, function(v) ok(v == false, "refused") end, { "AMMO_SHOTGUN_EXPRESS_EXPLOSIVE" }) ok(satchel.ammoshotgunexplosive == 1, "a box that does not fit the belt comes back")
-- the gun shows the belt as spare ammo; a reload the game does by itself is paid from the belt
set("AMMO_REVOLVER", 6, { AMMO_REVOLVER = 100 }, {}) rec.AMMO_REVOLVER = 6 show()
ok(gun.total == 106, "shows 6 | 100: " .. gun.total)
gun.clip, gun.total = 4, 104 shots({ ammoTypeName = "AMMO_REVOLVER", fired = 2 }) show() ok(gun.total == 104 and belt.AMMO_REVOLVER == 100, "shooting: belt untouched")
gun.clip = 6 show() ok(belt.AMMO_REVOLVER == 98 and rec.AMMO_REVOLVER == 6 and gun.total == 104 and same(), "the game reloaded: two came off the belt")
show() show() ok(belt.AMMO_REVOLVER == 98, "counted once")
gun.clip, gun.total = 0, 98 shots({ ammoTypeName = "AMMO_REVOLVER", fired = 6 }) show() R_key() show()
ok(gun.clip == 6 and belt.AMMO_REVOLVER == 92 and gun.total == 98 and same(), "R after that: no double charge: " .. belt.AMMO_REVOLVER .. " " .. gun.total)
print(n .. " reload checks passed")

-- an EMPTY bow (it does not say which arrows it takes): loaded from a box of arrows in the satchel when equipped
do
  local bowRec = {}
  local bow = { getUsed = function() return true end, getUsed2 = function() return false end, getName = function() return "WEAPON_BOW" end, getDefaultClipSize = function() return 20 end,
    addAmmoToClip = function(_, k, a) bowRec[k] = (bowRec[k] or 0) + a belt[k] = math.max(0, (belt[k] or 0) - a) end }
  E.PLAYER_INVENTORY.WEAPONS[9] = bow
  E.SHARED_DATA.AMMO_TYPES.G = { AMMO_ARROW = 1, AMMO_ARROW_FIRE = 1, AMMO_ARROW_SMALL_GAME = 1 }
  E.GetCurrentPedWeapon = function(_, _, at) return true, at == 8 and "WEAPON_BOW" or "WEAPON_UNARMED" end
  E.GetCurrentPedWeaponEntityIndex = function(_, at) return at == 8 and 88 or 0 end
  E.GetCurrentPedWeaponAmmoType = function() return gun.kind end
  local function bowGame(b, s) gun = { kind = nil, clip = 0, max = 20, total = 0 } belt = b satchel = s E.PLAYER_AMMO_INFO.ammo = {} for k, v in pairs(b) do E.PLAYER_AMMO_INFO.ammo[k] = v end bowRec = {} tips = {} end
  bowGame({}, { ammoarrownormal = 1 })
  E["on_vorp_inventory:bowEquipped"](9)
  ok(gun.total == 20 and gun.kind == "AMMO_ARROW" and bowRec.AMMO_ARROW == 20 and satchel.ammoarrownormal == 0, "empty bow, box in satchel: 20 arrows in, box used " .. tostring(gun.total))
  bowGame({ AMMO_ARROW_FIRE = 5 }, {})
  E["on_vorp_inventory:bowEquipped"](9)
  ok(gun.total == 5 and gun.kind == "AMMO_ARROW_FIRE" and (belt.AMMO_ARROW_FIRE or 0) == 0, "empty bow, fire arrows in belt: loaded")
  bowGame({}, {})
  E["on_vorp_inventory:bowEquipped"](9)
  ok(gun.total == 0 and tips[#tips] == "noMoreArrows", "no arrows anywhere: says so")
  bowGame({ AMMO_ARROW = 50 }, {}) gun.total = 3 gun.kind = "AMMO_ARROW"
  E["on_vorp_inventory:bowEquipped"](9)
  ok(gun.total == 3, "a bow that has arrows is left alone on equip")
end
print(n .. " reload checks passed (with bows)")

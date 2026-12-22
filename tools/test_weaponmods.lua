-- vorp_weaponsv2 weapon parts: the real server code in a pretend server. Nobody gets parts they did not pay for.
local W = "E:/VORPCore-Fivem/server-data/resources/[VORP]/vorp_weaponsv2/"
local n = 0
local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end
local json = dofile("C:/Users/Jay/AppData/Local/Temp/claude/s/221319756679/scratchpad/minijson.lua")
local E = setmetatable({}, { __index = _G })
local M = { __sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, getmetatable(a)) end, __len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end }
E.vector3 = function(x, y, z) return setmetatable({ x = x, y = y, z = z }, M) end
E.vector4 = function(x, y, z, w) return setmetatable({ x = x, y = y, z = z, w = w }, M) end
E.json = json
local H, sent, pos = {}, {}, nil
local char = { charIdentifier = 7, money = 100, gold = 0, job = "none", jobGrade = 0 }
char.removeCurrency = function(_, v) char.money = char.money - v end
local rows = {}
E.exports = { vorp_core = { GetCore = function() return { getUser = function() return { getUsedCharacter = char } end, NotifyRightTip = function() end, NotifyObjective = function() end, Callback = { Register = function(k, f) H[k] = f end } } end }, vorp_inventory = setmetatable({}, { __index = function() return function() end end }) }
E.MySQL = { single = { await = function(_, a) local r = rows[a[1]] return r and r.char == a[2] and r or nil end }, update = { await = function(_, a) rows[a[2]].comps = a[1] end }, query = function() end }
E.MySQL.query = setmetatable({}, { __index = { await = function(_, a) local t = {} for id, r in pairs(rows) do if r.char == a[1] then t[#t + 1] = { id = id, name = r.name, label = r.name:lower(), comps = r.comps } end end table.sort(t, function(x, y) return x.id < y.id end) return t end }, __call = function() end })
E.LoadResourceFile = function(_, f) local h = io.open(W .. f) local s = h:read("a") h:close() return s end
E.GetCurrentResourceName = function() return "vorp_weaponsv2" end
E.RegisterServerEvent = function(k, f) H[k] = f end E.RegisterNetEvent = E.RegisterServerEvent E.AddEventHandler = E.RegisterServerEvent
E.TriggerClientEvent = function(k, _, a) sent[#sent + 1] = { k, a } end
local copied = {} E.TriggerEvent = function(k, id, l) if k == "vorp_inventory:partsBought" then copied[id] = l end end
E.GetPlayerPed = function() return 1 end E.GetEntityCoords = function() return pos end
E.CreateThread = function() end E.Wait = function() end E.PerformHttpRequest = function() end
for _, f in ipairs({ "config/weapons.lua", "config/language.lua", "config/ammo.lua", "config/config.lua", "config/comprice.lua", "server/server.lua" }) do assert(loadfile(W .. f, "t", E))() end
local C = E.Config
-- the menu's prices are the old ones, part for part (the old code, run on every part)
local h = io.open("E:/VORPCore-Fivem/backups/weaponmods/vorp_weaponsv2/client/client.lua") local old = h:read("a") h:close()
local body = old:match('AddEventHandler%("vorp_weapons:initalizing", function%(%)\n(.-)\nend%)\n')
body = body:gsub("comps = json.decode%b()", "comps = ALL"):gsub("Wait%(1000%)", "")
local all = json.decode(E.LoadResourceFile(nil, "wepcomps.json"))
local OE = setmetatable({ ALL = all, Config = C }, { __index = _G })
assert(load(body, "old", "t", OE))()
local checked = 0
for _, list in pairs(all) do for _, l in pairs(list) do if l.confirmed == 1 then ok(E.CompPrice(l) == l.price, "same price for " .. tostring(l.label)) checked = checked + 1 end end end
ok(checked > 2000, "all parts priced: " .. checked)
-- buying
local function buy(id, names) sent = {} H["vorp_weapons:buymods"](id, names) return sent[1] and sent[1][1] end
local shop = C.General.customizeAtStores[1]
pos = E.vector3(shop.x, shop.y + 1, shop.z)
local function part(weapon, comp, i) local k = 0 for _, l in pairs(all[weapon]) do if l.confirmed == 1 and l.comp == comp then k = k + 1 if k == (i or 1) then return l end end end end
rows[5] = { name = "WEAPON_REVOLVER_CATTLEMAN", comps = "[]", char = 7 }
rows[6] = { name = "WEAPON_REVOLVER_CATTLEMAN", comps = "[]", char = 99 }
rows[8] = { name = "WEAPON_MELEE_KNIFE", comps = "[]", char = 7 }
local g1, g2, fr = part("WEAPON_REVOLVER_CATTLEMAN", "gripbody"), part("WEAPON_REVOLVER_CATTLEMAN", "gripbody", 2), part("WEAPON_REVOLVER_CATTLEMAN", "frame")
E.source = 1
ok(buy(5, { g1.name, fr.name }) == "vorp_weapons:applymods" and char.money == 100 - g1.price - fr.price, "pays the server's prices")
ok(#json.decode(rows[5].comps) == 2, "saved")
local m = char.money
ok(buy(5, { g1.name, fr.name }) == "vorp_weapons:applymods" and char.money == m, "parts you already have are free")
ok(buy(5, { g1.name }) and char.money == m and #json.decode(rows[5].comps) == 1, "taking one off is free")
ok(buy(5, { g1.name, g2.name }) == "vorp_weapons:nomods" and char.money == m, "two grips at once refused")
ok(buy(6, { g1.name }) == "vorp_weapons:nomods" and rows[6].comps == "[]", "someone else's gun refused")
local mine = {} for _, l in pairs(all.WEAPON_REVOLVER_CATTLEMAN) do mine[l.name] = true end
local other for _, l in pairs(all.WEAPON_PISTOL_MAUSER) do if l.confirmed == 1 and not mine[l.name] then other = l break end end
ok(other and buy(5, { other.name }) == "vorp_weapons:nomods", "another gun's own part refused")
ok(buy(5, { 12345 }) == "vorp_weapons:nomods" and buy("5", { g1.name }) == "vorp_weapons:nomods" and buy(5, "x") == "vorp_weapons:nomods", "nonsense refused")
local k = part("WEAPON_MELEE_KNIFE", "frame") m = char.money
ok(buy(8, { k.name }) == "vorp_weapons:applymods" and char.money == m - k.price, "a knife can be done")
char.money = 1 ok(buy(5, { g1.name, fr.name, part("WEAPON_REVOLVER_CATTLEMAN", "barrel").name }) == "vorp_weapons:nomods" and char.money == 1, "no money, no parts")
char.money = 100 pos = E.vector3(0, 0, 0) ok(buy(5, { g2.name }) == "vorp_weapons:nomods" and char.money == 100, "only at a gunsmith")
local st = C.General.customizationLocations.Valentine.Pos pos = E.vector3(st.x, st.y, st.z) ok(buy(5, { g2.name }) == "vorp_weapons:applymods", "the old benches work too")
rows[9] = { name = "WEAPON_BOW", comps = "[]", char = 7 }
local got H["vorp_weapons:myWeapons"](1, function(l) got = l end)
local ids = {} for _, w in ipairs(got) do ids[#ids + 1] = w.id end
ok(table.concat(ids, ",") == "5,8", "the list: your own weapons that can take parts: " .. table.concat(ids, ","))
ok(#got[1].comps >= 1, "with the parts on them")
ok(copied[5] and #copied[5] == #json.decode(rows[5].comps) and copied[6] == nil, "the satchel's copy follows")
H["vorp_weapons:partsOf"](1, function(l) got = l end, { 5, 6, 8 })
ok(#got == 2 and got[1].id ~= 6 and got[2].id ~= 6, "parts of your own guns only") ok(#got[1].comps == 1 and got[1].comps[1].name, "with names")
H["vorp_weapons:partsOf"](1, function(l) got = l end, "x") ok(#got == 0, "nonsense refused")
print(n .. " weapon part checks passed")

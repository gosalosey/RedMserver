-- Every plant: is an item, has a picture, can be sold at all nine stores, eaten and/or cooked. Then picking and the specks, pretended.
local V, T = "E:/VORPCore-Fivem/server-data/resources/[VORP]/", "E:/VORPCore-Fivem/tools/"
local n = 0 local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end
local mt = {} mt.__sub = function(a, b) return setmetatable({ x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }, mt) end mt.__len = function(a) return math.sqrt(a.x ^ 2 + a.y ^ 2 + a.z ^ 2) end
local function vec(x, y, z) return setmetatable({ x = x, y = y, z = z }, mt) end
local function env(t) t.vector3 = vec t.vector4 = vec return setmetatable(t, { __index = _G }) end
local function run(f, e) local s = io.open(V .. f, "rb"):read("a"):gsub("^\239\187\191", ""):gsub("`([^`]*)`", "0") return assert(load(s, f, "t", e))() end
local item, usable, pic = {}, {}, {}
for l in io.lines(T .. ".items_now.txt") do local a, u = l:gsub("\r", ""):match("^(.-)\t(%d)") if a then item[a] = true usable[a] = u == "1" end end
for l in io.lines(T .. ".pics_now.txt") do pic[l:gsub("\r", "")] = true end
local H = run("vorp_herbs/config.lua", env({})).Config
local S = env({ Config = {} }) for _, f in ipairs({ "config.lua", "shared/buyitemsCFG.lua", "shared/sellitemsCFG.lua", "shared/economy.lua" }) do run("vorp_stores/" .. f, S) end
local M = env({ Config = {} }) run("vorp_metabolism/config.lua", M) run("vorp_metabolism/extra_items.lua", M)
local C = env({}) run("vorp_crafting/config.lua", C) local oldCount = #C.Config.Crafting run("vorp_crafting/herb_recipes.lua", C)
local eats, used, made = {}, {}, {}
for _, v in ipairs(M.Config.ItemsToUse) do ok(not eats[v.Name], "listed twice: " .. v.Name) eats[v.Name] = v end
for i, r in ipairs(C.Config.Crafting) do for _, x in ipairs(r.Items) do used[x.name] = true if i > oldCount then ok(item[x.name], "ingredient " .. x.name) end end
  if i > oldCount then for _, x in ipairs(r.Reward) do made[x.name] = r ok(item[x.name] and pic[x.name .. ".png"], "dish: item and picture " .. x.name) ok(not r.Desc:find("_"), "plain words: " .. r.Desc) end end end
for x in pairs(made) do if not ({ seasoning = 1, flour = 1, cloth = 1, fibers = 1 })[x] then ok(eats[x] and usable[x], "can be eaten: " .. x) end end
local stores = { "Valentine", "Rhodes", "Strawberry", "Blackwater", "Armadillo", "Tumbleweed", "StDenis", "Vanhorn", "Wapiti" }
local plants, notEaten, notCooked = {}, {}, {}
for _, p in ipairs(H.Plants) do for _, x in ipairs(p.reward) do plants[x] = true end end
for x in pairs(plants) do
  ok(item[x], "is an item: " .. x) ok(pic[x .. ".png"], "picture: " .. x)
  if eats[x] then ok(usable[x], "usable: " .. x) else notEaten[#notEaten + 1] = x end
  if not used[x] then notCooked[#notCooked + 1] = x end
  for _, s in ipairs(stores) do local hits, tab = 0, false
    for _, i in ipairs(S.Config.SellItems[s]) do if i.itemName == x then hits = hits + 1 ok(i.sellprice > 0 and i.randomprice > 0 and i.randomprice < .5, "price " .. x) for _, k in ipairs(S.Config.Stores[s].category) do tab = tab or k.Type == i.category end end end
    ok(hits == 1 and tab, x .. " sells once at " .. s .. ": " .. hits) end
end
table.sort(notEaten) table.sort(notCooked) print("not eaten: " .. table.concat(notEaten, ", ")) print("in no recipe: " .. table.concat(notCooked, ", "))
-- no money machine: what the shops sell must not become worth more by these recipes
local buy, sell = {}, {} for k, t in pairs({ BuyItems = buy, SellItems = sell }) do for _, l in pairs(S.Config[k]) do for _, i in ipairs(l) do t[i.itemName] = i.buyprice or i.sellprice end end end
for i = oldCount + 1, #C.Config.Crafting do local r, cost, all = C.Config.Crafting[i], 0, true for _, x in ipairs(r.Items) do if buy[x.name] then cost = cost + buy[x.name] * x.count else all = false end end
  if all then ok((sell[r.Reward[1].name] or 0) * r.Reward[1].count <= cost, "money machine: " .. r.Text) end end

-- picking, on the server
local now, cb, ev, sent, bag, me, os_now = 10000, nil, {}, {}, {}, vec(0, 0, 0), 1000
local SE = env({ source = 1, Import = function() return { Config = H } end, GetGameTimer = function() return now end, os = { time = function() return os_now end },
  RegisterNetEvent = function(k, f) ev[k] = f end, AddEventHandler = function(k, f) ev[k] = f end, TriggerClientEvent = function(k, to, l) sent[#sent + 1] = { to, l } end,
  GetPlayerPed = function() return 1 end, GetEntityCoords = function() return me end, SetTimeout = function() end, table = setmetatable({ wipe = function() end }, { __index = table }),
  exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function() end, Callback = { Register = function(_, f) cb = f end } } end },
    vorp_inventory = { canCarryItem = function() return true end, getItemDB = function(_, x) return item[x] and { label = x } or nil end, addItem = function(_, _, x, c) bag[x] = (bag[x] or 0) + c end } } })
do local s = io.open(V .. "vorp_herbs/server/server.lua"):read("a"):gsub("<const>", "") assert(load(s, "server", "t", SE))() end
local sage for i, p in ipairs(H.Plants) do if p.reward[1] == "Desert_Sage" then sage = i end end
local a, b local function pick(...) a, b = nil, nil cb(1, function(x, y) a, b = x, y end, ...) return a, b end
ok(pick(sage, vec(2, 0, 0), true) == true and bag.Desert_Sage, "picked") ok(sent[1][1] == -1 and sent[1][2]["2.0_0.0_0.0"] == 60, "everybody is told")
ok(pick(sage, vec(3, 0, 0), true) == false, "not twice in a second") now = now + 4000
ok(select(2, pick(sage, vec(2, 0, 0), true)) == true, "already picked") now = now + 4000
ok(pick(sage, vec(50, 0, 0), true) == false, "not from afar") ok(pick(sage, vec(2, 1, 0), false) == false, "wrong kind") ok(pick(sage, "x", true) == false and pick(999, vec(0, 0, 0), true) == false and pick(sage, { x = 0 / 0, y = 0, z = 0 }, true) == false, "nonsense") now = now + 4000
for i, p in ipairs(H.Plants) do now = now + 4000 me = p.coords or vec(i * 50, 0, 0) ok(pick(i, p.coords or me, not p.islocation) == true, "every plant can be picked: " .. i .. " " .. p.name) end
ev["vorp_herbs:whatIsPicked"]() ok(sent[#sent][1] == 1 and next(sent[#sent][2]), "a newcomer is told too") os_now = 2000 ev["vorp_herbs:whatIsPicked"]() ok(not next(sent[#sent][2]), "until they are back")

-- the specks and the prompt, in the game
local function joaat(s) local h = 0 for i = 1, #s do h = (h * 31 + s:byte(i)) & 0xFFFFFFFF end return h end
local objs, threads, on, prompts, cev, fail, k = {}, {}, {}, {}, {}, {}, 0 now = 0 me = vec(5000, 5000, 0)
local prompt = { Register = function(_, d, f) local p = { at = d.locations[1], pick = f } prompts[p] = true p.Destroy = function() prompts[p] = nil end return p end }
local CE = env({ Import = function() return { Config = H, Object = { Create = function() return { Delete = function() end } end }, Prompts = prompt } end, CACHE = { Ped = 1 }, LocalPlayer = { state = { IsInSession = true } },
  Wait = function(ms) now = now + ms coroutine.yield() end, CreateThread = function(f) threads[#threads + 1] = coroutine.create(f) end, SetTimeout = function() end, GetGameTimer = function() return now end,
  joaat = joaat, GetHashKey = joaat, GetGamePool = function() local t = {} for i, o in pairs(objs) do if not o.hidden then t[#t + 1] = i end end return t end,
  GetEntityModel = function(e) local h = joaat(objs[e].m) return h >= 2 ^ 31 and h - 2 ^ 32 | 0 or h end, GetEntityCoords = function(e) if e == 1 then return me end return objs[e].c end, DoesEntityExist = function() return 1 end,
  GetClosestObjectOfType = function(x, y, z, r, h) for i, o in pairs(objs) do if o.hidden and joaat(o.m) == h and #(o.c - vec(x, y, z)) <= r then return i end end return 0 end,
  HasNamedPtfxAssetLoaded = function(a) return a ~= joaat("scr_net_fire_smoke") and 1 or (fail.pack and 0 or 1) end, RequestNamedPtfxAsset = function() end, UseParticleFxAsset = function() end, print = function() end,
  StartParticleFxLoopedAtCoord = function(name, x, y, z) if fail[name] then return 0 end k = k + 1 on[k] = { name, x, y, z } return k end, StopParticleFxLooped = function(h) on[h] = nil end,
  RegisterNetEvent = function(e, f) cev[e] = f end, AddEventHandler = function(e, f) cev[e] = f end, TriggerServerEvent = function() end, GetCurrentResourceName = function() return "h" end,
  exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function() end, Callback = { TriggerAsync = function() end } } end } } })
do local s = io.open(V .. "vorp_herbs/client/client.lua"):read("a"):gsub("<const>", "") assert(load(s, "client", "t", CE))() end
ok(#threads == 2, "two loops")
local function step(c) for _ = 1, c or 4 do assert(coroutine.resume(threads[2])) end end
local function lit() local c = 0 for _ in pairs(on) do c = c + 1 end return c end
local function asks() local t = {} for p in pairs(prompts) do t[#t + 1] = p end return #t, t[1] end
objs = { [10] = { m = "rdr2_bush_desertbroom", c = vec(5005, 5000, 0) }, [11] = { m = "rdr2_bush_desertbroom", c = vec(5009, 5000, 0) }, [12] = { m = "rdr_bush_ficus_aa_sim", c = vec(5000, 5008, 0), hidden = true }, [13] = { m = "rdr_bush_ficus_aa_sim", c = vec(5040, 5000, 0) }, [14] = { m = "p_barrel", c = vec(5001, 5000, 0) } }
fail["scr_mp_collect_pickup_highlight"] = true step(6) ok(lit() == 3 and asks() == 0, "specks on the three near plants, not on a barrel: " .. lit())
for _, o in pairs(on) do ok(o[1] == "scr_mp_item_pickup_highlight", "the next effect if the first is unknown") end
me = vec(5004, 5000, 0) step() local c, p = asks() ok(c == 1 and p.at.label == "Desert Sage" and p.at.coords.x == 5005, "asks at the first")
me = vec(5008, 5000, 0) step() c, p = asks() ok(c == 1 and p.at.coords.x == 5009, "and at the next of the same kind")
cev["vorp_herbs:picked"]({ ["5009.0_5000.0_0.0"] = 60 }) step() for _, o in pairs(on) do ok(o[2] ~= 5009, "no specks on a picked plant") end
now = now + 61000 step() c = 0 for _, o in pairs(on) do if o[2] == 5009 then c = c + 1 end end ok(c == 1, "back when it has grown")
me = vec(6000, 6000, 0) step() ok(lit() == 0 and asks() == 0, "all off when you leave")
for i = 1, 30 do objs[100 + i] = { m = "rdr_bush_ficus_aa_sim", c = vec(6000 + i % 6, 6000 + i // 6, 0) } end step() ok(lit() == 8, "eight at most: " .. lit())
cev["vorp_core:Client:OnPlayerDeath"]() step() ok(lit() == 0, "off when dead") cev["vorp_core:Client:OnPlayerRevive"]() step()
local spot for i, q in ipairs(H.Plants) do if q.placeprop then spot = q end end objs = { [50] = { m = spot.plantModel, c = spot.coords } } me = spot.coords step() c = 0 for _, o in pairs(on) do if o[2] == spot.coords.x then c = c + 1 end end ok(c == 1 and asks() == 0, "a planted bush counts once")
cev.onResourceStop("h") ok(lit() == 0, "off when the script stops")
print(n .. " herb checks passed; " .. #C.Config.Crafting - oldCount .. " new recipes")

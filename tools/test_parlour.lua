-- The real server code of sb_parlour: tips and knife bets. Nobody may make money they did not earn.
local P = "E:/VORPCore-Fivem/server-data/resources/[addons]/sb_parlour/"
local n = 0
local function ok(c, w) if not c then error("FAIL " .. w, 2) end n = n + 1 end
local E = setmetatable({}, { __index = _G })
local H, ms, pos, sent, loop = {}, 1000000, {}, {}, nil
local char = { [1] = { charIdentifier = 11, money = 100 }, [2] = { charIdentifier = 22, money = 5 } }
for _, c in pairs(char) do c.addCurrency = function(_, v) c.money = c.money + v end c.removeCurrency = function(_, v) c.money = c.money - v end end
E.vector3 = function(x, y, z) return { x = x, y = y, z = z } end E.vector4 = function(x, y, z, w) return { x = x, y = y, z = z, w = w } end
E.os = setmetatable({ time = function() return ms // 1000 end }, { __index = os })
E.exports = { vorp_core = { GetCore = function() return { getUser = function(s) return char[s] and { getUsedCharacter = char[s] } end, NotifyRightTip = function(_, m) sent.tip = m end } end } }
E.json = { decode = function() end, encode = function() return "" end } E.LoadResourceFile = function() end E.GetCurrentResourceName = function() return "x" end E.SaveResourceFile = function() end
E.RegisterNetEvent = function(k, f) H[k] = f end E.AddEventHandler = E.RegisterNetEvent E.RegisterCommand = function() end E.IsPlayerAceAllowed = function() return false end
E.CreateThread = function(f) loop = coroutine.create(f) coroutine.resume(loop) end E.Wait = function() coroutine.yield() end
E.GetGameTimer = function() return ms end E.GetPlayerPed = function(s) return pos[tonumber(s)] and tonumber(s) or 0 end E.GetEntityCoords = function(p) return pos[p] end
E.GetPlayers = function() local t = {} for k in pairs(pos) do t[#t + 1] = tostring(k) end return t end
E.TriggerClientEvent = function(k, _, ...) sent[k] = { ... } end
local function fire(src, k, ...) E.source = src H["sb_parlour:" .. k](...) end
for _, f in ipairs({ "config.lua", "server/main.lua" }) do assert(loadfile(P .. f, "t", E))() end
local C = E.Config
local inside = { x = -312.3, y = 799.0, z = 118.5 }
local function go(sec, each) for _ = 1, sec // 5 do ms = ms + 5000 if each then each() end coroutine.resume(loop) end end

-- tips
pos[1] = inside fire(1, "sit")
local m = char[1].money go(600) local got = char[1].money - m
ok(got > 1 and got <= C.Tip.perHour, "sitting there playing pays, no keys needed: " .. got)
go(2400, function() fire(1, "note", 3) end) ok(char[1].money - 100 <= C.Tip.perHour + .001, "no more than the hour allows")
go(3700, function() fire(1, "note", 3) end) ok(char[1].money - 100 > C.Tip.perHour, "a new hour, new change") ok(char[1].money - 100 <= 3 * C.Tip.perHour, "still bounded")
fire(1, "leave") m = char[1].money go(900) ok(char[1].money == m, "no piano, no tips")
pos[1] = { x = 0, y = 0, z = 0 } fire(1, "sit") go(900, function() fire(1, "note", 3) end) ok(char[1].money == m, "no tips outside the saloons") fire(1, "leave")

-- the knife game
pos[1] = inside char[1].money = 100
local function play(level, bet, how, beat)
    sent["sb_parlour:deal"], sent["sb_parlour:result"] = nil, nil
    fire(1, "knife", level, bet) local keys = sent["sb_parlour:deal"][1]
    if not keys then return nil end
    ms = ms + 3500
    for i, k in ipairs(keys) do fire(1, "stab", how(i) and k or 0) if sent["sb_parlour:result"] then break end ms = ms + (beat or 1300) end
    local r = sent["sb_parlour:result"] return r and r[1], r and r[2]
end
local yes, no = function() return true end, function() return false end
for lv, l in ipairs(C.Levels) do
    ms = ms + 4000000 char[1].money = 100
    local won, gain = play(lv, 4, yes) ok(won and math.abs(gain - 4 * l.pays) < .001 and math.abs(char[1].money - 100 - 4 * l.pays) < .001, l.name .. " win")
    char[1].money = 100 local w2, lost = play(lv, 4, no) ok(w2 == false and lost == -4 and char[1].money == 96, l.name .. " loss")
    char[1].money = 100 ok(play(lv, 4, function(i) return i ~= 2 and i ~= 5 end) == true, l.name .. " two cuts still win")
end
ms = ms + 4000000 char[1].money = 100
ok(play(3, 5, yes, 20) == false and char[1].money == 95, "a machine-gun of key presses loses")
ok(play(3, 5, yes, 150) == false and char[1].money == 90, "faster than the knife can move loses")
for i = 1, 60 do play(3, 5, yes) end ok(char[1].money <= 90 + C.WinPerHour + .001, "hourly limit: " .. char[1].money)
ok(play(1, 0, yes) == true, "free game still there") m = char[1].money play(1, 0, no) ok(char[1].money == m, "free game costs nothing")
ms = ms + 4000000
for _, bad in ipairs({ -5, 11, 2.5, "3", 1e9 }) do ok(play(1, bad, yes) == nil and char[1].money == m, "bad bet refused") end
ok(play(9, 1, yes) == nil, "bad level refused")
char[1].money = 2 ok(play(1, 3, yes) == nil and char[1].money == 2, "cannot bet what you do not have") char[1].money = 50
fire(1, "knife", 1, 5) fire(1, "fold") ok(char[1].money == 45, "standing up loses the bet") sent["sb_parlour:result"] = nil fire(1, "stab", 1) ok(not sent["sb_parlour:result"], "and the game is over")
pos[1] = { x = 0, y = 0, z = 0 } ok(play(1, 1, yes) == nil and char[1].money == 45, "only in a saloon")
print(n .. " parlour checks passed")

-- Saloon pastimes (server): who is at which piano, the tips, and the bets on the knife game.
local Core = exports.vorp_core:GetCore()
local FILE = 'pianos.json'
local placed = json.decode(LoadResourceFile(GetCurrentResourceName(), FILE) or '') or {}
local at, sent = {}, {}                                   -- src -> the piano they sit at; src -> notes this second
local games = {}                                          -- src -> the knife game they are in
local purse = {}                                          -- character -> { tips = {..}, knife = {..} }: money made this hour

local function spot(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 then return end
    local c = GetEntityCoords(ped)
    return { x = c.x, y = c.y, z = c.z }
end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function saloon(p) for id, s in pairs(Config.Saloons) do if apart(p, s.at) < Config.Reach then return id, s end end end
local function character(src) local u = Core.getUser(src) return u and u.getUsedCharacter end
local function cents(v) return math.floor(v * 100 + .5) / 100 end
local function made(c, kind)                              -- the hour's account of this character
    local id = tostring(c.charIdentifier)
    purse[id] = purse[id] or {}
    local p = purse[id][kind]
    if not p or os.time() - p.from >= 3600 then p = { from = os.time(), sum = 0 } purse[id][kind] = p end
    return p
end

---------------------------------------------------------------------------
-- the piano
---------------------------------------------------------------------------
local function nextTip() return os.time() + math.random(Config.Tip.every[1], Config.Tip.every[2]) end
local function leave(src)
    if at[src] and at[src].tune > 0 then TriggerClientEvent('sb_parlour:tune', -1, src, 0) end
    at[src], sent[src] = nil, nil
end

RegisterNetEvent('sb_parlour:hello', function()
    local src = source
    TriggerClientEvent('sb_parlour:placed', src, placed)
    for who, a in pairs(at) do
        if a.tune > 0 then TriggerClientEvent('sb_parlour:tune', src, who, a.tune, a.p, (GetGameTimer() - a.since) / 1000.0) end
    end
end)
RegisterNetEvent('sb_parlour:sit', function()
    local src = source
    local p = spot(src)
    if not p then return end
    leave(src)
    at[src] = { p = p, tune = 0, since = 0, key = 0, note = 0, tip = nextTip() }
end)
RegisterNetEvent('sb_parlour:tune', function(n)
    local src = source
    local a = at[src]
    if not a or math.type(n) ~= 'integer' or n < 0 or n > #Config.Tunes then return end
    a.tune, a.since, a.key = n, GetGameTimer(), os.time()
    TriggerClientEvent('sb_parlour:tune', -1, src, n, a.p, 0)
end)
RegisterNetEvent('sb_parlour:note', function(key)
    local src = source
    local a = at[src]
    if not a or math.type(key) ~= 'integer' or key < 1 or key > 8 then return end
    local second = GetGameTimer() // 1000
    local s = sent[src]
    if not s or s.second ~= second then s = { second = second, n = 0 } sent[src] = s end
    s.n = s.n + 1
    if s.n > 15 then return end
    a.key, a.note = os.time(), os.time()
    for _, id in ipairs(GetPlayers()) do
        local who = tonumber(id)
        local p = who ~= src and spot(who)
        if p and apart(p, a.p) < Config.Hear then TriggerClientEvent('sb_parlour:note', who, key, a.p) end
    end
end)
RegisterNetEvent('sb_parlour:leave', function() leave(source) end)

local function tipRound()                                 -- somebody in the saloon likes what they hear
    local now = os.time()
    for src, a in pairs(at) do
        if now >= a.tip then
            a.tip = nextTip()
            local p, c = spot(src), character(src)
            if p and c and apart(p, a.p) < 2.5 and saloon(p) then
                local crowd = 0
                for _, id in ipairs(GetPlayers()) do
                    local o = tonumber(id) ~= src and spot(tonumber(id))
                    if o and apart(o, a.p) < Config.Hear then crowd = crowd + 1 end
                end
                local pay = Config.Tip.from + math.random() * (Config.Tip.to - Config.Tip.from) + math.min(crowd, 4) * Config.Tip.listener
                local m = made(c, 'tips')
                pay = cents(math.min(pay, Config.Tip.perHour - m.sum))
                if pay > 0 then
                    m.sum = m.sum + pay
                    c.addCurrency(0, pay)
                    Core.NotifyRightTip(src, ('Someone dropped a tip on the piano: $%.2f'):format(pay), 4000)
                elseif not m.told then
                    m.told = true
                    Core.NotifyRightTip(src, 'The crowd has no more change for now. Try again later.', 4000)
                end
            end
        end
    end
end
CreateThread(function() while true do Wait(5000) tipRound() end end)

---------------------------------------------------------------------------
-- the knife game
---------------------------------------------------------------------------
RegisterNetEvent('sb_parlour:knife', function(n, bet)
    local src = source
    local function no(why) TriggerClientEvent('sb_parlour:deal', src, nil, why) end
    local level = math.type(n) == 'integer' and Config.Levels[n]
    if not level or math.type(bet) ~= 'integer' or bet < 0 or bet > Config.MaxBet then return no() end
    local p, c = spot(src), character(src)
    if not p or not c or not saloon(p) then return no() end
    games[src] = nil                                      -- an unfinished one is lost
    if bet > 0 then
        if (tonumber(c.money) or 0) < bet then return no(('You don\'t have $%d on you.'):format(bet)) end
        if made(c, 'knife').sum + bet * level.pays > Config.WinPerHour then return no('You have cleaned them out for now. Bet less, or play for fun.') end
        c.removeCurrency(0, bet)
    end
    local keys = {}
    for i = 1, level.stabs + Config.Cuts do keys[i] = math.random(4) end
    games[src] = { level = level, bet = bet, keys = keys, n = 0, done = 0, cuts = 0, last = GetGameTimer() + 1000 }       -- the countdown takes about 2 s
    TriggerClientEvent('sb_parlour:deal', src, keys)
end)
RegisterNetEvent('sb_parlour:stab', function(key)
    local src = source
    local g = games[src]
    if not g or math.type(key) ~= 'integer' then return end
    local now = GetGameTimer()
    g.n = g.n + 1
    local early = now - g.last < 40                       -- faster than the knife can move: not a person
    g.slow = now - g.last
    g.last = now
    g.began = g.began or now
    if key == g.keys[g.n] and not early then g.done = g.done + 1 else g.cuts = g.cuts + 1 end
    if g.cuts >= Config.Cuts then
        games[src] = nil
        return TriggerClientEvent('sb_parlour:result', src, false, -g.bet)
    end
    if g.done < g.level.stabs then return end
    games[src] = nil
    if now - g.began < (g.level.stabs - 1) * (g.level.from + g.level.to) / 2 * .8 then return TriggerClientEvent('sb_parlour:result', src, false, -g.bet) end       -- the beat sets the pace
    local gain = 0
    local c = character(src)
    if g.bet > 0 and c then
        gain = cents(g.bet * g.level.pays)
        local m = made(c, 'knife')
        m.sum = m.sum + gain
        c.addCurrency(0, g.bet + gain)
    end
    TriggerClientEvent('sb_parlour:result', src, true, gain)
end)
RegisterNetEvent('sb_parlour:fold', function() games[source] = nil end)
AddEventHandler('playerDropped', function() leave(source) games[source] = nil end)

---------------------------------------------------------------------------
RegisterCommand('pianospot', function(src, args)          -- admins: a piano in front of you, for a saloon that has none
    if src == 0 then return end
    local function tell(m) Core.NotifyRightTip(src, m, 5000) end
    if not (IsPlayerAceAllowed(src, 'group.admin') or IsPlayerAceAllowed(src, 'command')) then return tell('Admins only.') end
    local p = spot(src)
    local id, s = nil, nil
    if p then id, s = saloon(p) end
    if not id then return tell('You are not in one of the saloons.') end
    if args[1] == 'remove' then placed[id] = nil
    else
        local h = GetEntityHeading(GetPlayerPed(src))
        local r = math.rad(h)
        placed[id] = { x = p.x - math.sin(r) * 1.2, y = p.y + math.cos(r) * 1.2, z = p.z - 1.0, h = h }
    end
    SaveResourceFile(GetCurrentResourceName(), FILE, json.encode(placed), -1)
    TriggerClientEvent('sb_parlour:placed', -1, placed)
    tell((args[1] == 'remove' and 'Piano taken out of ' or 'Piano placed in ') .. s.label)
end, false)
print('[sb_parlour] ready')

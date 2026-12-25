-- Skills (server). Other resources call:
--   exports.sb_skills:Add(src, 'mining', 10)      -> gives XP (capped per hour)
--   exports.sb_skills:Level(src, 'mining')        -> 1..10
--   exports.sb_skills:Perk(src, 'mining')         -> 1.00 .. 1.27 multiplier
local Core = exports.vorp_core:GetCore()
local cache, gained = {}, {}     -- charid -> { skill = xp }; charid -> { skill = { hour, n } }

local function charId(src)
    local u = Core.getUser(src)
    local c = u and u.getUsedCharacter
    return c and tonumber(c.charIdentifier) or nil
end
function LevelOf(xp)
    local lv = 1
    for i, need in ipairs(Config.Levels) do if xp >= need then lv = i end end
    return math.min(lv, Config.MaxLevel)
end
local function load(id)
    if cache[id] then return cache[id] end
    local t = {}
    local rows = MySQL.query.await('SELECT skill, xp FROM sb_skills WHERE charid = ?', { id }) or {}
    for _, r in ipairs(rows) do t[r.skill] = tonumber(r.xp) or 0 end
    cache[id] = t
    return t
end

function Add(src, skill, amount)
    if not Config.Skills[skill] or type(amount) ~= 'number' or amount ~= amount or amount <= 0 then return end
    local id = charId(src)
    if not id then return end
    local t = load(id)
    local hour = os.time() // 3600
    gained[id] = gained[id] or {}
    local g = gained[id][skill]
    if not g or g.hour ~= hour then g = { hour = hour, n = 0 } gained[id][skill] = g end
    amount = math.floor(math.min(amount, Config.HourCap - g.n))
    if amount <= 0 then return end
    g.n = g.n + amount
    local before = LevelOf(t[skill] or 0)
    t[skill] = math.min((t[skill] or 0) + amount, Config.Levels[Config.MaxLevel])
    MySQL.update('INSERT INTO sb_skills (charid, skill, xp) VALUES (?,?,?) ON DUPLICATE KEY UPDATE xp = VALUES(xp)', { id, skill, t[skill] })
    local after = LevelOf(t[skill])
    if after > before then
        TriggerClientEvent('sb_skills:levelUp', src, Config.Skills[skill].label, after, Config.Skills[skill].perk)
        if (before < 5 and after >= 5) or (before < 10 and after >= 10) then
            local lv, label = after >= 10 and 10 or 5, Config.Skills[skill].label
            if GetResourceState('sb_rol') == 'started' then pcall(function() local E = exports.sb_rol
                E:Give(src, lv == 10 and 5 or 2, ('reaching level %d in %s'):format(lv, label), true) end) end
        end
    end
end
function Level(src, skill)
    local id = charId(src)
    if not id or not Config.Skills[skill] then return 1 end
    return LevelOf(load(id)[skill] or 0)
end
function Perk(src, skill) return 1 + (Level(src, skill) - 1) * Config.PerkStep end
-- a whole extra one now and then: chance grows with the level (level 10 = 27%)
function Lucky(src, skill) return math.random() < (Perk(src, skill) - 1) end

exports('Add', Add)
exports('Level', Level)
exports('Perk', Perk)
exports('Lucky', Lucky)

RegisterNetEvent('sb_skills:ask', function()
    local src = source
    local id = charId(src)
    if not id then return end
    local t, out = load(id), {}
    for _, k in ipairs(Config.Order) do
        local xp = t[k] or 0
        local lv = LevelOf(xp)
        out[#out + 1] = { label = Config.Skills[k].label, perk = Config.Skills[k].perk, level = lv, xp = xp,
            from = Config.Levels[lv], to = Config.Levels[lv + 1], bonus = math.floor((lv - 1) * Config.PerkStep * 100 + .5) }
    end
    TriggerClientEvent('sb_skills:show', src, out)
end)

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS sb_skills (charid INT NOT NULL, skill VARCHAR(24) NOT NULL, xp INT NOT NULL DEFAULT 0,
        PRIMARY KEY (charid, skill))]])
end)
AddEventHandler('playerDropped', function()
    local id = charId(source)
    if id then cache[id] = nil end
end)

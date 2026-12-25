-- The Long Haul (server): counts finished deliveries (fks-deliveries tells us, never a player) and hands out the prizes.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local books, busy, last, ready = {}, {}, {}, false         -- character id -> { chapter, runs, careful, kinds, total, seasons }

local function tell(src, msg) Core.NotifyRightTip(src, msg, 7000) end
local function character(src) local u = Core.getUser(src); local c = u and u.getUsedCharacter; return c and c.charIdentifier and c or nil end
local function fresh(chapter, total, seasons) return { chapter = chapter, runs = 0, careful = 0, kinds = { none = 0 }, total = total or 0, seasons = seasons or 0 } end
local function save(id, b)
    return MySQL.query.await('INSERT INTO sb_freight (charid, book) VALUES (?, ?) ON DUPLICATE KEY UPDATE book = VALUES(book)', { id, json.encode(b) })
end
local function open(id)
    if not books[id] then
        local s = MySQL.scalar.await('SELECT book FROM sb_freight WHERE charid = ?', { id })
        local ok, b = pcall(json.decode, s or '')
        if s and not (ok and type(b) == 'table') then error('the freight book of character ' .. id .. ' cannot be read') end      -- never start over by accident
        books[id] = books[id] or (s and b) or fresh(1)
    end
    return books[id]
end
local function page(b) return Config.Chapters[b.chapter] or Config.Season end
local function goals(b)
    local p, l = page(b), {}
    local function add(text, have, need) l[#l + 1] = { text = text, have = math.min(have, need), need = need } end
    add('Deliveries', b.runs, p.runs)
    if p.careful then add(('Deliveries with the cargo at least %d%% whole'):format(Config.Careful), b.careful, p.careful) end
    for k, label in pairs(Config.Kinds) do if p.kinds and p.kinds[k] then add('Deliveries of ' .. label, b.kinds[k] or 0, p.kinds[k]) end end
    return l
end
local function done(b) for _, g in ipairs(goals(b)) do if g.have < g.need then return false end end return true end
local function prize(r)
    local t = {}
    if r.money then t[#t + 1] = ('$%d'):format(r.money) end
    for _, i in ipairs(r.items or {}) do
        local e = Inv:getItemDB(i[1])
        t[#t + 1] = ('%d %s'):format(i[2], type(e) == 'table' and e.label or i[1])
    end
    if r.wagon then t[#t + 1] = ('a wagon of your own, %s'):format(r.wagon[2]) end
    if r.horse then t[#t + 1] = ('a horse called %s'):format(r.horse[2]) end
    return t
end
local function show(src, b)
    local p = page(b)
    TriggerClientEvent('sb_freight:page', src, { title = p.title, text = p.text, number = Config.Chapters[b.chapter] and b.chapter or nil, of = #Config.Chapters,
        goals = goals(b), prize = prize(p.reward), done = done(b), total = b.total })
end

AddEventHandler('fks-deliveries:completed', function(src, d)       -- a server event: players cannot send it
    src = tonumber(src)
    local c = ready and src and type(d) == 'table' and character(src)
    if not c then return end
    local b = open(c.charIdentifier)
    local was = done(b)
    b.runs, b.total = b.runs + 1, b.total + 1
    if (tonumber(d.integrity) or 0) >= Config.Careful then b.careful = b.careful + 1 end
    local k = d.template == 'maritime_valuable' and 'valuable' or d.template
    if Config.Kinds[k] then b.kinds[k] = (b.kinds[k] or 0) + 1 end
    save(c.charIdentifier, b)
    SetTimeout(6000, function()
        if done(b) then
            if not was then tell(src, ('The Long Haul: "%s" is done. Any freight clerk has your reward (K).'):format(page(b).title)) end
        else
            local g = goals(b)[1]
            tell(src, ('The Long Haul: %d of %d deliveries for "%s".'):format(g.have, g.need, page(b).title))
        end
    end)
end)

local function atClerk(src)
    local p = GetPlayerPed(src)
    if not p or p == 0 then return end
    p = GetEntityCoords(p)
    for _, k in ipairs(Config.Clerks) do if math.sqrt((p.x - k.x) ^ 2 + (p.y - k.y) ^ 2) < Config.Reach + 2.0 and math.abs(p.z - k.z) < 5.0 then return true end end
end
local function turn(src, f)                                -- one thing at a time, and only at a clerk
    if not ready or busy[src] or GetGameTimer() < (last[src] or 0) then return end
    last[src] = GetGameTimer() + 700
    local c = character(src)
    if not c or not atClerk(src) then return end
    busy[src] = true
    local ok, e = pcall(f, c.charIdentifier, c)
    busy[src] = nil
    if not ok then print('[sb_freight] ' .. tostring(e)); tell(src, 'The clerk cannot find your papers. Tell an admin.') end
end
RegisterNetEvent('sb_freight:open', function() local src = source; turn(src, function(id) show(src, open(id)) end) end)
RegisterNetEvent('sb_freight:claim', function()
    local src = source
    turn(src, function(id, c)
        local b = open(id)
        if not done(b) then return end
        local r, story = page(b).reward, Config.Chapters[b.chapter] ~= nil
        for _, i in ipairs(r.items or {}) do if not Inv:canCarryItem(src, i[1], i[2]) then return tell(src, 'Your satchel is too full for the reward. Make some room first.') end end
        -- turn the page first, so a reward can never be taken twice
        local nxt = fresh(story and b.chapter + 1 or b.chapter, b.total, b.seasons + (story and 0 or 1))
        books[id] = nxt
        save(id, nxt)
        for _, t in ipairs({ 'wagon', 'horse' }) do
            if r[t] then
                local ok, given = pcall(function() return exports.sb_stables:Grant(src, t, r[t][1], r[t][2]) end)
                if not ok or not given then                -- the stable did not take it: nothing is handed out, the page goes back
                    books[id] = b
                    save(id, b)
                    print(('[sb_freight] %s for character %s could not be given: %s'):format(r[t][1], id, tostring(given)))
                    return tell(src, 'The stable could not take your reward just now. Please try again.')
                end
            end
        end
        if r.money then c.addCurrency(0, r.money) end
        if story then if GetResourceState('sb_rol') == 'started' then pcall(function() exports.sb_rol:Give(src, 2, 'finishing a chapter of The Long Haul', true) end) end end
        for _, i in ipairs(r.items or {}) do Inv:addItem(src, i[1], i[2]) end
        print(('[sb_freight] character %s finished "%s" (%d deliveries)'):format(id, page(b).title, b.total))
        tell(src, 'You got ' .. table.concat(prize(r), ', ') .. '.' .. ((r.wagon or r.horse) and ' Pick it at any stable to use it.' or ''))
        show(src, nxt)
    end)
end)
AddEventHandler('playerDropped', function() busy[source], last[source] = nil, nil end)
CreateThread(function()
    MySQL.query.await('CREATE TABLE IF NOT EXISTS sb_freight (charid INT PRIMARY KEY, book LONGTEXT NOT NULL)')
    ready = true
    print(('[sb_freight] ready: %d chapters'):format(#Config.Chapters))
end)

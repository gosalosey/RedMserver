---------------------------------------------------------------------------
-- Company menu (drawn by fks-core): home, contracts board, career, market.
-- Every screen is built from what the server sent; every click goes back to the server.
---------------------------------------------------------------------------
Menu = {}

local D            -- data from the server (fks-deliveries:open)
local CO           -- company config

local function Pct(x) return math.floor(x * 100 + 0.5) end

local function Ticks(x) return math.max(0, math.min(5, math.ceil(x * 5 - 0.001))) end

local function Difficulty(c)
    local d = 1 + (#c.stops - 1)
    if (c.fragility or 1) >= 1.2 then d = d + 1 end
    if c.perishable then d = d + 1 end
    if (c.urgency or 0) >= 0.5 then d = d + 1 end
    if c.distance >= 5000 then d = d + 1 end
    return math.min(5, d)
end

local function StopsText(c)
    local list = {}
    for _, s in ipairs(c.stops) do list[#list + 1] = s.label end
    return table.concat(list, ' → ')
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local function TownRep()
    for _, r in ipairs(D.profile.reps) do
        if r.id == D.company.location then return r.rep end
    end
    return 0
end

-- framed card with a title (the same helper fks-gangs uses in its ledger)
local function Box(label, children, extra)
    local list = { { type = 'section', label = label } }
    for _, c in ipairs(children) do list[#list + 1] = c end
    local box = { type = 'grid', cols = 1, class = 'box', children = list }
    for k, v in pairs(extra or {}) do box[k] = v end
    return box
end

local function Ring(P)
    return { type = 'ring', class = 'hero', value = P.maxed and 1 or math.min(1, P.xpLevel / P.xpNeed), label = _L('xp') }
end

-- top row of Company and Career: XP ring | level, progress and next unlocks | big numbers
local function Hero(stats)
    local P = D.profile
    local note = P.maxed and _L('xp_max_text')
        or _L('xp_to_next', FD.Fmt(P.xpLevel), FD.Fmt(P.xpNeed), P.level + 1)
    local nextUnlocks = {}
    for _, u in ipairs(D.unlocks) do
        if not u.done and #nextUnlocks < 3 then
            nextUnlocks[#nextUnlocks + 1] = { icon = 'lock', text = _L('level_n', u.level) .. ' · ' .. u.text }
        end
    end
    local middle = {
        { type = 'tier', class = 'hero', label = _L('level'), value = P.level, roman = false, text = P.title },
        { type = 'text', style = 'note', text = note },
    }
    if #nextUnlocks > 0 then
        middle[#middle + 1] = { type = 'text', style = 'note', text = _L('next_unlocks') }
        middle[#middle + 1] = { type = 'facts', items = nextUnlocks }
    end
    return { type = 'grid', cols = 3, gap = 3, class = 'box', template = 'minmax(0, 0.7fr) minmax(0, 1.3fr) minmax(0, 1fr)', children = {
        Ring(P),
        { type = 'grid', cols = 1, gap = 0.6, children = middle },
        { type = 'kv', class = 'big', cols = 2, items = stats },
    } }
end

local function Home()
    local P = D.profile
    local available, top = 0, {}
    for _, c in ipairs(D.contracts) do
        if not c.locked then
            available = available + 1
            if #top < 3 then
                top[#top + 1] = { value = c.id, title = c.label, tag = FD.Money(c.reward), go = 'contracts',
                    sub = ('%s · %s → %s'):format(c.cargoLabel, c.origin, StopsText(c)) }
            end
        end
    end

    -- left card: the current contract, or the best of the board
    local left
    local a = D.active
    if a then
        left = Box(_L('active_contract'), {
            { type = 'kv', cols = 2, items = {
                { label = _L('contract'), value = a.label, tone = 'gold' },
                { label = _L('cargo'), value = a.cargo },
                { label = _L('next_stop'), value = a.next and ('%s (%d/%d)'):format(a.next, a.stop, a.stops) or '-' },
                { label = _L('integrity'), value = a.integrity .. '%', tone = a.integrity >= 80 and 'good' or (a.integrity < 50 and 'bad' or nil) },
            } },
            { type = 'timers', items = { { label = _L('time_left'), seconds = a.seconds } } },
            { type = 'button', label = _L('abandon'), style = 'danger', icon = 'x', small = true, action = 'abandon',
                confirm = { title = _L('abandon_title'), text = _L('abandon_text'), danger = true } },
        })
    else
        left = Box(_L('top_contracts'), {
            #top > 0 and { type = 'list', expand = 'none', selected = -1, items = top } or { type = 'empty', text = _L('no_contracts') },
            { type = 'button', label = _L('see_contracts', available), style = 'main', icon = 'box', go = 'contracts', wide = true },
        })
    end

    -- right card: what this town wants (+ the vehicle to return)
    local wants = {}
    for _, r in ipairs(D.market) do
        if #wants >= 4 then break end
        if r.value > 1.0 then wants[#wants + 1] = { icon = 'coin', text = ('%s · ×%.2f'):format(r.label, r.value), tone = r.high and 'gold' or nil } end
    end
    local right = {
        #wants > 0 and { type = 'facts', items = wants } or { type = 'text', style = 'muted', text = _L('market_none') },
    }
    local h = D.held
    if h then
        right[#right + 1] = { type = 'section', label = _L('held_vehicle') }
        right[#right + 1] = { type = 'text', style = 'desc', text = _L('held_text', h.label, FD.Money(h.deposit)) }
        right[#right + 1] = { type = 'timers', items = { { label = _L('return_within'), seconds = h.seconds } } }
        if h.canReturn then
            right[#right + 1] = { type = 'button', label = _L('return_vehicle'), icon = 'wagon', action = 'returnVehicle', wide = true }
        else
            right[#right + 1] = { type = 'text', style = 'note', text = _L('return_elsewhere') }
        end
    end

    return {
        body = {
            { type = 'text', style = 'sub', text = _L('home_sub') },
            { type = 'grid', cols = 1, gap = 2.2, children = {
                Hero({
                    { label = _L('completed'), value = FD.Fmt(P.completed), tone = 'good' },
                    { label = _L('failed'), value = FD.Fmt(P.failed), tone = P.failed > 0 and 'bad' or nil },
                    { label = _L('earned'), value = FD.Money(P.earned), tone = 'gold' },
                    { label = _L('town_rep', D.company.town), value = FD.Fmt(TownRep()) },
                }),
                { type = 'grid', cols = 2, gap = 2.2, class = 'fill', children = {
                    left,
                    Box(_L('market_here', D.company.town), right),
                } },
            } },
        },
    }
end

local function ContractDetails(c)
    local km = FD.Km(c.distance)
    local badges = {}
    if c.demand >= Config.Market.highAt then badges[#badges + 1] = { text = _L('badge_demand', Pct(c.demand - 1)), tone = 'gold' } end
    if (c.bonus or 0) > 0 then badges[#badges + 1] = { text = _L('badge_bonus', Pct(c.bonus)), tone = 'gold' } end
    if (c.chainBonus or 0) > 0 then badges[#badges + 1] = { text = _L('badge_chain', Pct(c.chainBonus)), tone = 'gold' } end
    if (c.fragility or 1) >= 1.2 then badges[#badges + 1] = { text = _L('badge_fragile'), tone = 'bad' } end
    if c.perishable then badges[#badges + 1] = { text = _L('badge_perishable', c.fresh or 0), tone = 'bad' } end
    if #c.stops > 1 then badges[#badges + 1] = { text = _L('badge_stops', #c.stops) } end
    if (c.urgency or 0) >= 0.5 then badges[#badges + 1] = { text = _L('badge_urgent'), tone = 'bad' } end

    local stops = {}
    for i, s in ipairs(c.stops) do
        stops[#stops + 1] = { icon = 'box', text = _L('stop_line', i, s.label, s.qty) }
    end

    local details = {
        { type = 'text', style = 'desc', text = _L('contract_text', c.qty, c.cargoLabel, c.origin, StopsText(c)) },
        { type = 'kv', cols = 2, items = {
            { label = _L('cargo'), value = ('%d × %s'):format(c.qty, c.cargoLabel) },
            { label = _L('category'), value = c.categoryLabel },
            { label = _L('weight'), value = FD.Fmt(c.weight) },
            { label = _L('distance'), value = km },
            { label = _L('transport'), value = _L('transport_' .. c.transport) },
            { label = _L('time_limit'), value = FD.Clock(c.seconds) },
            { label = _L('reward'), value = FD.Money(c.reward), tone = 'gold' },
            { label = _L('req_level'), value = tostring(c.level) },
        } },
        { type = 'stats', rows = {
            { label = _L('difficulty'), kind = 'ticks', value = Difficulty(c), max = 5 },
            { label = _L('risk'), kind = 'ticks', value = Ticks(c.risk), max = 5, tone = 'bad' },
            { label = _L('urgency'), kind = 'ticks', value = Ticks(c.urgency), max = 5 },
        } },
        { type = 'facts', items = stops },
    }
    if #badges > 0 then details[#details + 1] = { type = 'badges', items = badges } end
    details[#details + 1] = { type = 'text', style = 'note', text = _L('penalties_note') }
    return details
end

local function Contracts()
    local items, available = {}, 0
    for _, c in ipairs(D.contracts) do
        if c.locked then
            items[#items + 1] = { value = c.id, variant = 'locked', icon = 'lock', title = c.label, sub = _L('requires_level', c.level) }
        else
            available = available + 1
            local actions = {}
            local details = ContractDetails(c)
            if D.active then
                details[#details + 1] = { type = 'text', style = 'note', text = _L('busy') }
            elseif #c.vehicles == 0 then
                details[#details + 1] = { type = 'text', style = 'note', text = _L('no_vehicle_fits') }
            else
                actions[1] = {
                    label = _L('accept'), style = 'primary', icon = 'take', action = 'accept', value = c.id,
                    prompt = {
                        title = _L('choose_vehicle'),
                        text = _L('accept_text', c.label, FD.Money(c.reward)),
                        fields = { { type = 'segmented', name = 'vehicle', style = 'list', options = c.vehicles, value = c.vehicles[1].value } },
                        ok = _L('accept'),
                    },
                }
            end
            items[#items + 1] = {
                value = c.id, title = c.label, tag = FD.Money(c.reward),
                sub = ('%s · %s → %s · %s'):format(c.cargoLabel, c.origin, StopsText(c), FD.Km(c.distance)),
                details = details, actions = actions,
            }
        end
    end

    local body
    if #items == 0 then
        body = { { type = 'empty', text = _L('no_contracts') } }
    else
        body = { { type = 'list', items = items, expand = 'selected' } }
    end
    return {
        desc = _L('board_refresh', FD.Clock(D.refreshIn or 0)) .. ' · ' .. _L('available_n', available), body = body,
    }
end

local function Career()
    local P = D.profile
    local reps = {}
    for i, r in ipairs(P.reps) do
        if i > 10 then break end
        reps[#reps + 1] = {
            label = r.label, kind = 'bar', value = r.rep, max = P.repMax,
            text = r.bonus > 0 and ('%d · +%d%%'):format(r.rep, Pct(r.bonus)) or tostring(r.rep),
            tone = r.bonus > 0 and 'good' or nil,
        }
    end
    local unlocks = {}
    for _, u in ipairs(D.unlocks) do
        unlocks[#unlocks + 1] = { icon = u.done and 'take' or 'lock', text = _L('level_n', u.level) .. ' · ' .. u.text, tone = u.done and 'good' or nil }
    end

    local cards = {
        Box(_L('stats'), {
            { type = 'kv', cols = 2, items = {
                { label = _L('total_xp'), value = FD.Fmt(P.xp) },
                { label = _L('level_bonus'), value = '+' .. Pct(P.levelBonus) .. '%', tone = 'gold' },
                { label = _L('by_wagon'), value = FD.Fmt(P.wagon) },
                { label = _L('by_boat'), value = FD.Fmt(P.boat) },
                { label = _L('best_chain'), value = FD.Fmt(P.bestChain) },
                { label = _L('events_done'), value = FD.Fmt(P.events) },
            } },
        }),
    }
    if Config.Progression.cityRep.enabled then
        cards[#cards + 1] = Box(_L('city_rep'), { { type = 'stats', rows = reps } })
    end

    local rows = {
        Hero({
            { label = _L('completed'), value = FD.Fmt(P.completed), tone = 'good' },
            { label = _L('failed'), value = FD.Fmt(P.failed), tone = P.failed > 0 and 'bad' or nil },
            { label = _L('earned'), value = FD.Money(P.earned), tone = 'gold' },
            { label = _L('travelled'), value = FD.Km(P.distance) },
        }),
        { type = 'grid', cols = #cards, gap = 2.2, class = 'fill', children = cards },
    }
    if #unlocks > 0 then
        rows[#rows + 1] = Box(_L('unlocks'), { { type = 'facts', items = unlocks } })
    end
    return { body = { { type = 'grid', cols = 1, gap = 2.2, children = rows } } }
end

local function Market()
    local M = Config.Market
    local rows = {}
    for i, r in ipairs(D.market) do
        if i > 12 then break end
        rows[#rows + 1] = {
            label = r.label, kind = 'bar', value = r.value - M.min, max = M.max - M.min,
            text = ('×%.2f'):format(r.value), tone = r.high and 'good' or (r.value < 0.9 and 'bad' or nil),
        }
    end
    local top = {}
    for _, t in ipairs(D.top) do
        top[#top + 1] = { icon = 'coin', text = _L('market_top', t.label, t.goodLabel, Pct(t.value - 1)), tone = 'gold' }
    end
    return {
        body = {
            { type = 'text', style = 'sub', text = _L('market_desc') },
            { type = 'grid', cols = 2, gap = 2.2, class = 'fill', children = {
                Box(_L('market_here', D.company.town), { { type = 'stats', rows = rows } }),
                Box(_L('market_elsewhere'), {
                    #top > 0 and { type = 'facts', items = top } or { type = 'text', style = 'muted', text = _L('market_none') },
                }),
            } },
        },
    }
end

local function View()
    local tabs = {
        { page = 'home', label = _L('tab_home') },
        { page = 'contracts', label = _L('tab_contracts') },
        { page = 'career', label = _L('tab_career') },
    }
    local pages = { home = Home(), contracts = Contracts(), career = Career() }
    if D.marketOn then
        tabs[#tabs + 1] = { page = 'market', label = _L('tab_market') }
        pages.market = Market()
    end
    return {
        eyebrow = D.company.town, title = D.company.label, page = 'home', layout = 'wide',
        tabs = tabs, pages = pages,
        hints = { { 'ESC', _L('close') } },
    }
end

---------------------------------------------------------------------------
-- Open / refresh
---------------------------------------------------------------------------
local function Load()
    local ok, data = Server('open', CO.id)
    if not ok then return false, data end
    D = data
    return true
end

function Menu.Open(co)
    CO = co
    UI.Loading(_L('loading'))
    local ok, err = Load()
    UI.Loading(false)
    if not ok then return Notify(err or _L('error'), 'error') end
    local opened = UI.Open(View())
    if not opened then return end

    -- walking away closes the menu
    CreateThread(function()
        local pos = vector3(co.npc.coords.x, co.npc.coords.y, co.npc.coords.z)
        while D and CO == co do
            Wait(500)
            local isOpen, owner = UI.IsOpen()
            if not isOpen or owner ~= GetCurrentResourceName() then break end
            if #(GetEntityCoords(PlayerPedId()) - pos) > (co.distance or 2.5) + 5.0 then UI.Close() break end
        end
    end)
end

local function Refreshed(extra)
    local ok, err = Load()
    local r = extra or {}
    if ok then r.view = View() elseif not r.error then r.ok, r.error = false, err end
    return r
end

UI.On('accept', function(d)
    local choice = d.values and d.values.vehicle
    if type(choice) ~= 'string' then return { ok = false, error = _L('choose_vehicle') } end
    local netId
    if choice == 'owned' then
        netId = Vehicle.OwnedNetId()
        if not netId then return { ok = false, error = _L('owned_none') } end
    end
    local ok, err = Server('accept', CO.id, d.value, choice, netId)
    if ok then
        D = nil
        return { close = true, toast = { text = _L('accepted'), type = 'success' } }
    end
    return Refreshed({ ok = false, error = err or _L('error') })
end)

UI.On('abandon', function()
    local ok, err = Server('abandon')
    if not ok then return { ok = false, error = err or _L('error') } end
    return Refreshed({ toast = { text = _L('abandoned'), type = 'inform' } })
end)

UI.On('returnVehicle', function()
    local ok, msg = Server('returnVehicle', CO.id)
    if not ok then return { ok = false, error = msg or _L('error') } end
    return Refreshed({ toast = { text = msg, type = 'success' } })
end)

OnUIClose(function()
    D, CO = nil, nil
end)

-- Prices, the bond and what fits: plain rules without game calls, used by the server, the client and the tests.
Rules = { horse = {}, wagon = {}, tack = {} }
local floor, min = math.floor, math.min

for _, h in ipairs(Catalog.horses) do
    local model, breed, coat = h[1], h[2], h[3]
    local b, rare = Config.Breeds[breed], Config.RareCoats[model:lower()] == true
    local e = { model = model, breed = breed, breedName = b[1], coat = coat, kind = b[3], note = b[4], rare = rare, price = floor(b[2] * (rare and Config.RareCoat or 1) + .5), at = {} }
    if not (Config.RolOnly and Config.RolOnly[model:lower()]) then for _, k in ipairs(b[5]) do e.at[k] = true end end   -- Rol-only coats: no stable sells them
    Rules.horse[model:lower()] = e
end
for _, w in ipairs(Config.Wagons) do
    local e = { model = w[1], name = w[2], price = w[3], cargo = w[4], at = {} }
    for _, k in ipairs(w[5]) do e.at[k] = true end
    Rules.wagon[w[1]:lower()] = e
end
for _, c in ipairs(Catalog.tack) do for _, i in ipairs(c.items) do for n, hash in ipairs(i[3]) do Rules.tack[hash] = { cat = c.key, name = i[1], price = i[2], style = n, of = #i[3] } end end end

function Rules.isWagon(t) return t == 'cart' or t == 'wagon' end        -- vorp_admin writes 'wagon', the old script 'cart'
function Rules.entry(kind, model)
    model = tostring(model):lower()
    if Rules.isWagon(kind) then return Rules.wagon[model] end
    return Rules.horse[model]
end
function Rules.stock(stable) return stable.like or stable.key end
function Rules.sold(stable, kind, model) local e = Rules.entry(kind, model); return e and e.at[Rules.stock(stable)] and e or nil end

--- Bond level for xp -> level, xp into it, xp it takes (nil at the top)
function Rules.level(xp)
    local l = 1
    for i, v in ipairs(Config.Levels) do if xp >= v.xp then l = i end end
    local this, nxt = Config.Levels[l], Config.Levels[l + 1]
    return l, xp - this.xp, nxt and nxt.xp - this.xp or nil
end
--- Everything the levels up to this one bring, added up.
function Rules.perks(level)
    local t = { cargo = 0, health = 0, stamina = 0, speed = 0, accel = 0, handling = 0, native = 1 }
    for i = 1, level do
        for k, v in pairs(Config.Levels[i]) do
            if k == 'native' then t.native = v
            elseif type(v) == 'number' and k ~= 'xp' then t[k] = t[k] + v
            elseif v == true then t[k] = true end
        end
    end
    return t
end
function Rules.cargo(kind, model, xp)
    if Rules.isWagon(kind) then local e = Rules.entry(kind, model); return e and e.cargo or 200 end
    return Config.HorseCargo + Rules.perks((Rules.level(xp or 0))).cargo
end
--- What it is worth -> traded in, sold for cash. `paid` is what it cost; never counted higher than its price today.
function Rules.worth(kind, model, xp, paid)
    local e = Rules.entry(kind, model)
    local base = e and min(e.price, paid or e.price) or 10
    local part = Config.Trade.share + (Rules.isWagon(kind) and 0 or Config.Trade.perLevel * ((Rules.level(xp or 0)) - 1))
    local t = floor(base * part + 1e-6)
    return t, floor(t * Config.Trade.cash)
end
--- Trading: what is left to pay (positive), or what comes back in cash (negative, at the cash rate).
function Rules.difference(price, trade)
    if trade <= price then return price - trade end
    return -floor((trade - price) * Config.Trade.cash)
end
--- A name as it will be written down, or nil.
function Rules.name(s)
    if type(s) ~= 'string' then return nil end
    s = s:gsub('[^%w%s\'%-%.]', ''):gsub('%s+', ' '):gsub('^ ', ''):sub(1, 24):gsub(' $', '')
    if #s < 2 or not s:find('%a') then return nil end
    return s
end

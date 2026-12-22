-- Where things are along the rails. A place is a way ('V' or 'R') and the metres driven since the lap began.
Rail = { len = {}, at = {}, stops = {} }

local function project(way, p, from, to)                   -- nearest place to p -> metres off the rails, metres along
    local t, c = Track[way], Rail.at[way]
    local best, where = math.huge, 0
    for i = 1, #t - 1 do
        if c[i + 1] >= from and c[i] <= to then
            local a, b = t[i], t[i + 1]
            local dx, dy = b[1] - a[1], b[2] - a[2]
            local k = ((p.x - a[1]) * dx + (p.y - a[2]) * dy) / (dx * dx + dy * dy)
            k = k < 0 and 0 or k > 1 and 1 or k
            local ox, oy = p.x - a[1] - k * dx, p.y - a[2] - k * dy
            local o = math.sqrt(ox * ox + oy * oy)
            if o < best then best, where = o, c[i] + k * (c[i + 1] - c[i]) end
        end
    end
    return best, where
end

for way, t in pairs(Track) do
    local c = { 0 }
    for i = 2, #t do c[i] = c[i - 1] + math.sqrt((t[i][1] - t[i - 1][1]) ^ 2 + (t[i][2] - t[i - 1][2]) ^ 2) end
    Rail.at[way], Rail.len[way] = c, c[#c]
    local list = {}
    for i, s in ipairs(Config.Stations) do
        local off, where = project(way, s.stop, 0, math.huge)
        if off < 30.0 then list[#list + 1] = { station = i, s = where + (s.past or 0) } end
    end
    table.sort(list, function(a, b) return a.s < b.s end)
    Rail.stops[way] = list
end

function Rail.where(way, s)                                -- -> x, y, z, direction flag, dx, dy (the way it drives)
    local t, c = Track[way], Rail.at[way]
    s = s < 0 and 0 or s > Rail.len[way] and Rail.len[way] or s
    local lo, hi = 1, #t - 1
    while lo < hi do
        local m = (lo + hi + 1) // 2
        if c[m] <= s then lo = m else hi = m - 1 end
    end
    local a, b = t[lo], t[lo + 1]
    local l = c[lo + 1] - c[lo]
    local k = (s - c[lo]) / l
    return a[1] + k * (b[1] - a[1]), a[2] + k * (b[2] - a[2]), a[3] + k * (b[3] - a[3]), a[4], (b[1] - a[1]) / l, (b[2] - a[2]) / l
end

-- Like where, but s may lie before this lap (the end is the same both ways) or after it (then `nxt` is the way it goes).
function Rail.near(way, nxt, s)
    if s < 0 then return Rail.where(way, s + Rail.len[way]) end
    if s > Rail.len[way] then return Rail.where(nxt, s - Rail.len[way]) end
    return Rail.where(way, s)
end

function Rail.locate(way, nxt, s, p, reach)                -- p on the rails, looking `reach` metres round s -> metres off, metres along
    local off, at = project(way, p, s - reach, s + reach)
    if s < reach then
        local o, a = project(way, p, Rail.len[way] + s - reach, math.huge)
        if o < off then off, at = o, a - Rail.len[way] end
    end
    if s + reach > Rail.len[way] then
        local o, a = project(nxt, p, 0, s + reach - Rail.len[way])
        if o < off then off, at = o, a + Rail.len[way] end
    end
    return off, at
end

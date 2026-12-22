-- Shared helpers: config lookups, names, levels, formatting.
FD = {}

local companies, vehicles = {}, {}
for _, c in ipairs(Config.Companies) do companies[c.id] = c end
for _, v in ipairs(Config.CompanyVehicles) do vehicles[v.id] = v end

function FD.Company(id) return companies[id] end
function FD.Vehicle(id) return vehicles[id] end
function FD.Location(id) return Config.Locations[id] end

-- config label, else translated `<prefix>_<id>`, else the id
function FD.Label(prefix, id, cfg)
    if cfg and cfg.label then return cfg.label end
    local key = prefix .. '_' .. tostring(id)
    return Locale[key] or tostring(id)
end

function FD.LocationLabel(id) return FD.Label('location', id, Config.Locations[id]) end
function FD.CargoLabel(id) return FD.Label('cargo', id, Config.Cargo[id]) end
function FD.CategoryLabel(id) return FD.Label('category', id, Config.CargoCategories[id]) end
function FD.VehicleLabel(id) return FD.Label('vehicle', id, vehicles[id]) end
function FD.TemplateLabel(id) return FD.Label('contract', id, Config.Contracts.templates[id]) end

---------------------------------------------------------------------------
-- Cargo
---------------------------------------------------------------------------
function FD.Category(cargoId)
    local c = Config.Cargo[cargoId]
    return c and Config.CargoCategories[c.category] or nil
end

function FD.Fragility(cargoId)
    local c, cat = Config.Cargo[cargoId], FD.Category(cargoId)
    if not c then return 1.0 end
    return c.fragility or (cat and cat.fragility) or 1.0
end

function FD.CargoRisk(cargoId)
    local c, cat = Config.Cargo[cargoId], FD.Category(cargoId)
    if not c then return 0.0 end
    return (c.risk or 0.0) + (cat and cat.risk or 0.0)
end

function FD.Perishable(cargoId)
    local cat = FD.Category(cargoId)
    return cat ~= nil and cat.perishable == true
end

-- can a vehicle class carry this cargo?
function FD.ClassCarries(class, cargoId)
    local cat = FD.Category(cargoId)
    if not cat then return false end
    for _, k in ipairs(cat.vehicles or {}) do
        if k == class then return true end
    end
    return false
end

function FD.ClassTransport(class)
    local c = Config.VehicleClasses[class]
    return c and c.transport or nil
end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------
-- delivery point of a town for a transport (nil when the town has none, e.g. no dock)
function FD.Point(locId, transport)
    local l = Config.Locations[locId]
    if not l then return nil end
    if transport == 'boat' then return l.dock end
    return l.coords
end

function FD.PointRadius(locId, transport)
    local l = Config.Locations[locId]
    if not l then return 10.0 end
    if transport == 'boat' then return l.dockRadius or 15.0 end
    return l.radius or 10.0
end

function FD.V3(c) return vector3(c.x, c.y, c.z) end

---------------------------------------------------------------------------
-- Career
---------------------------------------------------------------------------
local P = Config.Progression

function FD.XpForLevel(level)
    if level <= 1 then return 0 end
    return math.floor(P.curve.base * (level - 1) ^ P.curve.power)
end

function FD.LevelFromXp(xp)
    local level = 1
    while level < P.maxLevel and xp >= FD.XpForLevel(level + 1) do level = level + 1 end
    return level
end

function FD.Title(level)
    local best = P.titles[1]
    for _, t in ipairs(P.titles) do
        if level >= t.level and t.level >= best.level then best = t end
    end
    return best and FD.Label('title', best.id, best) or ''
end

function FD.CityRepBonus(rep)
    local cr = P.cityRep
    if not cr.enabled then return 0 end
    for _, row in ipairs(cr.bonus) do
        if (rep or 0) >= row.rep then return row.bonus end
    end
    return 0
end

function FD.LevelBonus(level)
    return math.min(P.maxLevelBonus, math.max(0, (level - 1) * P.levelBonus))
end

---------------------------------------------------------------------------
-- Formatting
---------------------------------------------------------------------------
function FD.Fmt(n)
    local x = math.floor((tonumber(n) or 0) + 0.5)
    local s = tostring(math.abs(x)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
    return (x < 0 and '-' or '') .. s
end

function FD.Money(n) return '$' .. FD.Fmt(n) end

function FD.Km(metres) return ('%.1f km'):format((metres or 0) / 1000) end

-- "12:05" / "1:02:30"
function FD.Clock(sec)
    sec = math.max(0, math.floor(sec or 0))
    local h, m, s = sec // 3600, (sec % 3600) // 60, sec % 60
    if h > 0 then return ('%d:%02d:%02d'):format(h, m, s) end
    return ('%d:%02d'):format(m, s)
end

function FD.Debug(...)
    if Config.Debug then print('^5[fks-deliveries]^0', ...) end
end

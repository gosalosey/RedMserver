-- lua test_dualpistols.lua <WeaponClass.lua>: runs the real login code for two pistols against a pretend game
local src = io.open(arg[1], 'rb'):read('a'):gsub('\r', '')
local a = src:find('-- The left holster is a piece of clothing', 1, true)
local code = src:sub(a)
local n, bad = 0, 0
local function ok(c, t) n = n + 1 if not c then bad = bad + 1 print('FAIL ' .. t) end end
local function run(o)
    local now, saved, given, log = 0, {}, {}, nil
    local function dressed() return o.holster and now >= o.holster and not (o.gap and now >= o.gap and now < o.gap + 500) end
    local W = {}
    for id, g in pairs(o.guns) do
        local w = { used = g[1], used2 = g[2], name = g[3] or 'WEAPON_PISTOL_M1899' }
        function w:getUsed() return self.used end function w:getUsed2() return self.used2 end
        function w:getName() return self.name end function w:getId() return id end
        function w:getAllAmmo() return { AMMO_PISTOL = 8 } end
        local function save(s) saved[id] = { s.used, s.used2 } end
        function w:setUsed(v, skip) self.used = v if not skip then save(self) end end
        function w:setUsed2(v, skip) self.used2 = v if not skip then save(self) end end
        function w:addWeaponDualWield(_, slot) given[#given + 1] = { id = id, slot = slot, at = now, dressed = dressed() } end
        W[id] = w
    end
    local env = setmetatable({ WEAPON = {}, PLAYER_INVENTORY = { WEAPONS = W }, CACHE = { Ped = 1 },
        CONFIG = { DUAL_WIELD = true, DUAL_WIELD_HOLSTER_NEEDED = o.needed ~= false, MANUAL_WEAPON_RELOAD = true },
        INVENTORY_SERVICE = { HAS_LEFT_HOLSTER = dressed }, SHARED_DATA = { AMMO_TYPE_HASH = {} }, joaat = function(x) return x end,
        GetGameTimer = function() return now end, Wait = function(t) now = now + t if o.during then o.during(now, W) end end,
        IsScreenFadedIn = function() return now >= (o.fade or 12000) and 1 or false end,
        AddWardrobeInventoryItem = function() end, SetPedAmmoByType = function() end, SetPedAmmo = function() end, MakePedReload = function() end,
        TriggerServerEvent = function(_, t) log = t end }, { __index = _G })
    assert(load(code, 'login', 't', env))()
    local ids = {} for id in pairs(W) do if W[id].used or W[id].used2 then ids[#ids + 1] = id end end
    env.WEAPON:AddDualWield(ids)
    return given, saved, W, log, now
end
local function both(g) return #g == 2 and g[1].slot == 0 and g[2].slot == 1 and g[1].id ~= g[2].id end
for _, at in ipairs { 0, 500, 1500, 5000, 11000, 15000 } do
    local g, s = run { guns = { [6] = { true, false }, [7] = { true, true } }, holster = at }
    ok(both(g) and g[2].id == 7 and g[2].dressed, 'both on, clothes at ' .. at) ok(next(s) == nil, 'nothing needs saving ' .. at)
end
local g, s, W = run { guns = { [6] = { true, false }, [7] = { true, false } }, holster = 3000 }
ok(both(g) and s[7][1] and s[7][2], 'pistol whose left hand was lost earlier is repaired')
g, s, W = run { guns = { [6] = { true, true }, [7] = { true, true } }, holster = 3000 }
ok(both(g) and (W[6].used2 ~= W[7].used2), 'both saved as left hand')
g, s, W = run { guns = { [6] = { true, false, 'A' }, [7] = { true, true, 'B' } }, holster = 3000 } ok(both(g), 'different models')
g, s, W = run { guns = { [6] = { true, false }, [7] = { true, true } }, holster = 1000, gap = 1500 } ok(both(g) and g[1].at >= 3000, 'clothes flicker')
g, s, W = run { guns = { [6] = { true, false }, [7] = { true, true } } }
ok(#g == 1 and g[1].id == 6 and next(s) == nil and not W[7].used, 'no holster: one pistol, save untouched') ok(g[1].at < 25000, 'and not forever')
g, s, W = run { guns = { [6] = { true, false }, [7] = { true, true } }, fade = 1e9 } ok(#g == 1, 'screen never fades in')
g, s, W = run { guns = { [7] = { true, true } } } ok(#g == 1 and g[1].slot == 0 and g[1].at == 0 and s[7][2] == false, 'one left pistol goes right, no wait')
g = run { guns = { [6] = { true, false } } } ok(#g == 1 and g[1].at == 0, 'one pistol no wait')
g = run { guns = {} } ok(#g == 0, 'none')
g = run { guns = { [6] = { true, false }, [7] = { true, true } }, needed = false } ok(both(g) and g[1].at == 0, 'holster not needed')
g = run { guns = { [6] = { true, false }, [7] = { true, true } }, holster = 5000, during = function(t, w) if t > 1000 then w[7].used = false w[7].used2 = false end end }
ok(#g == 1 and g[1].id == 6, 'put away while waiting')
g = run { guns = { [6] = { true, false }, [7] = { true, true } }, holster = 5000, during = function(t, w) if t > 1000 then w[6] = nil end end }
ok(#g == 1 and g[1].id == 7 and g[1].slot == 0, 'first one dropped while waiting')
print(('%d checks, %d failed'):format(n, bad)) os.exit(bad == 0 and 0 or 1)

-- Farming (client): the plot layout grid, the raised beds, the plants, G to work a square, Left Alt for a plant's card.
local P = Config.Plot
local plots, plants = {}, {}                 -- from the server
local beds, objs, veg = {}, {}, {}           -- what is spawned here: beds[plot][cell], objs[plant], veg[plot]
local busy, laying = false, false
local function Yes(v) return v == true or v == 1 end
local K = { G = 0x760A9C6F, Q = 0xDE794E3E, E = 0xCEFD9220, ENTER = 0xC7B5340A, BACK = 0x156F7119, ALT = 0x8AAA0AD4, SHIFT = 0x8FFC75D6, CTRL = 0xDB096B85,
    WHEEL_UP = 0xCC1075A7, WHEEL_DOWN = 0xFD0F0C2C, WHEEL_UP2 = 0xF78D7337, WHEEL_DOWN2 = 0xD0842EDF, ATTACK = 0x07CE1E61, AIM = 0xF84FA74F,
    MELEE = 0xB2F377E8, R = 0xE30CD707, TAB = 0xB238FE0B, DEL = 0x4AF4D473 }
local BLOCK = { K.Q, K.E, K.ENTER, K.BACK, K.G, K.R, K.TAB, K.WHEEL_UP, K.WHEEL_DOWN, K.WHEEL_UP2, K.WHEEL_DOWN2, K.ATTACK, K.AIM, K.MELEE, K.CTRL }
local VK_ALT, VK_DELETE = 0x12, 0x2E
local PLANTS_VEG = 1 + 2 + 4 + 8 + 16 + 32 + 256
local function tapped(k) return Yes(IsDisabledControlJustPressed(0, k)) or Yes(IsControlJustPressed(0, k)) end
local function held(k) return Yes(IsDisabledControlPressed(0, k)) or Yes(IsControlPressed(0, k)) end
local function tip(msg, ms) TriggerEvent('vorp:TipRight', msg, ms or 4000) end

local askShown
local function ask(key, text, sub)
    local k = (key or '') .. '|' .. (text or '') .. '|' .. (sub or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text, sub = sub })
end

---------------------------------------------------------------------------
-- geometry (the same sums as the server)
---------------------------------------------------------------------------
local function toWorld(pl, ox, oy)
    local r = math.rad(pl.h)
    local cs, sn = math.cos(r), math.sin(r)
    return pl.x + ox * cs - oy * sn, pl.y + ox * sn + oy * cs
end
local function cellOff(pl, c)
    local col, row = (c - 1) % pl.w + 1, (c - 1) // pl.w + 1
    return col - (pl.w + 1) / 2, row - (pl.l + 1) / 2
end
local function cellXY(pl, c) return toWorld(pl, cellOff(pl, c)) end
local function cellAt(pl, x, y, pad)
    local r = math.rad(pl.h)
    local cs, sn = math.cos(r), math.sin(r)
    local dx, dy = x - pl.x, y - pl.y
    local ox, oy = dx * cs + dy * sn, -dx * sn + dy * cs
    pad = pad or 0
    if math.abs(ox) > pl.w / 2 + pad or math.abs(oy) > pl.l / 2 + pad then return nil end
    local col = math.max(1, math.min(pl.w, math.floor(ox + pl.w / 2) + 1))
    local row = math.max(1, math.min(pl.l, math.floor(oy + pl.l / 2) + 1))
    return (row - 1) * pl.w + col
end
local function groundZ(x, y, z)
    local ok, gz = GetGroundZFor_3dCoord(x, y, z + 2.5, false)
    if Yes(ok) and gz and gz ~= 0 then return gz end
    return nil
end
local function tilledAt(pl, c) return pl.till:sub(c, c) == '1' end
local function inCell(pid, c) local out = {} for _, p in pairs(plants) do if p.plot == pid and p.cell == c then out[#out + 1] = p end end return out end

---------------------------------------------------------------------------
-- spawning
---------------------------------------------------------------------------
local function load(name)
    local h = joaat(name)
    if not Yes(IsModelValid(h)) then return nil end
    if Yes(HasModelLoaded(h)) then return h end
    RequestModel(h)
    local till = GetGameTimer() + 4000
    while not Yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(10) end
    return h
end
local heights = {}
local function heightOf(h)
    if heights[h] then return heights[h] end
    local mn, mx = GetModelDimensions(h)
    local v = (mx and mn) and math.max(0.1, mx.z - mn.z) or 0.6
    heights[h] = v
    return v
end
local function spawn(name, x, y, z, heading)
    local h = load(name)
    if not h then return nil end
    local o = CreateObjectNoOffset(h, x, y, z, false, false, false, false)
    if not o or o == 0 then return nil end
    SetEntityHeading(o, heading + 0.0)
    FreezeEntityPosition(o, true)
    return o, h
end
local function del(e) if e and DoesEntityExist(e) then DeleteObject(e) end end

local function cellWet(pid, c)
    for _, p in ipairs(inCell(pid, c)) do if not p.dead and p.w > 45 then return true end end
    return false
end
local function dropBeds(pid)
    for _, b in pairs(beds[pid] or {}) do del(b.e) end
    beds[pid] = nil
    for _, h in ipairs(veg[pid] or {}) do Citizen.InvokeNative(0x9CF1836C03FB67A2, h, 0) end
    veg[pid] = nil
end
local function showBeds(pl)
    beds[pl.id] = beds[pl.id] or {}
    local list = beds[pl.id]
    if not veg[pl.id] and not pl.till:find('1') then veg[pl.id] = {} end     -- just staked out: grass stays until it is worked
    if not veg[pl.id] then                               -- cull grass, weeds, flowers and bushes all over the plot and a little around it
        local hs = {}
        local function cull(x, y, z, r) hs[#hs + 1] = Citizen.InvokeNative(0xFA50F79257745E74, x + 0.0, y + 0.0, z + 0.0, r + 0.0, 1, PLANTS_VEG, 0, Citizen.ResultAsInteger()) end
        cull(pl.x, pl.y, pl.z, math.sqrt((pl.w / 2) ^ 2 + (pl.l / 2) ^ 2) + 1.0)
        for ox = -pl.w / 2, pl.w / 2 + 0.01, 1.0 do
            for oy = -pl.l / 2, pl.l / 2 + 0.01, 1.0 do
                local x, y = toWorld(pl, ox, oy)
                cull(x, y, groundZ(x, y, pl.z + 1.0) or pl.z, 1.3)
            end
        end
        veg[pl.id] = hs
    end
    if #veg[pl.id] == 0 and pl.till:find('1') then veg[pl.id] = nil return showBeds(pl) end
    for c = 1, pl.w * pl.l do
        local want = tilledAt(pl, c) and (cellWet(pl.id, c) and 'sbst_farmbed_wet' or 'sbst_farmbed') or nil
        local b = list[c]
        if b and b.m ~= want then del(b.e) list[c] = nil b = nil end
        if want and not b then
            local x, y = cellXY(pl, c)
            local e = spawn(want, x, y, (pl.zs[c] or pl.z), pl.h)
            if e then list[c] = { e = e, m = want } end
        end
    end
end

-- where a plant stands, and which model shows at this stage (it rises out of the bed as it grows)
local function plantLook(p)
    local cr = Config.Crops[p.crop]
    if p.dead then return Config.Dead, 0.85 end
    local g = p.g
    if g < 0.15 then return Config.Sprout, 0.35 + 0.65 * g / 0.15 end
    if cr.fruit then return cr.plant, 0.45 + 0.55 * math.min(1, g) end
    if cr.picked and p.picks > 0 and g < 1 then return cr.picked, 0.7 + 0.3 * g end
    if cr.young and g < 0.6 then return cr.young, 0.45 + 0.55 * (g - 0.15) / 0.45 end
    if cr.young then return cr.plant, 0.6 + 0.4 * math.min(1, (g - 0.6) / 0.4) end
    return cr.plant, 0.3 + 0.7 * math.min(1, (g - 0.15) / 0.85)
end
local function dropPlant(id) local o = objs[id] objs[id] = nil if o then del(o.e) del(o.f) del(o.wd) end end
local function showPlant(p)
    local pl = plots[p.plot]
    local cr = Config.Crops[p.crop]
    if not pl or not cr then return end
    local m, f = plantLook(p)
    local o = objs[p.id]
    local ox, oy = cellOff(pl, p.cell)
    oy = oy - 0.5 + (p.slot - 0.5) / cr.per
    local x, y = toWorld(pl, ox, oy)
    local base = (pl.zs[p.cell] or pl.z) + 0.15
    local hdg = (p.id * 47) % 360
    if not o or o.m ~= m then
        if o then del(o.e) end
        o = o or {}
        o.e, o.h = spawn(m, x, y, base, hdg)
        o.m = o.e and m or nil
        if o.e then SetEntityCollision(o.e, false, false) end
        objs[p.id] = o
    end
    if o.e then SetEntityCoordsNoOffset(o.e, x, y, base - (1 - f) * heightOf(o.h), false, false, false) end
    -- a fruit swelling on the side of the mound
    if cr.fruit and not p.dead and p.g >= 0.4 then
        local fx, fy = toWorld(pl, ox + 0.27, oy)
        local ff = math.min(1, (p.g - 0.4) / 0.6)
        if not o.f then o.f, o.fh = spawn(cr.fruit, fx, fy, base, hdg + 90) if o.f then SetEntityCollision(o.f, false, false) end end
        if o.f then SetEntityCoordsNoOffset(o.f, fx, fy, base - 0.1 - (1 - ff) * heightOf(o.fh), false, false, false) end
    elseif o.f then del(o.f) o.f = nil end
    -- weeds coming up beside it
    if not p.dead and p.wd >= 45 and p.slot == 1 then
        local wx, wy = toWorld(pl, ox - 0.33, oy)
        if not o.wd then o.wd, o.wh = spawn('mp005_bitterweed_p', wx, wy, base, hdg) if o.wd then SetEntityCollision(o.wd, false, false) end end
        if o.wd then SetEntityCoordsNoOffset(o.wd, wx, wy, base - 0.12 - (1 - (p.wd - 45) / 55) * heightOf(o.wh) * 0.6, false, false, false) end
    elseif o.wd then del(o.wd) o.wd = nil end
end

---------------------------------------------------------------------------
-- from the server
---------------------------------------------------------------------------
local dirty = {}
RegisterNetEvent('sb_farming:all', function(ps, ls)
    local seenP, seenL = {}, {}
    for _, pl in ipairs(ps) do plots[pl.id] = pl seenP[pl.id] = true dirty[pl.id] = true end
    for _, p in ipairs(ls) do plants[p.id] = p seenL[p.id] = true end
    for id in pairs(plants) do if not seenL[id] then plants[id] = nil dropPlant(id) end end
    for id in pairs(plots) do if not seenP[id] then plots[id] = nil dropBeds(id) end end
end)
RegisterNetEvent('sb_farming:plot', function(pl) plots[pl.id] = pl dirty[pl.id] = true end)
RegisterNetEvent('sb_farming:plotGone', function(id) plots[id] = nil dropBeds(id) end)
RegisterNetEvent('sb_farming:plant', function(p) plants[p.id] = p dirty[p.plot] = true end)
RegisterNetEvent('sb_farming:plantGone', function(id) local p = plants[id] plants[id] = nil dropPlant(id) if p then dirty[p.plot] = true end end)
CreateThread(function() Wait(4000) TriggerServerEvent('sb_farming:hello') end)

CreateThread(function()                                  -- stream beds and plants in and out
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for id, pl in pairs(plots) do
            local d = #(me - vector3(pl.x, pl.y, pl.z))
            if d < P.stream then
                if dirty[id] or not beds[id] then dirty[id] = nil showBeds(pl) for _, p in pairs(plants) do if p.plot == id then showPlant(p) end end end
            elseif beds[id] and d > P.stream + 20 then
                dropBeds(id)
                for pid, p in pairs(plants) do if p.plot == id then dropPlant(pid) end end
            end
        end
        for id in pairs(objs) do if not plants[id] then dropPlant(id) end end
        Wait(1000)
    end
end)

---------------------------------------------------------------------------
-- laying out a plot: the grid follows you; mouse wheel sizes it, Q/E turn it
---------------------------------------------------------------------------
local function myPlotHere()
    local me = GetEntityCoords(PlayerPedId())
    for _, pl in pairs(plots) do if cellAt(pl, me.x, me.y, 0.5) and math.abs(me.z - pl.z) < 3 then return pl end end
end
local confirmLevel
local function line(a, b, r, g, bl) DrawLine(a.x, a.y, a.z, b.x, b.y, b.z, r, g, bl, 230) end

RegisterNetEvent('sb_farming:layout', function()
    if laying or busy then return end
    local ped = PlayerPedId()
    if Yes(IsPedOnMount(ped)) or Yes(IsPedInAnyVehicle(ped, false)) then return tip('Get down to lay out a garden.') end
    local mine = myPlotHere()
    laying = true
    local w, l, turn = 3, 4, GetEntityHeading(ped)
    SendNUIMessage({ action = 'layout', show = true, w = w, l = l, level = mine ~= nil })
    while laying do
        Wait(0)
        for _, k in ipairs(BLOCK) do DisableControlAction(0, k, true) end
        ped = PlayerPedId()
        if Yes(IsEntityDead(ped)) or Yes(IsPedOnMount(ped)) then break end
        local shift, ctrl = held(K.SHIFT), held(K.CTRL)
        local wheel = ((tapped(K.WHEEL_UP) or tapped(K.WHEEL_UP2)) and 1 or 0) - ((tapped(K.WHEEL_DOWN) or tapped(K.WHEEL_DOWN2)) and 1 or 0)
        if wheel ~= 0 then
            if not ctrl then l = math.max(P.min, math.min(P.max, l + wheel)) end
            if not shift then w = math.max(P.min, math.min(P.max, w + wheel)) end
            SendNUIMessage({ action = 'layout', show = true, w = w, l = l, level = mine ~= nil })
        end
        if held(K.Q) then turn = turn + 1.2 end
        if held(K.E) then turn = turn - 1.2 end
        turn = turn % 360
        local me = GetEntityCoords(ped)
        local r = math.rad(turn)
        local fwd = vector3(-math.sin(r), math.cos(r), 0)
        local mid = me + fwd * (l / 2 + 0.8)
        local pl = { x = mid.x, y = mid.y, z = me.z - 1.0, h = turn, w = w, l = l }
        local zs, lo, hi, ok = {}, math.huge, -math.huge, true
        for c = 1, w * l do
            local x, y = cellXY(pl, c)
            local z = groundZ(x, y, me.z)
            if not z then ok = false z = me.z - 1.0 end
            zs[c] = z
            lo, hi = math.min(lo, z), math.max(hi, z)
        end
        if hi - lo > P.steep then ok = false end
        local cr, cg, cb = 120, 220, 110
        if not ok then cr, cg, cb = 230, 70, 60 end
        for c = 1, w * l do
            local ox, oy = cellOff(pl, c)
            local z = zs[c] + 0.06
            local function at(dx, dy) local x, y = toWorld(pl, ox + dx, oy + dy) return vector3(x, y, z) end
            local a, b, cc, d = at(-.5, -.5), at(.5, -.5), at(.5, .5), at(-.5, .5)
            line(a, b, cr, cg, cb) line(b, cc, cr, cg, cb) line(cc, d, cr, cg, cb) line(d, a, cr, cg, cb)
            local m1, m2 = at(0, -.45), at(0, .45)
            line(m1, m2, 200, 160, 100)                    -- where the row runs
        end
        if tapped(K.BACK) then break end
        if mine and Yes(IsRawKeyPressed(VK_DELETE)) then
            local n = 0 for _, p in pairs(plants) do if p.plot == mine.id and not p.dead then n = n + 1 end end
            if confirmLevel and GetGameTimer() < confirmLevel then
                TriggerServerEvent('sb_farming:level', mine.id)
                confirmLevel = nil
                break
            end
            confirmLevel = GetGameTimer() + 5000
            tip(n > 0 and ('Press Delete again to level this plot. The %d plants in it will be lost.'):format(n) or 'Press Delete again to level this plot.', 5000)
        end
        if tapped(K.ENTER) then
            if not ok then tip('The ground is too uneven there. Find flatter land.')
            else
                local mz = 0 for _, z in ipairs(zs) do mz = mz + z end
                pl.z = mz / #zs
                pl.zs = zs
                TriggerServerEvent('sb_farming:make', pl)
                break
            end
        end
    end
    laying = false
    SendNUIMessage({ action = 'layout', show = false })
end)

---------------------------------------------------------------------------
-- working the square you stand on
---------------------------------------------------------------------------
local function standing()
    local me = GetEntityCoords(PlayerPedId())
    local best, bc, bd
    for _, pl in pairs(plots) do
        if math.abs(me.z - pl.z) < 3 and #(vector2(me.x, me.y) - vector2(pl.x, pl.y)) < P.max + 2 then
            local c = cellAt(pl, me.x, me.y, 0.7)
            if c then
                local x, y = cellXY(pl, c)
                local d = #(vector2(me.x, me.y) - vector2(x, y))
                if not bd or d < bd then best, bc, bd = pl, c, d end
            end
        end
    end
    return best, bc
end

local function work(pl, c, scenario, secs)              -- face the square and do the work; false if interrupted
    local ped = PlayerPedId()
    local x, y = cellXY(pl, c)
    local me = GetEntityCoords(ped)
    SetEntityHeading(ped, (math.deg(math.atan(-(x - me.x), (y - me.y)))) % 360)
    TaskStartScenarioInPlaceHash(ped, joaat(scenario), -1, true, 0, -1.0, false)
    local stop, okDone = GetGameTimer() + secs * 1000, true
    Wait(1200)
    while GetGameTimer() < stop do
        if not Yes(IsPedUsingAnyScenario(ped)) or Yes(IsEntityDead(ped)) then okDone = false break end
        Wait(100)
    end
    ClearPedTasks(ped)
    local t = GetGameTimer() + 3000
    while Yes(IsPedUsingAnyScenario(ped)) and GetGameTimer() < t do Wait(100) end
    return okDone
end

-- using seeds: pick an area of the plot (it follows you; wheel sizes it), Enter sows every free spot in it
local seedHave = {}
RegisterNetEvent('sb_farming:seedCount', function(item, n) seedHave[item] = n end)
local cropOfSeed = {}
for id, cr in pairs(Config.Crops) do cropOfSeed[cr.seed] = id end
local function sowArea(pl, item)
    local cr = Config.Crops[cropOfSeed[item]]
    seedHave[item] = nil
    TriggerServerEvent('sb_farming:seedCount', item)
    laying = true
    local cw, rw = 1, 1
    local sent = ''
    while true do
        Wait(0)
        for _, k in ipairs(BLOCK) do DisableControlAction(0, k, true) end
        local ped = PlayerPedId()
        if Yes(IsEntityDead(ped)) or Yes(IsPedOnMount(ped)) or not plots[pl.id] then break end
        pl = plots[pl.id]
        local me = GetEntityCoords(ped)
        local anchor = cellAt(pl, me.x, me.y, 1.5)
        if not anchor then break end
        local shift, ctrl = held(K.SHIFT), held(K.CTRL)
        local wheel = ((tapped(K.WHEEL_UP) or tapped(K.WHEEL_UP2)) and 1 or 0) - ((tapped(K.WHEEL_DOWN) or tapped(K.WHEEL_DOWN2)) and 1 or 0)
        if wheel ~= 0 then
            if not ctrl then rw = math.max(1, math.min(pl.l, rw + wheel)) end
            if not shift then cw = math.max(1, math.min(pl.w, cw + wheel)) end
        end
        local col0, row0 = (anchor - 1) % pl.w + 1, (anchor - 1) // pl.w + 1
        local c1 = math.max(1, math.min(pl.w - cw + 1, col0 - (cw - 1) // 2))
        local r1 = math.max(1, math.min(pl.l - rw + 1, row0 - (rw - 1) // 2))
        local cells, spots, blocked = {}, 0, 0
        for r = r1, r1 + rw - 1 do
            for col = c1, c1 + cw - 1 do
                local c = (r - 1) * pl.w + col
                local list = inCell(pl.id, c)
                local okCell = tilledAt(pl, c) and (not list[1] or list[1].crop == cropOfSeed[item])
                local free = okCell and math.max(0, cr.per - #list) or 0
                if okCell then cells[#cells + 1] = c spots = spots + free else blocked = blocked + 1 end
                local ox, oy = cellOff(pl, c)
                local z = (pl.zs[c] or pl.z) + 0.3
                local function at(dx, dy) local x, y = toWorld(pl, ox + dx, oy + dy) return vector3(x, y, z) end
                local a, b, cc, d = at(-.45, -.45), at(.45, -.45), at(.45, .45), at(-.45, .45)
                local R, Gc, B = 235, 200, 90
                if not okCell then R, Gc, B = 220, 70, 60 elseif free == 0 then R, Gc, B = 150, 150, 150 end
                line(a, b, R, Gc, B) line(b, cc, R, Gc, B) line(cc, d, R, Gc, B) line(d, a, R, Gc, B)
            end
        end
        local have = seedHave[item]
        local key = ('%d|%d|%d|%d|%s'):format(cw, rw, spots, blocked, tostring(have))
        if key ~= sent then
            sent = key
            SendNUIMessage({ action = 'sow', show = true, crop = cr.label, item = item, w = cw, l = rw, spots = spots, per = cr.per, have = have, blocked = blocked })
        end
        if tapped(K.BACK) then break end
        if tapped(K.ENTER) then
            if spots == 0 then tip('There is no free room for ' .. cr.label .. ' in that area.')
            elseif have == 0 then tip('You have no ' .. cr.label .. ' seeds.')
            else
                SendNUIMessage({ action = 'sow', show = false })
                laying = false
                busy = true
                local n = math.min(spots, have or spots)
                if work(pl, cells[1], 'WORLD_HUMAN_FARMER_WEEDING', math.min(15, 3 + n * 0.35)) then
                    TriggerServerEvent('sb_farming:sow', pl.id, cells, item)
                end
                Wait(500)
                busy = false
                return
            end
        end
    end
    laying = false
    SendNUIMessage({ action = 'sow', show = false })
end

RegisterNetEvent('sb_farming:useHere', function(kind, item)
    if busy or laying then return end
    local pl, c = standing()
    if kind == 'seed' and pl then
        if not pl.till:find('1') then return tip('Work the soil with the hoe first (G).') end
        return sowArea(pl, item)
    end
    if not pl then return tip(kind == 'seed' and 'Stand on a worked bed in your garden plot to plant. Lay one out with a hoe.' or 'Stand on a bed with plants in it to feed them.', 5000) end
    if kind == 'seed' and not tilledAt(pl, c) then return tip('Work this square with the hoe first (G).') end
    busy = true
    if work(pl, c, kind == 'seed' and 'WORLD_HUMAN_FARMER_WEEDING' or 'WORLD_HUMAN_FEED_CHICKEN', 4) then
        TriggerServerEvent('sb_farming:use', pl.id, c, kind, item)
    end
    Wait(500)
    busy = false
end)
RegisterNetEvent('sb_farming:fillHere', function()
    if not Yes(IsEntityInWater(PlayerPedId())) then return tip('Stand in a river or lake to fill the jug.') end
    TriggerServerEvent('sb_farming:fill')
end)

local function nameOf(list) local p = list[1] return p and Config.Crops[p.crop] and Config.Crops[p.crop].label or '' end
local function whatHere(pl, c)                           -- -> action, prompt, small line
    local list = inCell(pl.id, c)
    if pl.till:find('0') then return 'till', 'Work the soil with the hoe', ('Turns the whole %d x %d plot into beds'):format(pl.w, pl.l) end
    if #list == 0 then return nil, 'Worked bed, ready to plant', 'Use seeds from your satchel here · use the hoe here to remove the plot' end
    local ripe, dead, weeds, dry, g = false, false, false, false, 0
    for _, p in ipairs(list) do
        if p.dead then dead = true
        else
            if p.g >= 1 then ripe = true end
            if p.wd >= 40 then weeds = true end
            if p.w < 50 then dry = true end
            g = math.max(g, p.g)
        end
    end
    local name = nameOf(list)
    if ripe then return 'harvest', 'Harvest the ' .. name, 'Hold Left Alt for details' end
    if dead then return 'clear', 'Clear away the dead ' .. name, 'Hold Left Alt for details' end
    if weeds then return 'weed', 'Pull the weeds', name .. ' - hold Left Alt for details' end
    if dry then return 'water', 'Water the ' .. name, 'Needs a full water jug - hold Left Alt for details' end
    return nil, ('%s: %d%% grown'):format(name, math.floor(g * 100)), 'Hold Left Alt for details'
end
local SCEN = { till = { 'WORLD_HUMAN_FARMER_RAKE', P.tillSecs }, water = { 'WORLD_HUMAN_BUCKET_POUR_LOW', 4 }, weed = { 'WORLD_HUMAN_FARMER_WEEDING', 4 },
    harvest = { 'WORLD_HUMAN_FARMER_WEEDING', 5 }, clear = { 'WORLD_HUMAN_FARMER_WEEDING', 3 } }

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local pl, c
        if not laying and not busy and not Yes(IsPedOnMount(ped)) and not Yes(IsPedInAnyVehicle(ped, false)) then pl, c = standing() end
        if pl then
            local act, text, sub = whatHere(pl, c)
            ask(act and 'G' or nil, text, sub)
            if act and (Yes(IsRawKeyPressed(0x47)) or tapped(K.G)) then
                ask()
                busy = true
                local s = SCEN[act]
                local secs = act == 'till' and math.min(20, P.tillSecs + pl.w * pl.l * 0.2) or s[2]
                if work(pl, c, s[1], secs) then TriggerServerEvent('sb_farming:work', pl.id, c, act) end
                Wait(600)
                busy = false
            end
            Wait(0)
        else ask() Wait(400) end
    end
end)

---------------------------------------------------------------------------
-- hold Left Alt at a plant: its card
---------------------------------------------------------------------------
local cardFor, cardShown = nil, false
local function nearestPlant()
    local ped = PlayerPedId()
    local me = GetEntityCoords(ped)
    local front = me + GetEntityForwardVector(ped) * 0.9
    local best, bd
    for id, o in pairs(objs) do
        if o.e and DoesEntityExist(o.e) then
            local at = GetEntityCoords(o.e)
            local d = #(vector2(front.x, front.y) - vector2(at.x, at.y))
            if d < 2.2 and math.abs(at.z - me.z) < 3 and (not bd or d < bd) then best, bd = id, d end
        end
    end
    return best
end
RegisterNetEvent('sb_farming:infoCard', function(id, d)
    if not Yes(IsRawKeyDown(VK_ALT)) then return end
    cardFor, cardShown = id, true
    SendNUIMessage({ action = 'card', show = true, d = d })
end)
CreateThread(function()
    local nextAsk = 0
    while true do
        if Yes(IsRawKeyDown(VK_ALT)) and not laying then
            local id = nearestPlant()
            if id and (id ~= cardFor or GetGameTimer() > nextAsk) then
                cardFor = id
                nextAsk = GetGameTimer() + 2000
                TriggerServerEvent('sb_farming:info', id)
            elseif not id and cardShown then cardShown, cardFor = false, nil SendNUIMessage({ action = 'card', show = false }) end
            Wait(100)
        else
            if cardShown then cardShown, cardFor = false, nil SendNUIMessage({ action = 'card', show = false }) end
            Wait(150)
        end
    end
end)

RegisterNetEvent('sb_farming:harvested', function(d) SendNUIMessage({ action = 'toast', d = d }) end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for id in pairs(objs) do dropPlant(id) end
    for id in pairs(beds) do dropBeds(id) end

end)

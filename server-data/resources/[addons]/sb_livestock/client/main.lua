-- Livestock (client): draws the animals, leads them on a rope, right-click (hold aim on your animal) for orders,
-- K at a dealer to buy, G at your trough to fill it.
local animals, peds, ropes = {}, {}, {}
local held = {}                       -- follower id -> where it was last seen getting ahead, and when
local goal = {}                       -- follower id -> the spot it was last sent to
local myCid
local K, G = 0x4B, 0x47
local KEY = { E = 0xCEFD9220, R = 0xE30CD707, G = 0x760A9C6F, Q = 0xDE794E3E }
local function Yes(v) return v == true or v == 1 end
local function v3(p) return vector3(p.x, p.y, p.z) end
local function tip(msg) TriggerEvent('vorp:TipRight', msg, 4000) end

local askShown
local function ask(key, text)
    local k = (key or '') .. '|' .. (text or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text })
end

-- the character in use (to know which animals are mine)
RegisterNetEvent('sb_livestock:me', function(id) myCid = id end)

---------------------------------------------------------------------------
-- drawing the animals
---------------------------------------------------------------------------
local function dropRope(id) local r = ropes[id] ropes[id] = nil if r then pcall(function() DeleteRope(r) end) end end
local function drop(id)
    dropRope(id)
    local e = peds[id]
    peds[id] = nil
    if e and DoesEntityExist(e) then DeletePed(e) end
end

local function leaderPed(a)
    if not a.leader then return nil end
    local pl = GetPlayerFromServerId(a.leader)
    if not pl or pl == -1 then return nil end
    local p = GetPlayerPed(pl)
    return p ~= 0 and p or nil
end

-- a wanderer only walks as far as it can see clear ground (walls, fences, built pieces stop it short)
local walking = {}                           -- id -> { to = target, from = start spot, t = start time }
local function clearTo(e, to)
    local at = GetEntityCoords(e)
    local a, b = vector3(at.x, at.y, at.z + 0.35), vector3(to.x, to.y, to.z + 0.35)
    local h = Citizen.InvokeNative(0x377906D8A31E5586, a.x, a.y, a.z, b.x, b.y, b.z, 17, e, 7, Citizen.ResultAsInteger())
    local _, hit, endAt = GetShapeTestResult(h)
    if not Yes(hit) then return to end
    local d = #(endAt - a)
    if d < 1.6 then return nil end
    local dir = (b - a) / #(b - a)
    local p = a + dir * (d - 1.2)
    return vector3(p.x, p.y, to.z)
end

-- the floor under a spot: built floors and barns count (the game's own "ground" is the dirt under them)
local function surface(x, y, z, ignore)
    local h = Citizen.InvokeNative(0x377906D8A31E5586, x, y, z + 1.6, x, y, z - 4.0, 17, ignore or 0, 7, Citizen.ResultAsInteger())
    local _, hit, at = GetShapeTestResult(h)
    if Yes(hit) then return at.z end
end

-- how far a spot is outside its pen (0 = inside), and the nearest spot inside, clear of the fence
local function penned(p, at)
    local r = math.rad(p.h)
    local c, s, dx, dy = math.cos(r), math.sin(r), at.x - p.x, at.y - p.y
    local x, y = dx * c + dy * s, -dx * s + dy * c
    local out = math.max(math.abs(x) - p.w, -y, y - p.d, 0.0)
    x, y = math.max(1.6 - p.w, math.min(p.w - 1.6, x)), math.max(1.6, math.min(p.d - 1.6, y))
    return out, p.x + x * c - y * s, p.y + x * s + y * c
end
-- the same as surface(), but looks further up and down for pens on a slope
local function slope(x, y, z, ignore) return surface(x, y, z, ignore) or surface(x, y, z + 4.0, ignore) or surface(x, y, z + 8.0, ignore) or surface(x, y, z - 4.0, ignore) end

local function behave(id)                    -- give the animal its task for its order
    local a, e = animals[id], peds[id]
    if not a or not e or not DoesEntityExist(e) then return end
    ClearPedTasks(e)
    goal[id], held[id] = nil, nil
    if a.mode == 'follow' then
        local l = leaderPed(a)
        if l then
            local n = 0
            for i, b in pairs(animals) do if b.mode == 'follow' and b.leader == a.leader and i < id then n = n + 1 end end
            TaskStandStill(e, 200)                     -- the follow loop below steers it
        end
    elseif a.mode == 'wander' then
        local spot = v3(a)
        if a.pen then spot = vector3(a.x, a.y, slope(a.x, a.y, a.z, e) or a.z) end
        local to = clearTo(e, spot)
        if to then
            walking[id] = { to = to, from = GetEntityCoords(e), t = GetGameTimer() }
            TaskGoStraightToCoord(e, to.x, to.y, to.z, 1.0, -1, a.h or 0.0, 0.75, 0)
        else walking[id] = nil; TaskStandStill(e, -1) end
    else
        local at = GetEntityCoords(e)
        if #(at - v3(a)) > 1.5 then TaskGoStraightToCoord(e, a.x, a.y, a.z, 1.0, -1, a.h or 0.0, 0.5, 0)
        else TaskStandStill(e, -1) end
    end
end

local function show(id)
    local a = animals[id]
    local c = a and Config.Animals[a.key]
    if not c or peds[id] then return end
    local h = joaat(c.model)
    if not IsModelValid(h) then return end
    RequestModel(h, false)
    local till = GetGameTimer() + 5000
    while not HasModelLoaded(h) do if GetGameTimer() > till then return end Wait(20) end
    a = animals[id]
    if not a or peds[id] then return end
    local e = CreatePed(h, a.x, a.y, a.z, a.h or 0.0, false, false, false, false)
    if not e or e == 0 then return end
    Citizen.InvokeNative(0x283978A15512B2FE, e, true)                 -- _SET_RANDOM_OUTFIT_VARIATION (else it is invisible)
    SetEntityInvincible(e, true)
    SetEntityCanBeDamaged(e, false)
    SetBlockingOfNonTemporaryEvents(e, true)
    SetPedFleeAttributes(e, 0, false)
    Citizen.InvokeNative(0xFD6943B6DF77E449, e, false)                -- _SET_PED_CAN_BE_LASSOED
    Citizen.InvokeNative(0x25ACFC650B65C538, e, 0.55 + 0.45 * (a.size or 1.0))   -- _SET_PED_SCALE: young ones are small
    local s = surface(a.x, a.y, a.z, e)
    if s then SetEntityCoords(e, a.x, a.y, s + 0.3, false, false, false, false) end
    SetModelAsNoLongerNeeded(h)
    peds[id] = e
    behave(id)
end

RegisterNetEvent('sb_livestock:all', function(list)
    local seen = {}
    for _, a in ipairs(list) do
        local old = animals[a.id]
        animals[a.id], seen[a.id] = a, true
        if old and peds[a.id] then
            if old.mode ~= a.mode or old.leader ~= a.leader then behave(a.id) end
            if math.abs((old.size or 1) - (a.size or 1)) > .02 then Citizen.InvokeNative(0x25ACFC650B65C538, peds[a.id], 0.55 + 0.45 * a.size) end
        end
    end
    for id in pairs(animals) do if not seen[id] then animals[id] = nil drop(id) end end
end)
RegisterNetEvent('sb_livestock:one', function(a)
    local old = animals[a.id]
    animals[a.id] = a
    if peds[a.id] and (not old or old.mode ~= a.mode or old.leader ~= a.leader) then
        if a.mode ~= 'follow' then dropRope(a.id) end
        behave(a.id)
    end
end)
RegisterNetEvent('sb_livestock:gone', function(id) animals[id] = nil drop(id) end)
RegisterNetEvent('sb_livestock:walk', function(id, x, y, z)
    local a = animals[id]
    if not a then return end
    a.x, a.y, a.z = x, y, z
    if peds[id] and a.mode == 'wander' then behave(id) end
end)
CreateThread(function()                                    -- until the server has told us who we are
    Wait(6000)
    TriggerServerEvent('sb_livestock:hello')
    while not myCid do Wait(10000) TriggerServerEvent('sb_livestock:hello') end
end)

local nudged = {}
CreateThread(function()                                    -- keep animals on top of floors and inside their home circle
    while true do
        Wait(1000)
        for id, e in pairs(peds) do
            local a = animals[id]
            if a and DoesEntityExist(e) and a.mode ~= 'follow' then
                local at = GetEntityCoords(e)
                local s = surface(at.x, at.y, at.z + 0.6, e)
                if s and at.z < s - 0.15 then                          -- sunk into the floor: lift it back on
                    SetEntityCoords(e, at.x, at.y, s + 0.3, false, false, false, false)
                elseif a.pen then                                      -- the fence holds, whatever happens
                    local out, ix, iy = penned(a.pen, at)
                    if out > 0.0 then
                        SetEntityCoords(e, ix, iy, (slope(ix, iy, at.z, e) or at.z) + 0.3, false, false, false, false)
                        walking[id] = nil; ClearPedTasks(e); TaskStandStill(e, -1)
                    end
                elseif a.mode == 'wander' and a.hx then
                    local home = vector3(a.hx, a.hy, a.hz)
                    local fx, fy = at.x - a.hx, at.y - a.hy
                    if math.sqrt(fx * fx + fy * fy) > Config.WanderRadius + 1.5 or math.abs(at.z - a.hz) > 2.5 then
                        local hs = surface(a.hx, a.hy, a.hz, e)                 -- got out (or fell): straight back home
                        SetEntityCoords(e, a.hx, a.hy, (hs or a.hz) + 0.3, false, false, false, false)
                        walking[id] = nil; ClearPedTasks(e); TaskStandStill(e, -1)
                    end
                end
            end
        end
    end
end)
CreateThread(function()                                    -- stream in and out; keep "stay" animals at their spot
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for id, a in pairs(animals) do
            local e = peds[id]
            local at = (e and DoesEntityExist(e)) and GetEntityCoords(e) or v3(a)
            local d = #(me - at)
            if d < Config.Stream then
                if not e then show(id)
                elseif a.mode == 'wander' and walking[id] then          -- stuck against something: stop and wait for the next spot
                    local w = walking[id]
                    if #(at - w.to) < 1.2 then walking[id] = nil
                    elseif GetGameTimer() - w.t > 5000 then
                        if #(at - w.from) < 0.6 then walking[id] = nil; ClearPedTasks(e); TaskStandStill(e, -1)
                        else w.from, w.t = at, GetGameTimer() end
                    end
                elseif a.mode == 'stay' and #(at - v3(a)) > 2.0 and GetGameTimer() - (nudged[id] or 0) > 8000 then nudged[id] = GetGameTimer(); behave(id) end
            elseif e and d > Config.Stream + 20 then drop(id) end
        end
        Wait(2000)
    end
end)

---------------------------------------------------------------------------
-- the lead rope, and telling the server where followers are
---------------------------------------------------------------------------
local function makeRope(id, from, e)
    local ok, r = pcall(function()
        local a = GetOffsetFromEntityInWorldCoords(from, 0.25, 0.35, 0.05)
        local b = GetOffsetFromEntityInWorldCoords(e, 0.0, 0.45, 0.35)
        local len = #(a - b) + 0.4
        local rope = Citizen.InvokeNative(0xE832D760399EB220, a.x, a.y, a.z, 0.0, 0.0, 0.0, len, 0, len + 2.0, 0.5, 0.5, false, false, false, 1.0, false, 0, false, Citizen.ResultAsInteger())
        if not rope or rope == 0 then return nil end
        Citizen.InvokeNative(0x3D95EC8B6D940AC3, rope, from, e, a.x, a.y, a.z, b.x, b.y, b.z, len, 0, 0, 0, 0, false, -1, -1, 0, 0, false, false)
        return rope
    end)
    if ok and r then ropes[id] = r end
end

CreateThread(function()
    local lastSend = 0
    while true do
        Wait(400)
        local mineList, now = {}, GetGameTimer()
        local myServerId = GetPlayerServerId(PlayerId())
        for id, a in pairs(animals) do
            local e = peds[id]
            if a.mode == 'follow' and e and DoesEntityExist(e) then
                local l = leaderPed(a)
                if Config.Rope and l and not ropes[id] then makeRope(id, l, e) end
                if l then                                         -- walk (or run) straight to its place behind the leader
                    local n = 0
                    for i, b in pairs(animals) do if b.mode == 'follow' and b.leader == a.leader and i < id then n = n + 1 end end
                    local slot = GetOffsetFromEntityInWorldCoords(l, (n % 2 == 0 and 0.9 or -0.9), -2.0 - math.floor(n / 2) * 1.6, 0.0)
                    local p0 = GetEntityCoords(e)
                    local d = #(vector2(p0.x, p0.y) - vector2(slot.x, slot.y))
                    local st = held[id]                              -- behind a fence or a wall: not getting anywhere for 3 seconds
                    if d < 3.0 or not st or #(p0 - st.at) > 0.5 then held[id] = { at = p0, t = now } end
                    if d > 15.0 or now - held[id].t > 3000 then
                        held[id], goal[id] = nil, nil
                        SetEntityCoords(e, slot.x, slot.y, (surface(slot.x, slot.y, slot.z, e) or slot.z - 1.0) + 0.3, false, false, false, false)
                    elseif d > 1.2 then
                        local speed = d > 6.0 and 3.0 or (d > 3.0 and 2.0 or 1.0)
                        local g = goal[id]                           -- only re-aim when the spot moved or the pace changed
                        if not g or #(g.at - slot) > 0.8 or g.speed ~= speed then
                            goal[id] = { at = slot, speed = speed }
                            TaskGoStraightToCoord(e, slot.x, slot.y, slot.z, speed, -1, GetEntityHeading(l), 0.5, 0)
                        end
                    elseif goal[id] then goal[id] = nil; TaskStandStill(e, -1) end
                end
                if a.leader == myServerId then
                    local p = GetEntityCoords(e)
                    mineList[#mineList + 1] = { id = id, x = p.x, y = p.y, z = p.z, h = GetEntityHeading(e) }
                    a.x, a.y, a.z = p.x, p.y, p.z
                    -- left far behind (a cliff, a river): catch up
                    if l and #(p - GetEntityCoords(l)) > 25.0 then
                        local q = GetOffsetFromEntityInWorldCoords(l, 0.0, -3.0, 0.0)
                        SetEntityCoords(e, q.x, q.y, q.z, false, false, false, false)
                    end
                end
            elseif ropes[id] then dropRope(id) end
        end
        if #mineList > 0 and now - lastSend > 2000 then lastSend = now; TriggerServerEvent('sb_livestock:pos', mineList) end
    end
end)

---------------------------------------------------------------------------
-- hold right-click and look at your animal: a box with Follow / Stay / Wander, collect or sell
---------------------------------------------------------------------------
local AIM = 0xF84FA74F
local RAW = { E = 0x45, R = 0x52, G = 0x47, Q = 0x51, F = 0x46 }
local SLAUGHTER_MS = 2000
local function nearButcher(at) for _, b in ipairs(Config.Butchers) do if #(at - b) < Config.SellReach - 1.0 then return true end end return false end
local function aimDir()
    local r = GetGameplayCamRot(2)
    local x, z = math.rad(r.x), math.rad(r.z)
    return vector3(-math.sin(z) * math.abs(math.cos(x)), math.cos(z) * math.abs(math.cos(x)), math.sin(x))
end
local function lookedAt()                                   -- my animal closest to the line of sight, within 12 m
    local cam, dir = GetGameplayCamCoord(), aimDir()
    local me = GetEntityCoords(PlayerPedId())
    local best, bd
    for id, e in pairs(peds) do
        local a = animals[id]
        if a and a.owner == myCid and DoesEntityExist(e) then
            local p = GetEntityCoords(e)
            if #(p - me) < 12.0 then
                local v = p - cam
                local t = v.x * dir.x + v.y * dir.y + v.z * dir.z
                if t > 0 then
                    local off = #(v - dir * t)
                    if off < 1.6 and (not bd or off < bd) then best, bd = id, off end
                end
            end
        end
    end
    return best
end

local boxShown
CreateThread(function()
    local lastKey, holdF = 0, nil
    while true do
        local sleep = 200
        local target = (IsControlPressed(0, AIM) or IsDisabledControlPressed(0, AIM)) and lookedAt() or nil
        if target then
            sleep = 0
            local a, e = animals[target], peds[target]
            local c = Config.Animals[a.key]
            local sell = nearButcher(GetEntityCoords(e))
            local extra = sell and ('Sell to the butcher ($' .. c.sell .. ' grown)') or (c.product and (a.ready and c.product.verb or (c.product.verb .. ' (not ready yet)'))) or nil
            local rows = {}
            if a.mode ~= 'follow' then rows[#rows + 1] = { 'E', 'Follow me' } end
            if a.mode ~= 'stay' then rows[#rows + 1] = { 'R', 'Stay here' } end
            if a.mode ~= 'wander' then rows[#rows + 1] = { 'G', 'Wander' } end
            if extra then rows[#rows + 1] = { 'Q', extra } end
            local fDown = IsRawKeyDown and Yes(IsRawKeyDown(RAW.F))
            if fDown then holdF = holdF or { id = target, t = GetGameTimer() } else holdF = nil end
            if holdF and holdF.id ~= target then holdF = nil end
            local pct = holdF and math.min(100, math.floor((GetGameTimer() - holdF.t) * 100 / SLAUGHTER_MS)) or nil
            rows[#rows + 1] = { 'F', pct and ('Slaughtering... ' .. pct .. '%') or 'Slaughter (hold)' }
            if pct and pct >= 100 then
                holdF = nil; lastKey = GetGameTimer()
                TriggerServerEvent('sb_livestock:slaughter', target)
                Wait(800)
            end
            local sig = target .. a.mode .. (extra or '') .. (pct or '')
            if boxShown ~= sig then boxShown = sig; SendNUIMessage({ action = 'box', title = c.label .. ((a.size or 1) < 1 and ' (young)' or ''), rows = rows }) end
            if GetGameTimer() - lastKey > 700 then
                local order
                if a.mode ~= 'follow' and Yes(IsRawKeyPressed(RAW.E)) then order = 'follow'
                elseif a.mode ~= 'stay' and Yes(IsRawKeyPressed(RAW.R)) then order = 'stay'
                elseif a.mode ~= 'wander' and Yes(IsRawKeyPressed(RAW.G)) then order = 'wander'
                elseif extra and Yes(IsRawKeyPressed(RAW.Q)) then order = sell and 'sell' or 'collect' end
                if order then
                    lastKey = GetGameTimer()
                    if order == 'sell' then TriggerServerEvent('sb_livestock:sell', target)
                    elseif order == 'collect' then TriggerServerEvent('sb_livestock:collect', target)
                    else
                        if order ~= 'follow' then                  -- it stops right where it is now
                            local p2 = GetEntityCoords(e)
                            a.x, a.y, a.z = p2.x, p2.y, p2.z
                            TriggerServerEvent('sb_livestock:pos', { { id = target, x = p2.x, y = p2.y, z = p2.z, h = GetEntityHeading(e) } })
                            Wait(150)
                        end
                        TriggerServerEvent('sb_livestock:order', target, order)
                    end
                end
            end
        elseif boxShown then boxShown = nil; SendNUIMessage({ action = 'box' }) end
        Wait(sleep)
    end
end)

---------------------------------------------------------------------------
-- dealers (K) and troughs (G)
---------------------------------------------------------------------------
local menuOpen = false
local function openMenu()
    local list = {}
    for _, k in ipairs(Config.Order) do
        local c = Config.Animals[k]
        list[#list + 1] = { key = k, label = c.label, price = c.price, gives = c.product and c.product.label or (c.kind == 'pig' and 'sold to butchers' or 'breeding') }
    end
    menuOpen = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'menu', list = list })
end
RegisterNUICallback('buy', function(d, cb) if d and d.key then TriggerServerEvent('sb_livestock:buy', d.key) end cb('ok') end)
RegisterNUICallback('close', function(_, cb) menuOpen = false SetNuiFocus(false, false) cb('ok') end)

local troughModels = {}
for kind, t in pairs(Config.Troughs) do for _, m in ipairs(t.models) do troughModels[#troughModels + 1] = { kind = kind, hash = joaat(m) } end end
local function nearTrough(at)
    for _, t in ipairs(troughModels) do
        local o = GetClosestObjectOfType(at.x, at.y, at.z, 2.2, t.hash, false, false, false)
        if o and o ~= 0 then return t.kind end
    end
end
local function haveAnimalsNear(at) for _, a in pairs(animals) do if a.owner == myCid and #(at - v3(a)) < 60.0 then return true end end return false end

CreateThread(function()
    local lastFill = 0
    while true do
        local ped = PlayerPedId()
        local at = GetEntityCoords(ped)
        local shown = false
        if not menuOpen and not Yes(IsPedOnMount(ped)) and not Yes(IsPedInAnyVehicle(ped, false)) then
            for _, d in ipairs(Config.Dealers) do
                if #(at - d.at) < Config.DealerReach then
                    shown = true
                    ask('K', 'Buy livestock')
                    if Yes(IsRawKeyPressed(K)) then openMenu() Wait(500) end
                    break
                end
            end
            if not shown and haveAnimalsNear(at) then
                local kind = nearTrough(at)
                if kind then
                    shown = true
                    ask('G', Config.Troughs[kind].text)
                    if Yes(IsRawKeyPressed(G)) and GetGameTimer() - lastFill > 2000 then
                        lastFill = GetGameTimer()
                        TriggerServerEvent('sb_livestock:fill', kind)
                    end
                end
            end
        end
        if not shown then ask() end
        Wait(shown and 0 or 400)
    end
end)

-- dealer map markers
CreateThread(function()
    for _, d in ipairs(Config.Dealers) do
        local b = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, d.at.x, d.at.y, d.at.z)            -- _BLIP_ADD_FOR_COORDS
        SetBlipSprite(b, joaat('blip_shop_animal_trapper'), true)
        Citizen.InvokeNative(0x9CB1A1623062F402, b, 'Livestock Dealer')                                     -- _SET_BLIP_NAME
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for id in pairs(peds) do drop(id) end
    if menuOpen then SetNuiFocus(false, false) end
end)

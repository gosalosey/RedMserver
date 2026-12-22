-- Trains (client): brings out a train of its own when one is near and keeps it where the server says it is.
-- No train is shared between players, because shared trains lose their carriages when the game hands them on.
local N = Citizen.InvokeNative
local S = Config.Stations
local now, seen = {}, 0                                    -- the last news from the server
local trains, clerks, blips, dots = {}, {}, {}, {}
local aboard, ticket, window = nil, nil, false

local function yes(v) return v == true or v == 1 end
local function there(e) return e and e ~= 0 and yes(DoesEntityExist(e)) end
local function note(...) TriggerServerEvent('sb_trains:note', ...) end
local function load(h)
    if not yes(IsModelValid(h)) then return nil end
    RequestModel(h, false)
    local till = GetGameTimer() + 10000
    while not yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function flat(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function blip(at, name)
    local b = N(0x554D9D53F696D002, 1664425300, at.x, at.y, at.z)      -- _BLIP_ADD_FOR_COORDS
    SetBlipSprite(b, joaat('blip_ambient_train'), true)
    N(0x9CB1A1623062F402, b, name)                         -- _SET_BLIP_NAME
    return b
end

RegisterNetEvent('sb_trains:where', function(list) now, seen = list, GetGameTimer() end)
RegisterNetEvent('sb_trains:ticket', function(k) ticket = k; if k then k.at = GetGameTimer() end end)
local function place(i)                                    -- where train i is at this moment -> way, next way, metres, speed, station
    local d = now[i]
    if d then return d[1], d[2], d[3] + d[4] * math.min(3.0, (GetGameTimer() - seen) / 1000), d[4], d[5] end
end

---------------------------------------------------------------------------
-- making and removing
---------------------------------------------------------------------------
local function remove(i)
    local t = trains[i]
    trains[i] = nil
    if t and there(t.e) then N(0x0D3630FB07E8B570, Citizen.PointerValueIntInitialized(t.e)) end        -- DELETE_MISSION_TRAIN
end

local function gather(t)                                   -- the engine and everything behind it, once the game has put it there
    local had, list, all = {}, {}, {}
    local function add(e) if there(e) and not had[e] then had[e] = true; list[#list + 1] = e end end
    add(t.e)
    local n = N(0x60B7D1DCC312697D, t.e, Citizen.ResultAsInteger())        -- _GET_TRAIN_CARRIAGE_TRAILER_NUMBER
    for c = 0, math.max(math.tointeger(n) or 0, t.want) do add(N(0xD0FB093A4CDB932C, t.e, c, Citizen.ResultAsInteger())) end          -- GET_TRAIN_CARRIAGE
    if #list < t.want then                                 -- those the game does not name: vehicles of this train's models close by
        local p = GetEntityCoords(t.e)
        for _, v in ipairs(GetGamePool('CVehicle')) do
            if t.models[GetEntityModel(v) & 0xFFFFFFFF] and #(GetEntityCoords(v) - p) < 25.0 * t.want then all[#all + 1] = v end
        end
        for _, v in ipairs(all) do add(v) end
    end
    if #list ~= #t.cars then t.cars = list; note('made', ('cars found: %d of %d'):format(#list, t.want), 'by name ' .. tostring(n)) end
end

local function build(i, flip)
    local models = {}
    local cars = N(0x635423D55CA84FC8, Config.Model, Citizen.ResultAsInteger())                        -- _GET_NUM_CARS_FROM_TRAIN_CONFIG
    for c = 0, cars - 1 do
        local m = N(0x8DF5F6A19F99F0D5, Config.Model, c, Citizen.ResultAsInteger())                    -- _GET_TRAIN_MODEL_FROM_TRAIN_CONFIG_BY_CAR_INDEX
        models[(m or 0) & 0xFFFFFFFF] = true
        if not load(m) then return nil, 'model ' .. tostring(m) end
    end
    local way, nxt, s = place(i)
    if not way then return nil, 'no place' end
    local x, y, z, dir, dx, dy = Rail.near(way, nxt, s)
    -- _CREATE_MISSION_TRAIN: config, place, direction, passengers, p6 (off, hoping for a train of this game alone), conductor
    local e = N(0xC239DBD9A57D2A71, Config.Model, x, y, z, (dir == 1) ~= flip, false, false, true, Citizen.ResultAsInteger())
    if not there(e) then return nil, 'not made' end
    local t = { e = e, cars = { e }, box = {}, bad = 0, models = models, want = cars, look = GetGameTimer() + 1500 }
    t.shared = yes(NetworkGetEntityIsNetworked(e))
    if t.shared then                                       -- should not happen; if it does, keep it out of the other players' games
        N(0xF1CA12B18AEF5298, e, true)                     -- NETWORK_SET_ENTITY_ONLY_EXISTS_FOR_PARTICIPANTS
    end
    N(0x4182C037AA1F0091, e, false)                        -- _SET_TRAIN_STOPS_FOR_STATIONS: the server decides that
    N(0xE6BD7DD3FD474415, e, false)                        -- _SET_TRAIN_COLLISION_AVOIDANCE_ENABLED
    N(0x9F29999DFDF2AEB8, e, 28.0)                         -- _SET_TRAIN_MAX_SPEED
    N(0xBA8818212633500A, e, 0, true)                      -- SET_TRANSPORT_CONFIG_FLAG: the engine is not for players to drive
    local driver = GetPedInVehicleSeat(e, -1)
    if there(driver) then SetEntityInvincible(driver, true); SetBlockingOfNonTemporaryEvents(driver, true) end
    local f = GetEntityForwardVector(e)
    t.wrong = f.x * dx + f.y * dy < -0.3
    return t
end
local function bring(i)                                    -- a train that faces the right way -> did it work?
    local t, why = build(i, false)
    if t and t.wrong then
        trains[i] = t; remove(i); Wait(200)
        t, why = build(i, true)
        note('turned', i, now[i] and now[i][3])
        Wait(1100)
    end
    if not t then note('failed', i, why) return false end
    trains[i] = t
    note('made', ('train %d, %d cars expected'):format(i, t.want), t.shared and 'SHARED' or 'own')
    return true
end
local making = false
local function make(i)
    if making then return end
    making = true
    CreateThread(function()
        local ok, done = pcall(bring, i)
        if not ok then note('failed', i, done) end
        if not ok or not done then Wait(15000) end
        making = false
    end)
end

---------------------------------------------------------------------------
-- driving
---------------------------------------------------------------------------
local function switches(p, way, nxt, s)
    for k, w in ipairs(Config.Switches) do
        if flat(p, w.at.x, w.at.y) < 250.0 then
            local set = w[(k == 1 and s > Rail.len[way] / 2) and nxt or way] == 1
            N(0xE6C5E2125EB210C1, w.track, w.n, set)       -- _SET_TRAIN_TRACK_JUNCTION_SWITCH
            N(0x3ABFA128F5BF5A70, w.track, w.n, set)       -- the game's own script always calls these two together
        end
    end
end
local function whistle(t, what)
    if t.said ~= what then
        t.said = what
        N(0xCFE122EC635CC2B2, t.e, what, false, false)     -- _TRIGGER_TRAIN_WHISTLE
    end
end
local function putBack(i)                                  -- the train left the line with the player on it
    DoScreenFadeOut(500); Wait(600)
    remove(i); Wait(200)
    local ok, done = pcall(bring, i)
    if ok and done then
        local t = trains[i]
        Wait(1500); gather(t)
        local p = GetOffsetFromEntityInWorldCoords(t.cars[math.max(1, #t.cars - 1)], 0.0, 0.0, 1.6)
        SetEntityCoords(PlayerPedId(), p.x, p.y, p.z, false, false, false, false)
    end
    Wait(700); DoScreenFadeIn(700)
end

local function drive(i)
    local t = trains[i]
    local way, nxt, s, v, at = place(i)
    if not there(t.e) then trains[i] = nil return end
    if #t.cars < t.want and GetGameTimer() > t.look then t.look = GetGameTimer() + 3000; gather(t) end
    local p = GetEntityCoords(t.e)
    local off, is = Rail.locate(way, nxt, s, p, 400.0)
    local err = s - is                                     -- metres it is behind
    local want = v + math.max(-6.0, math.min(8.0, err * 0.25))
    if v < 0.1 then want = err > 1.0 and math.min(4.0, err * 0.4) or 0.0 end
    want = math.max(0.0, math.min(27.0, want))
    N(0x01021EB2E96B793C, t.e, want + 0.0)                 -- SET_TRAIN_CRUISE_SPEED
    if not t.pushed then t.pushed = true; N(0xDFBA6BBFF7CCAFBB, t.e, v + 0.0)      -- SET_TRAIN_SPEED: it comes out already rolling
    elseif want == 0.0 and GetEntitySpeed(t.e) < 1.5 then N(0xDFBA6BBFF7CCAFBB, t.e, 0.0) end
    switches(p, way, nxt, s)
    if at > 0 then whistle(t, 'STOPPED')
    elseif now[i][9] < 450 and v > 8 then whistle(t, 'NEXT_STATION')
    elseif v > 0.5 and t.said == 'STOPPED' then whistle(t, 'MOVING')
    elseif now[i][9] > 600 then t.said = nil end
    -- off the line, or hopelessly behind: start afresh. With the player on it only when it is really lost.
    local riding = aboard == i
    t.bad = (off > 35.0 or math.abs(err) > (riding and 300.0 or 70.0)) and t.bad + 1 or 0
    if t.bad > 16 then
        note('strayed', ('%.0f m off, %.0f m behind'):format(off, err), ('at %.0f %.0f'):format(p.x, p.y))
        if riding then putBack(i) else remove(i) end
    end
end

CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    SetRandomTrains(false)                                 -- the game's own trains would run into these
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for i = 1, #now do
            local way, nxt, s = place(i)
            local x, y = Rail.near(way, nxt, s)
            local d = flat(me, x, y)
            if trains[i] then
                if (d > Config.Hide and aboard ~= i) or GetGameTimer() - seen > 20000 then remove(i) else drive(i) end
            elseif d < Config.Show and GetGameTimer() - seen < 5000 then make(i) end
        end
        Wait(250)
    end
end)

---------------------------------------------------------------------------
-- on board or not
---------------------------------------------------------------------------
local function standsOn(me)
    local p = GetEntityCoords(me)
    for i, t in pairs(trains) do
        for _, car in ipairs(t.cars) do
            if there(car) and #(p - GetEntityCoords(car)) < 20.0 then
                if not t.box[car] then t.box[car] = { GetModelDimensions(GetEntityModel(car)) } end
                local o, a, b = GetOffsetFromEntityGivenWorldCoords(car, p.x, p.y, p.z), t.box[car][1], t.box[car][2]
                if o.x > a.x - 0.2 and o.x < b.x + 0.2 and o.y > a.y - 0.4 and o.y < b.y + 0.4 and o.z > 0.6 and o.z < b.z + 2.0 then return i end
            end
        end
    end
end
CreateThread(function()
    local maybe, since = nil, 0
    while true do
        Wait(300)
        local me = PlayerPedId()
        local on = nil
        if next(trains) and not yes(IsEntityDead(me)) then on = standsOn(me) end
        if on ~= maybe then maybe, since = on, GetGameTimer() end
        if maybe ~= aboard and GetGameTimer() - since > (maybe and 1200 or 3000) then
            aboard = maybe
            TriggerServerEvent('sb_trains:aboard', aboard or false)
        end
    end
end)

---------------------------------------------------------------------------
-- clerks and the map
---------------------------------------------------------------------------
CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    for i, s in ipairs(S) do blips[i] = blip(s.clerk or s.stop, 'Train Station: ' .. s.name) end
    while true do
        local p = GetEntityCoords(PlayerPedId())
        for i, s in ipairs(S) do
            if s.clerk then
                local d = #(p - s.clerk.xyz)
                if d < 60.0 and not there(clerks[i]) then
                    local h = load(joaat(Config.Clerk))
                    local e = h and CreatePed(h, s.clerk.x, s.clerk.y, s.clerk.z - 1.0, s.clerk.w, false, false, false, false)
                    if there(e) then
                        N(0x283978A15512B2FE, e, true)     -- _SET_RANDOM_OUTFIT_VARIATION: without it nobody sees them
                        SetEntityInvincible(e, true); SetBlockingOfNonTemporaryEvents(e, true)
                        Wait(500); FreezeEntityPosition(e, true)
                        clerks[i] = e
                    end
                elseif d > 90.0 and clerks[i] then
                    if there(clerks[i]) then SetEntityAsMissionEntity(clerks[i], true, true); DeleteEntity(clerks[i]) end
                    clerks[i] = nil
                end
            end
        end
        for i = 1, #now do
            local way, nxt, s = place(i)
            local x, y, z = Rail.near(way, nxt, s)
            if not dots[i] then dots[i] = blip(vector3(x, y, z), 'Train') else SetBlipCoords(dots[i], x, y, z) end
        end
        Wait(1000)
    end
end)

---------------------------------------------------------------------------
-- the key and the window
---------------------------------------------------------------------------
local function shut() if window then window = false; SetNuiFocus(false, false); SendNUIMessage({ shut = true }) end end
RegisterNetEvent('sb_trains:open', function(d) window = d.station; SetNuiFocus(true, true); SendNUIMessage({ open = d }) end)
RegisterNUICallback('shut', function(_, cb) shut(); cb('ok') end)
RegisterNUICallback('do', function(d, cb)
    local i = window
    shut(); cb('ok')
    if not i then return end
    if d.what == 'buy' then TriggerServerEvent('sb_trains:buy', i, math.tointeger(tonumber(d.to)))
    elseif d.what == 'again' then TriggerServerEvent('sb_trains:again', i)
    elseif d.what == 'refund' then TriggerServerEvent('sb_trains:refund', i) end
end)

local function about(s) return s < 45 and 'any moment now' or ('in about %d min'):format(math.ceil(s / 60)) end
local function box()                                       -- the small box at the side: title, line, note
    local gone = ticket and (GetGameTimer() - ticket.at) / 1000 or 0
    local d = aboard and now[aboard]
    if d then
        local mine, line, n = ticket and ticket.aboard, '', ''
        if d[5] > 0 then line = ('%s: leaving %s'):format(S[d[5]].name, d[6] > 0 and ('in %d s'):format(math.ceil(d[6] / 10) * 10) or 'soon')
        elseif d[7] > 0 then line = ('Next stop: %s, %s'):format(S[d[7]].name, about(d[8])) end
        if mine and ticket.arrive and (d[7] == 0 or S[d[7]].name ~= ticket.to) then n = ('%s %s'):format(ticket.to, about(math.max(0, ticket.arrive - gone))) end
        return { t = mine and 'Ticket to ' .. ticket.to or 'On the train', w = line, n = n }
    elseif ticket and ticket.train and ticket.board then
        return { t = 'Train to ' .. ticket.to, w = 'From ' .. (ticket.from or ''), n = 'There ' .. about(math.max(0, ticket.board - gone)) }
    end
end
CreateThread(function()
    local shown
    while true do
        local me, at = PlayerPedId(), nil
        local paused = yes(IsPauseMenuActive())
        if window and window > 0 and yes(IsEntityDead(me)) then shut() end
        if not window and not yes(IsEntityDead(me)) and not paused and not yes(IsNuiFocused()) and not yes(IsPedOnMount(me)) then
            local p = GetEntityCoords(me)
            for i, s in ipairs(S) do if #(p - (s.clerk and s.clerk.xyz or s.stop)) < (s.clerk and Config.Reach or 11.0) then at = i end end
            if aboard then at = 0 end
        end
        local text = at and (at == 0 and 'Ask the conductor' or S[at].clerk and 'Train tickets and times' or 'Read the train timetable')
        local b = not paused and box() or nil
        local key = (text or '') .. (b and b.t .. b.w .. b.n or '')
        if key ~= shown then shown = key; SendNUIMessage({ ask = text and { Config.Keyname, text } or false, box = b or false }) end
        local till = GetGameTimer() + 250
        repeat
            Wait(at and 0 or 250)
            if at and yes(IsRawKeyPressed(Config.Key)) then TriggerServerEvent('sb_trains:talk', at); Wait(600) break end
        until GetGameTimer() >= till
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    if window then SetNuiFocus(false, false) end
    for i in pairs(trains) do remove(i) end
    for _, b in pairs(blips) do RemoveBlip(b) end
    for _, b in pairs(dots) do RemoveBlip(b) end
    for _, e in pairs(clerks) do if there(e) then DeleteEntity(e) end end
end)

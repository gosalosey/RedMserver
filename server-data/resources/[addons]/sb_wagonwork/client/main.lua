-- Wagon work (client): prompts, map markers, and the people: passengers, crews and customers.
local N, INT = Citizen.InvokeNative, Citizen.ResultAsInteger()
local K, G = 0x4B, 0x47                                    -- the K and G keys
local job, jobEnds, shown = nil, nil, nil
local wagon, kind = nil, nil                               -- the wagon that is out, and its entry in the config
local people, crew, blips, dest = {}, {}, {}, nil
local onWagon, room, working = 0, Config.Hunt.room, false

local function yes(v) return v == true or v == 1 end
local function tip(m) TriggerEvent('vorp:TipRight', m, 5000) end
local function free(me) return not yes(IsEntityDead(me)) and not yes(IsPauseMenuActive()) and not yes(IsNuiFocused()) end
local function flat(a, b) return #(vector2(a.x, a.y) - vector2(b.x, b.y)) end
local function at(s) return s.at or s end                    -- a place: { name, at } (or a bare vector)
local function stopAt(p, list) for i, s in ipairs(Config[list or 'Stops']) do if flat(p, at(s)) < Config.StopReach then return i end end end
local function placeOf(j) return Config[j.list or 'Stops'][j.to] end
local function alive(e) return e and DoesEntityExist(e) and not yes(IsEntityDead(e)) end

local function load(model)
    local h = joaat(model)
    if not yes(IsModelValid(h)) then return nil end
    RequestModel(h, false)
    local till = GetGameTimer() + 8000
    while not HasModelLoaded(h) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function person(list, at)
    local h = load(list[math.random(#list)]) or load(list[1])
    if not h then return nil end
    local hit, z = GetGroundZFor_3dCoord(at.x, at.y, at.z + 2.0, false)
    local p = CreatePed(h, at.x, at.y, yes(hit) and math.abs(z - at.z) < 4 and z or at.z - 1.0, math.random(0, 359) + 0.0, true, true, false, false)
    SetModelAsNoLongerNeeded(h)
    if not p or p == 0 then return nil end
    N(0x283978A15512B2FE, p, true)                         -- _SET_RANDOM_OUTFIT_VARIATION: without it nobody sees them
    SetEntityAsMissionEntity(p, true, true)
    SetBlockingOfNonTemporaryEvents(p, true)
    return p
end
local function sendOff(list)                               -- they walk away, and are tidied up later
    for _, p in ipairs(list) do
        if DoesEntityExist(p) then
            ClearPedTasks(p)
            N(0xBB9CE077274F6A1B, p, 10.0, 10)             -- TASK_WANDER_STANDARD
            SetTimeout(25000, function() if DoesEntityExist(p) then DeletePed(p) end end)
        end
    end
end
local function wipe(list) for _, p in ipairs(list) do if DoesEntityExist(p) then DeletePed(p) end end end

---------------------------------------------------------------------------
-- map
---------------------------------------------------------------------------
local function blip(p, name, sprite, color)
    local b = N(0x554D9D53F696D002, 1664425300, p.x, p.y, p.z)          -- _BLIP_ADD_FOR_COORDS
    SetBlipSprite(b, joaat(sprite), true)
    if color then N(0x662D364ABF16DE2F, b, joaat(color)) end            -- BLIP_ADD_MODIFIER: its color
    N(0x9CB1A1623062F402, b, name)                         -- _SET_BLIP_NAME
    return b
end
local function clearRoute()
    if dest then RemoveBlip(dest); dest = nil; SetGpsMultiRouteRender(false); ClearGpsMultiRoute() end
end
local function route(s)
    clearRoute()
    local p, a = GetEntityCoords(PlayerPedId()), at(s)
    dest = blip(a, s.name or 'Destination', 'blip_mp_travelling_saleswoman', Config.DestColor)
    StartGpsMultiRoute(6, true, true)
    AddPointToGpsMultiRoute(p.x, p.y, p.z, false)
    AddPointToGpsMultiRoute(a.x, a.y, a.z, false)
    SetGpsMultiRouteRender(true)
end
local function marks()                                     -- only while a wagon that needs them is out: its own places, in its own color
    for _, b in ipairs(blips) do RemoveBlip(b) end
    blips = {}
    local m = kind and Config.Map[kind.job]
    if not m then return end
    for _, s in ipairs(Config[m.list]) do blips[#blips + 1] = blip(at(s), s.name and (m.name .. ': ' .. s.name) or m.name, m.sprite, m.color) end
end

---------------------------------------------------------------------------
-- passengers
---------------------------------------------------------------------------
local function board()
    local veh, j = wagon, job
    local who = j and j.haul and Config.Crew or Config.Travellers
    if not veh or not j then return end
    local seats, most = {}, math.max(1, N(0xA9C55F1C15E62E06, veh, INT) or 1)      -- GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS
    for i = 1, most - 1 do if yes(IsVehicleSeatFree(veh, i)) then seats[#seats + 1] = i end end
    if yes(IsVehicleSeatFree(veh, 0)) then seats[#seats + 1] = 0 end                 -- next to the driver comes last
    for i = 1, math.min(j.n, #seats) do
        local p = person(who, GetOffsetFromEntityInWorldCoords(veh, 4.5, -1.5 + i * 1.1, 0.0))
        if p then
            people[#people + 1] = p
            N(0xC20E50AA46D09CA8, p, veh, 20000, seats[i], 1.0, 1, 0)                 -- TASK_ENTER_VEHICLE
        end
    end
    local till = GetGameTimer() + 18000
    while job and GetGameTimer() < till do
        local all = true
        for _, p in ipairs(people) do if not yes(IsPedInVehicle(p, veh, false)) then all = false end end
        if all then break end
        Wait(300)
    end
    local inside, n = {}, 0
    for i, p in ipairs(people) do                          -- somebody who could not find the door is helped in
        if DoesEntityExist(p) and DoesEntityExist(veh) and not yes(IsPedInVehicle(p, veh, false)) then
            ClearPedTasksImmediately(p); SetPedIntoVehicle(p, veh, seats[i]); Wait(200)
        end
        if alive(p) and yes(IsPedInVehicle(p, veh, false)) then inside[#inside + 1] = p; n = n + 1 elseif DoesEntityExist(p) then DeletePed(p) end
    end
    people = inside
    TriggerServerEvent('sb_wagonwork:boarded', n)
end
local function letOut()
    local out, veh = people, wagon
    people = {}
    for _, p in ipairs(out) do if DoesEntityExist(p) and veh and DoesEntityExist(veh) then N(0xD3DBCE61A490BE02, p, veh, 0, 0); Wait(700) end end      -- TASK_LEAVE_VEHICLE
    Wait(3000)
    sendOff(out)
end

---------------------------------------------------------------------------
-- what the server says
---------------------------------------------------------------------------
RegisterNetEvent('sb_wagonwork:job', function(j)
    local was = job
    job = j
    jobEnds = j and j.secs and GetGameTimer() + j.secs * 1000 or nil
    if not j then
        clearRoute()
        if #people > 0 then CreateThread(letOut) end
        if #crew > 0 then local c = crew; crew = {}; SetTimeout(12000, function() sendOff(c) end) end
        return
    end
    if j.stage == 'board' and (not was or was.stage ~= 'board') then CreateThread(board)
    elseif j.stage == 'drive' and (not was or was.stage ~= 'drive') then route(placeOf(j)) end
end)
RegisterNetEvent('sb_wagonwork:load', function(n, most)
    onWagon, room = n, most
    if not wagon or not kind or kind.job ~= 'hunt' then return end
    if n > 0 then
        N(0x75F90E4051CC084C, wagon, joaat('pg_mp005_huntingWagonTarp01'))                  -- the load under a tarp, higher with every animal
        N(0x31F343383F19C987, wagon, math.min(1.0, n / most), true)                         -- _SET_BATCH_TARP_HEIGHT
    else N(0x75F90E4051CC084C, wagon, 0) end
end)
RegisterNetEvent('sb_wagonwork:stowed', function(net)
    if yes(NetworkDoesNetworkIdExist(net)) then local e = NetworkGetEntityFromNetworkId(net); if e ~= 0 and DoesEntityExist(e) then SetEntityAsMissionEntity(e, true, true); DeleteEntity(e) end end
end)
RegisterNetEvent('sb_wagonwork:fed', function()
    for _, p in ipairs(crew) do if alive(p) then ClearPedTasks(p); TaskStartScenarioInPlaceHash(p, joaat('WORLD_HUMAN_COFFEE_DRINK'), -1, true, 0, -1.0, false) end end
end)
RegisterNetEvent('sb_wagonwork:customer', function()
    if not wagon then return end
    local from = GetOffsetFromEntityInWorldCoords(wagon, math.random() < .5 and 11.0 or -11.0, math.random(-6, 2) + 0.0, 0.0)
    local p = person(Config.Travellers, from)
    if not p then return end
    N(0x6A071245EB0D1882, p, PlayerPedId(), -1, 1.8, 1.2, 0.0, 0)                           -- TASK_GO_TO_ENTITY
    SetTimeout(Config.Market.walk * 1000 + 2500, function() sendOff({ p }) end)
end)

---------------------------------------------------------------------------
-- the hunting wagon
---------------------------------------------------------------------------
local function carrying(me)
    local e = N(0xD806CD2A4F2C2996, me)                    -- _GET_FIRST_ENTITY_PED_IS_CARRYING
    return e and e ~= 0 and e ~= false and DoesEntityExist(e) and e or nil
end
local function stow(me, e)
    if working then return end
    working = true
    if not yes(NetworkGetEntityIsNetworked(e)) then NetworkRegisterEntityAsNetworked(e); Wait(300) end
    local till = GetGameTimer() + 1500
    while not yes(NetworkHasControlOfEntity(e)) and GetGameTimer() < till do NetworkRequestControlOfEntity(e); Wait(50) end
    if DoesEntityExist(e) and yes(NetworkGetEntityIsNetworked(e)) then
        local pelt = yes(N(0x255B6DB4E3AD3C3E, e))         -- _GET_IS_CARRIABLE_PELT
        local q = pelt and N(0x31FEF6A20F00B963, e, INT) or nil      -- _GET_CARRIABLE_FROM_ENTITY: tells how good it is
        TriggerServerEvent('sb_wagonwork:hunt', NetworkGetNetworkIdFromEntity(e), pelt and 'pelt' or 'carcass', q and math.tointeger(q) or nil)
    else tip('That could not be loaded. Put it down and try again.') end
    Wait(1200)
    working = false
end

---------------------------------------------------------------------------
-- watching the wagon (slow) and the keys (fast)
---------------------------------------------------------------------------
CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    while true do
        local ok, veh = pcall(function() return exports.sb_stables:GetWagon() end)
        veh = ok and veh and veh ~= 0 and DoesEntityExist(veh) and veh or nil
        if veh ~= wagon then
            wagon, kind, onWagon = veh, nil, 0
            if veh then
                for model, e in pairs(Config.Wagons) do if (joaat(model) & 0xFFFFFFFF) == (GetEntityModel(veh) & 0xFFFFFFFF) then kind = e end end
                TriggerServerEvent('sb_wagonwork:hello')
                CreateThread(function() Wait(5000); if wagon == veh then tip(kind and kind.tip or Config.FreightTip) end end)
            end
            marks()
        end
        -- the crew waits at the place; they appear when you come near
        if job and job.type == 'chuck' and job.stage == 'drive' and #crew == 0 and flat(GetEntityCoords(PlayerPedId()), Config.Stops[job.to].at) < 70.0 then
            local at = Config.Stops[job.to].at
            for i = 1, 4 do
                local a = i * 1.57
                local p = person(Config.Crew, vector3(at.x + math.cos(a) * 2.2, at.y + math.sin(a) * 2.2, at.z))
                if p then crew[#crew + 1] = p end
            end
            if #crew == 0 then Wait(5000) end
        end
        -- passengers hurt, or the coach left standing
        if job and (job.type == 'coach' or job.type == 'crew') and job.stage == 'drive' then
            for _, p in ipairs(people) do if not alive(p) then TriggerServerEvent('sb_wagonwork:lost', 'hurt') break end end
            if wagon and #(GetEntityCoords(wagon) - GetEntityCoords(PlayerPedId())) > 250.0 then TriggerServerEvent('sb_wagonwork:lost', 'left') end
        end
        Wait(1000)
    end
end)
CreateThread(function()                                    -- hard knocks, and a word from the passengers
    local speed, hit, talk = 0.0, 0, GetGameTimer() + 60000
    while true do
        if job and (job.type == 'coach' or (job.haul and Config.Hauls[job.type].care)) and job.stage == 'drive' and wagon and DoesEntityExist(wagon) then
            Wait(100)
            local now, t = GetEntitySpeed(wagon), GetGameTimer()
            if speed - now > 4.0 and t > hit and yes(HasEntityCollidedWithAnything(wagon)) then
                hit = t + 3000
                TriggerServerEvent('sb_wagonwork:bump')
                tip(job.type == 'coach' and 'Passenger: "Careful! We are not a load of turnips!"' or 'Something in the back broke loose. Drive gently.')
            end
            speed = now
            if job.type == 'coach' and t > talk then talk = t + math.random(90, 180) * 1000; tip(Config.Chat[math.random(#Config.Chat)]) end
        else speed = 0.0; talk = math.max(talk, GetGameTimer() + 45000); Wait(700) end
    end
end)

local function key(k, text) return ('<kbd>%s</kbd>%s'):format(k, text) end
local function ask(me)                                     -- what can be done here -> text, K does, G does
    if not wagon or not kind then return end
    local at, w = GetEntityCoords(me), GetEntityCoords(wagon)
    local far, inside = #(at - w), GetVehiclePedIsIn(me, false) == wagon
    local driving = inside and GetPedInVehicleSeat(wagon, -1) == me
    local slow = GetEntitySpeed(wagon) < 1.0
    if kind.job == 'hunt' then
        if inside then return end
        if onWagon > 0 then
            for _, b in ipairs(Config.Butchers) do
                if #(at - b) < 4.5 and #(w - b) < Config.Hunt.butcherReach then
                    return key('K', ('Sell the wagon load (%d)'):format(onWagon)), function() TriggerServerEvent('sb_wagonwork:huntSell') end
                end
            end
        end
        if far < Config.Hunt.reach and not working then
            local e = carrying(me)
            if e then return key('K', ('Load it on the wagon (%d of %d)'):format(onWagon, room)), function() stow(me, e) end end
        end
        return
    end
    if far > 12.0 then return end
    local H = Config.Hauls[kind.job]
    local here = stopAt(w, H and H.from)
    if job and job.stage == 'offer' then
        return key('K', (job.type == 'coach' or job.type == 'crew') and 'Take them' or 'Take the job') .. ' &nbsp; ' .. key('G', 'Ask somebody else'),
            function() TriggerServerEvent('sb_wagonwork:accept') end, function() TriggerServerEvent('sb_wagonwork:ask') end
    end
    if kind.job == 'coach' then
        if not driving or not slow then return end
        if not job and here then return key('K', 'Look for passengers'), function() TriggerServerEvent('sb_wagonwork:ask') end end
        if job and job.stage == 'drive' and here == job.to then return key('K', 'Let your passengers off'), function() TriggerServerEvent('sb_wagonwork:arrive') end end
    elseif kind.job == 'chuck' then
        if not job and here and slow then return key('K', 'Ask who needs a hot meal'), function() TriggerServerEvent('sb_wagonwork:ask') end end
        if job and job.stage == 'drive' and here == job.to and not inside and far < 8.0 then
            return key('K', ('Serve %d meals'):format(job.n)), function() TriggerServerEvent('sb_wagonwork:serve') end
        end
    elseif H then
        if not driving or not slow then return end
        if not job and here then return key('K', H.ask), function() TriggerServerEvent('sb_wagonwork:ask') end end
        if job and job.stage == 'drive' and stopAt(w, job.list) == job.to then return key('K', H.drop), function() TriggerServerEvent('sb_wagonwork:drop') end end
    elseif kind.job == 'market' and not inside and far < 5.0 then
        if job then return key('K', 'Close the stall'), function() TriggerServerEvent('sb_wagonwork:stall') end end
        if here then return key('K', 'Open your stall'), function() TriggerServerEvent('sb_wagonwork:stall') end end
    end
end
local function box()                                       -- the little box on the right
    local j = job
    if not j or j.stage == 'board' then return nil end
    local left = jobEnds and math.max(0, math.ceil((jobEnds - GetGameTimer()) / 1000)) or nil
    local clock = left and ('%d:%02d'):format(left // 60, left % 60) or nil
    if j.type == 'market' then return { title = 'Your stall', what = ('Sold for $%.2f'):format(j.sum), note = 'Stay by the cart' } end
    local to = placeOf(j).name
    if j.haul then
        local H = Config.Hauls[j.type]
        return { title = H.what, what = (H.people and ('%d workers to %s'):format(j.n, to) or 'To ' .. to), note = ('%.1f km, pays up to $%.2f'):format(j.km, j.pay),
            more = H.care and 'Hard knocks cost you: drive gently' or 'Get them there safe' }
    end
    if j.type == 'coach' then
        return { title = j.stage == 'offer' and j.who or 'Passengers', what = 'To ' .. to, note = ('%.1f km, pays $%.2f and a tip'):format(j.km, j.pay),
            more = j.stage == 'offer' and j.hurry and ('In a hurry: extra pay within %d:%02d'):format(j.hurry // 60, j.hurry % 60)
                or j.stage == 'drive' and j.hurry and (left > 0 and 'On time for ' .. clock or 'Running late') or 'A smooth ride tips better' }
    end
    return { title = 'Hungry crew', what = ('%d meals to %s'):format(j.n, to), note = ('%.1f km, pays $%.2f and the price of the food'):format(j.km, j.pay),
        more = j.stage == 'drive' and ('Put cooked food in the wagon box (U). Time left %s'):format(clock) or 'Three different dishes pay more' }
end
CreateThread(function()
    while true do
        local me = PlayerPedId()
        local text, k, g
        if (wagon or job) and free(me) then text, k, g = ask(me) end
        local b = free(me) and box() or nil
        local sig = (text or '') .. '|' .. (b and (b.title .. b.what .. b.note .. (b.more or '')) or '')
        if sig ~= shown then shown = sig; SendNUIMessage({ ask = text, box = b }) end
        local till = GetGameTimer() + 250
        repeat                                             -- the text is worked out a few times a second, the keys are read every frame
            Wait(text and 0 or 250)
            if text and k and yes(IsRawKeyPressed(K)) then k(); Wait(700) break end
            if text and g and yes(IsRawKeyPressed(G)) then g(); Wait(700) break end
        until GetGameTimer() >= till
    end
end)
RegisterCommand('wagonjob', function()                     -- /wagonjob gives up the trip
    if job and job.type ~= 'market' then TriggerServerEvent('sb_wagonwork:lost', 'off') else tip('You have no wagon job to call off.') end
end, false)
CreateThread(function() Wait(5000); TriggerEvent('chat:addSuggestion', '/wagonjob', 'Call off your coach trip or meal delivery') end)
AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    wipe(people); wipe(crew); clearRoute()
    for _, b in ipairs(blips) do RemoveBlip(b) end
end)

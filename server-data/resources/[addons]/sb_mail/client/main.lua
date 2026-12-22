-- Mail job (client): clerks, the cart with its parcels, carrying them, the way there.
local N = Citizen.InvokeNative
local round, ends, cart, parcels, hand, coming = nil, 0, nil, {}, nil, false
local clerks, blips, dest, shown = {}, {}, nil, nil

local function yes(v) return v == true or v == 1 end
local function tip(m) TriggerEvent('vorp:TipRight', m, 6000) end
local function load(model)
    local h = joaat(model)
    if not yes(IsModelValid(h)) then return nil end
    RequestModel(h, false)
    local till = GetGameTimer() + 8000
    while not yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function there(e) return e and e ~= 0 and yes(DoesEntityExist(e)) end
local function stop() return round and round.stop and Config.Offices[round.office].stops[round.stop] end

---------------------------------------------------------------------------
-- map
---------------------------------------------------------------------------
local function blip(at, name, sprite)
    local b = N(0x554D9D53F696D002, 1664425300, at.x, at.y, at.z)      -- _BLIP_ADD_FOR_COORDS
    SetBlipSprite(b, sprite, true)
    N(0x9CB1A1623062F402, b, name)                         -- _SET_BLIP_NAME
    return b
end
local function clearRoute()
    if dest then RemoveBlip(dest); dest = nil; SetGpsMultiRouteRender(false); ClearGpsMultiRoute() end
end
local function route(at, name)
    clearRoute()
    local p = GetEntityCoords(PlayerPedId())
    dest = blip(at, name, joaat('blip_mp_travelling_saleswoman'))
    StartGpsMultiRoute(6, true, true)
    AddPointToGpsMultiRoute(p.x, p.y, p.z, false)
    AddPointToGpsMultiRoute(at.x, at.y, at.z, false)
    SetGpsMultiRouteRender(true)
end

---------------------------------------------------------------------------
-- the cart and its parcels
---------------------------------------------------------------------------
local function gone(e) if there(e) then SetEntityAsMissionEntity(e, true, true); DeleteEntity(e) end end
local function clear()
    if hand then ClearPedTasks(PlayerPedId()) end
    gone(hand); hand = nil
    for _, e in ipairs(parcels) do gone(e) end
    parcels = {}
    if there(cart) then SetEntityAsMissionEntity(cart, true, true); DeleteVehicle(cart) end
    cart = nil
    clearRoute()
end
local function onCart(e, i) AttachEntityToEntity(e, cart, 0, 0.0, -1.8 + i / 2, 0.09, 0.0, 0.0, 0.0, false, false, false, false, 2, true, false, false) end
local function bringOut(office, count)
    coming = true
    local h, at = load(Config.Cart), office.cart
    if h then
        cart = CreateVehicle(h, at.x, at.y, at.z, at.w, true, true, false, false)
        SetModelAsNoLongerNeeded(h)
        if there(cart) then SetEntityAsMissionEntity(cart, true, true); SetVehicleOnGroundProperly(cart) else cart = nil end
    end
    local m = cart and load(Config.Parcel)
    for i = 1, m and count or 0 do
        local e = CreateObject(m, at.x, at.y, at.z, true, true, false, false, false)
        if there(e) then SetEntityAsMissionEntity(e, true, true); parcels[#parcels + 1] = e; onCart(e, i) end
    end
    if m then SetModelAsNoLongerNeeded(m) end
    coming = false
    if not round then clear() elseif not cart then tip('No cart was free: fetch the parcels at the counter.') end
end

local DICT = 'mech_carry_box'
local function pose(me)
    RequestAnimDict(DICT)
    local till = GetGameTimer() + 3000
    while not yes(HasAnimDictLoaded(DICT)) and GetGameTimer() < till do Wait(20) end
    if yes(HasAnimDictLoaded(DICT)) then TaskPlayAnim(me, DICT, 'idle', 8.0, 8.0, -1, 31, 0.0, false, 0, false, '', false) end
end
local function take(me)
    local e = table.remove(parcels)
    if not there(e) then
        local m, p = load(Config.Parcel), GetEntityCoords(me)
        e = m and CreateObject(m, p.x, p.y, p.z, true, true, false, false, false)
        if not there(e) then return tip('You could not get hold of the parcel. Try again.') end
        SetEntityAsMissionEntity(e, true, true)
    end
    SetCurrentPedWeapon(me, joaat('WEAPON_UNARMED'), true, 0, false, false)
    DetachEntity(e, true, true)
    pose(me)
    AttachEntityToEntity(e, me, GetEntityBoneIndexByName(me, 'SKEL_R_Finger12'), 0.2, -0.028, 0.001, 15.0, 175.0, 0.0, true, true, false, true, 1, true, false, false)
    hand = e
end
local function putBack(me)                                 -- riding or driving off with it: it goes back on the cart
    local e = hand
    hand = nil
    ClearPedSecondaryTask(me)
    if not there(e) then return end
    DetachEntity(e, true, true)
    if there(cart) then parcels[#parcels + 1] = e; onCart(e, #parcels) else gone(e) end
    tip('The parcel is back with the others.')
end

RegisterNetEvent('sb_mail:round', function(r)
    local was = round
    round = r
    if not r then return clear() end
    ends = GetGameTimer() + r.secs * 1000
    if hand and was and was.n ~= r.n then local e = hand; hand = nil; ClearPedTasks(PlayerPedId()); gone(e) end
    if not was then CreateThread(function() bringOut(Config.Offices[r.office], r.of) end) end
    local s = stop()
    if s then route(s.at, 'Parcel for ' .. s.name) else route(Config.Offices[r.office].at, 'Back to the post office') end
end)

---------------------------------------------------------------------------
-- clerks and map markers
---------------------------------------------------------------------------
CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    for i, o in ipairs(Config.Offices) do blips[i] = blip(o.at, 'Mail job: ' .. o.name, 1861010125) end
    while true do
        local p = GetEntityCoords(PlayerPedId())
        for i, o in ipairs(Config.Offices) do
            local d = #(p - o.at)
            if d < 60.0 and not there(clerks[i]) then
                local h = load(Config.Clerk)
                if h then
                    local e = CreatePed(h, o.clerk.x, o.clerk.y, o.clerk.z, o.clerk.w, false, false, false, false)
                    SetModelAsNoLongerNeeded(h)
                    if there(e) then
                        N(0x283978A15512B2FE, e, true)     -- _SET_RANDOM_OUTFIT_VARIATION: without it nobody sees them
                        SetEntityInvincible(e, true); SetBlockingOfNonTemporaryEvents(e, true)
                        Wait(500); FreezeEntityPosition(e, true)
                        clerks[i] = e
                    end
                end
            elseif d > 90.0 and clerks[i] then gone(clerks[i]); clerks[i] = nil end
        end
        Wait(1500)
    end
end)

---------------------------------------------------------------------------
-- the key
---------------------------------------------------------------------------
local function choice(me)                                  -- what Z does here -> text, action
    if yes(IsEntityDead(me)) or yes(IsPauseMenuActive()) or yes(IsNuiFocused()) then return end
    if yes(IsPedOnMount(me)) or yes(IsPedInAnyVehicle(me, true)) then return end
    local p, s = GetEntityCoords(me), stop()
    if not round then
        for i, o in ipairs(Config.Offices) do
            if #(p - o.at) < Config.Reach then return 'Deliver the mail', function() TriggerServerEvent('sb_mail:start', i) end end
        end
        return
    end
    if coming then return end
    local office = Config.Offices[round.office]
    if hand then
        if s and #(p - s.at) < Config.Reach then return 'Deliver the parcel to ' .. s.name, function() TriggerServerEvent('sb_mail:deliver') end end
        return
    end
    if #(p - office.at) < Config.Reach then
        if not s then return 'Hand in your round', function() TriggerServerEvent('sb_mail:finish', there(cart) and NetworkGetNetworkIdFromEntity(cart) or nil) end end
        if not there(cart) then return 'Take a parcel', function() take(me) end end
        return 'Give up this round', function() TriggerServerEvent('sb_mail:finish') end
    end
    if s and there(cart) and #(p - GetEntityCoords(cart)) < Config.Reach + 0.5 then return 'Take a parcel', function() take(me) end end
end

CreateThread(function()
    local text, act, look = nil, nil, 0
    while true do
        local me, t = PlayerPedId(), GetGameTimer()
        if t > look then
            look = t + 200
            text, act = choice(me)
            if hand and (yes(IsPedOnMount(me)) or yes(IsPedInAnyVehicle(me, true)) or yes(IsEntityDead(me))) then putBack(me)
            elseif hand and not yes(IsEntityPlayingAnim(me, DICT, 'idle', 3)) then pose(me) end
            local s = stop()
            local left = round and math.max(0, math.ceil((ends - t) / 60000)) or 0
            local key = (text or '') .. (round and ('%d:%s:%d'):format(round.n, tostring(hand ~= nil), left) or '')
            if key ~= shown then
                shown = key
                SendNUIMessage({ ask = text and ('<kbd>%s</kbd>%s'):format(Config.Keyname, text) or nil, box = round and {
                    title = s and ('Mail: parcel %d of %d'):format(round.n, round.of) or 'Mail: all delivered',
                    what = s and 'To ' .. s.name or 'Bring the cart back',
                    note = s and (hand and 'Carry it to the door.' or 'Take a parcel from the cart.') or 'Then hand in your round at the counter.',
                    more = left .. ' minutes left' } or nil })
            end
        end
        if act and yes(IsRawKeyPressed(Config.Key)) then
            local f = act
            act = nil
            f()
            Wait(900)
            look = 0
        else Wait(act and 0 or 150) end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    clear()
    for _, b in pairs(blips) do RemoveBlip(b) end
    for _, e in pairs(clerks) do gone(e) end
end)

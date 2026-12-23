-- Picture shows and the stage (client): the ticket man at each theatre, the film on the game's own screen,
-- and the cancan dancers on the Théâtre Râleur stage. Everything here is only on your own screen (nothing networked).
local N = Citizen.InvokeNative
local G = 0x47
local RT = 'bla_theater'                 -- the render target name the game's own theatre scripts use
local yes = function(v) return v == true or v == 1 end

local spots = {}                         -- [houseId] = { x, y, z, h } from the server (moved ticket men)
local sellers = {}                       -- [houseId] = ped
local mine = {}                          -- [houseId] = { till = game time, film = index }
local show = nil                         -- what is playing for you now
local shown = nil

local function load(model)
    local h = type(model) == 'string' and joaat(model) or model
    if not yes(IsModelValid(h)) then return nil end
    RequestModel(h)
    local till = GetGameTimer() + 8000
    while not yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function loadDict(d)
    if not yes(DoesAnimDictExist(d)) then return false end
    RequestAnimDict(d)
    local till = GetGameTimer() + 8000
    while not yes(HasAnimDictLoaded(d)) do if GetGameTimer() > till then return false end Wait(20) end
    return true
end
local function quietPed(p)
    N(0x283978A15512B2FE, p, true)        -- _SET_RANDOM_OUTFIT_VARIATION: dressed
    SetEntityInvincible(p, true)
    SetBlockingOfNonTemporaryEvents(p, true)
    SetPedCanRagdoll(p, false)
end
local function sellerSpot(h)
    local s = spots[h.id]
    if s then return vector3(s.x, s.y, s.z), s.h end
    return vector3(h.seller.x, h.seller.y, h.seller.z), h.seller.w
end
local function inHall(h, at)
    return #(at.xy - h.hall.xy) <= h.reach and math.abs(at.z - h.hall.z) < 5.0
end
local function haveTicket(id) return mine[id] and GetGameTimer() < mine[id].till end

-- doors and the Valentine tent: open for everyone (doors the door-lock script manages are left to it)
local function openUp()
    for _, h in ipairs(Config.Houses) do
        for _, d in ipairs(h.doors or {}) do
            if not yes(N(0xC153C43EA202C8C1, d)) then                        -- IS_DOOR_REGISTERED_WITH_SYSTEM
                N(0xD99229FE93B46286, d, true, true, false, 0, 0, false)      -- _ADD_DOOR_TO_SYSTEM_NEW
                N(0x6BAB9442830C7F53, d, 0)                                   -- DOOR_SYSTEM_SET_DOOR_STATE: unlocked
            end
        end
    end
    local tent = GetInteriorAtCoords(-348.94, 695.77, 117.53)
    if tent and tent ~= 0 then
        if yes(IsInteriorEntitySetActive(tent, 'val_magiclantern_intgroup_closed')) then DeactivateInteriorEntitySet(tent, 'val_magiclantern_intgroup_closed', true) end
        if not yes(IsInteriorEntitySetActive(tent, 'val_magiclantern_intgroup_open')) then ActivateInteriorEntitySet(tent, 'val_magiclantern_intgroup_open', 0) end
    end
end

-- ===== the film =====
local nudge, nudgeSize = {}, {}         -- this player's own screen tweaks (/screennudge)
local failedAt = {}                      -- [houseId] = game time to try the projector again
local function startFilm(h, film)
    -- the picture surface: the game's script makes this object itself (its own model, at this spot and turn)
    local m = load(h.screen)
    local proj
    if m then
        local sh = nudge[h.id] or h.shift or { 0.0, 0.0 }
        local r = math.rad(h.projector.w)
        proj = CreateObjectNoOffset(m, h.projector.x - math.sin(r) * sh[1], h.projector.y + math.cos(r) * sh[1], h.projector.z + sh[2], false, false, false, false)
        SetEntityRotation(proj, 0.0, 0.0, h.projector.w, 2, true)
        SetEntityVisible(proj, true)
        FreezeEntityPosition(proj, true)
        SetModelAsNoLongerNeeded(m)
    else print(('[sb_shows] the screen model %s would not load'):format(h.screen)) end
    if not yes(N(0x3EE32F7964C40FE6, RT)) then N(0x98AF2BB6F62BD588, RT, false) end   -- REGISTER_NAMED_RENDERTARGET
    N(0x2F506B8556242DDB, joaat(h.screen))                                            -- LINK_NAMED_RENDERTARGET to the screen model
    local till = GetGameTimer() + 3000
    while not yes(N(0x707032835FF09AE7, joaat(h.screen))) and GetGameTimer() < till do Wait(50) end
    if not yes(N(0x707032835FF09AE7, joaat(h.screen))) then
        print(('[sb_shows] the screen %s was not found at %s'):format(h.screen, h.id))
        if proj then DeleteObject(proj) end
        N(0x0E692EE61761361F, RT)
        TriggerEvent('vorp:TipRight', 'The projector will not start. Come back in a little while.', 4000)
        failedAt[h.id] = GetGameTimer() + 60000
        return nil
    end
    local rid = N(0xB6762A85EE29AA60, RT, Citizen.ResultAsInteger())                   -- GET_NAMED_RENDERTARGET_RENDER_ID
    N(0x593FAF7FC9401A56, -1)                                                         -- SET_TV_CHANNEL off
    N(0xDEC6B25F5DC8925B, 0, Config.Films[film].list, true)                           -- SET_TV_CHANNEL_PLAYLIST
    N(0x593FAF7FC9401A56, 0)                                                          -- SET_TV_CHANNEL 0
    if proj then N(0x40866A418EB8EFDE, proj) end                                      -- ATTACH_TV_AUDIO_TO_ENTITY: sound comes from the projector
    N(0x64437C98FCC5F291, false)                                                      -- SET_TV_AUDIO_FRONTEND
    print(('[sb_shows] film %s started at %s'):format(Config.Films[film].list, h.id))
    TriggerEvent('vorp:TipRight', 'Now showing: ' .. Config.Films[film].name, 5000)
    return { house = h, rid = rid, proj = proj }
end
local function stopFilm(s)
    N(0x593FAF7FC9401A56, -1)
    N(0x0E692EE61761361F, RT)                                                          -- RELEASE_NAMED_RENDERTARGET
    if s.proj and DoesEntityExist(s.proj) then DeleteObject(s.proj) end
end

-- ===== the stage =====
local function castAct(s, n)
    local act = Config.Acts[n]
    if not loadDict(act.dict) then print('[sb_shows] act not found: ' .. act.dict) return 0 end
    local st = s.house.stage
    local len = 0
    for i, c in ipairs(act.cast) do
        local p = s.peds[i]
        if not p or not DoesEntityExist(p) then
            local m = load(c[1])
            if m then
                p = CreatePed(m, st.x, st.y, st.z + 1.0, st.w, false, false, false, false)
                quietPed(p)
                SetModelAsNoLongerNeeded(m)
                s.peds[i] = p
            end
        end
        if p then
            TaskPlayAnimAdvanced(p, act.dict, c[2], st.x, st.y, st.z, 0.0, 0.0, st.w, 8.0, -8.0, -1, 0, 0.0, 0, 0, 0)
            len = math.max(len, (GetAnimDuration(act.dict, c[2]) or 0) * 1000)
        end
    end
    return len
end
local function startStage(h)
    local s = { house = h, peds = {}, act = 1 }
    local st = h.stage
    local c = GetClosestObjectOfType(st.x, st.y, st.z, 20.0, joaat(h.curtain), false, false, false)
    if c and c ~= 0 then SetEntityVisible(c, false); s.curtain = c end                 -- the curtain is raised (on your screen)
    for _, name in ipairs({ h.curtain, 'p_new_theater_curtain' }) do                    -- and the map's own curtain is hidden too
        N(0x069848B3FB3C4426, st.x, st.y, st.z, 15.0, joaat(name), true)                -- CREATE_MODEL_HIDE
    end
    print(('[sb_shows] curtain object found: %s'):format(tostring(c and c ~= 0)))
    if yes(N(0x1F1F957154EC51DF, 'Curtain_Open_Music', '3160317806_action')) then     -- LOAD_STREAM: the game's curtain music
        local id = N(0x0556C784FA056628, 'Curtain_Open_Music', '3160317806_action', Citizen.ResultAsInteger())
        if id and id ~= -1 then N(0x21442F412E8DE56B, 2548.749, -1305.2666, 50.01453, id); s.music = id end
    end
    local len = castAct(s, 1)
    s.next = GetGameTimer() + (len > 5000 and len or 90000)
    print(('[sb_shows] stage show started, %d dancers'):format(#s.peds))
    TriggerEvent('vorp:TipRight', 'The curtain rises: the cancan dancers!', 5000)
    return s
end
local function stopStage(s)
    for _, p in pairs(s.peds) do if DoesEntityExist(p) then DeletePed(p) end end
    if s.curtain and DoesEntityExist(s.curtain) then SetEntityVisible(s.curtain, true) end
    local st = s.house.stage
    for _, name in ipairs({ s.house.curtain, 'p_new_theater_curtain' }) do
        N(0x3F38A98576F6213A, st.x, st.y, st.z, 15.0, joaat(name), true)                -- REMOVE_MODEL_HIDE
    end
    if s.music then N(0xA4718A1419D18151, s.music) end
end

local function stopShow(usedUp)
    if not show then return end
    if show.house.kind == 'film' then stopFilm(show) else stopStage(show) end
    if usedUp then mine[show.house.id] = nil; TriggerServerEvent('sb_shows:used', show.house.id) end
    show = nil
end

-- ===== map markers: one at each theatre (the game's own theatre icon) =====
local blips = {}
CreateThread(function()
    for _, h in ipairs(Config.Houses) do
        local b = N(0x554D9D53F696D002, 1664425300, h.hall.x, h.hall.y, h.hall.z, Citizen.ResultAsInteger())   -- BlipAddForCoords
        SetBlipSprite(b, joaat('blip_ambient_theatre'), true)
        N(0x9CB1A1623062F402, b, h.name)                              -- the name on the map
        blips[#blips + 1] = b
    end
end)

-- ===== server messages =====
RegisterNetEvent('sb_shows:spots', function(t) spots = t or {}; for id, p in pairs(sellers) do if DoesEntityExist(p) then DeletePed(p) end sellers[id] = nil end end)
RegisterNetEvent('sb_shows:ticket', function(id, secs, film)
    mine[id] = { till = GetGameTimer() + (tonumber(secs) or 1800) * 1000, film = tonumber(film) or 1 }
end)

-- ===== ticket men =====
CreateThread(function()
    TriggerServerEvent('sb_shows:hello')
    openUp()
    local tries = {}
    while true do
        local at = GetEntityCoords(PlayerPedId())
        for _, h in ipairs(Config.Houses) do
            local pos, head = sellerSpot(h)
            local d = #(at - pos)
            local p = sellers[h.id]
            if d < 50.0 and not (p and DoesEntityExist(p)) and (tries[h.id] or 0) < GetGameTimer() then
                tries[h.id] = GetGameTimer() + 10000
                local m = load(h.sellerModel)
                if not m then print(('[sb_shows] ticket man model %s would not load, using a townsman'):format(h.sellerModel)) m = load('a_m_m_valtownfolk_01') or load('a_m_m_middlesdtownfolk_01') end
                if not m then print('[sb_shows] no ticket man model would load at ' .. h.id) end
                if m then
                    p = CreatePed(m, pos.x, pos.y, pos.z, head, false, false, false, false)
                    quietPed(p)
                    PlaceEntityOnGroundProperly(p, true)
                    FreezeEntityPosition(p, true)
                    SetModelAsNoLongerNeeded(m)
                    if loadDict('script_shows@magic_lantern@ig1_ticket_collector') then
                        TaskPlayAnim(p, 'script_shows@magic_lantern@ig1_ticket_collector', 'base_shopkeeper', 2.0, 2.0, -1, 1, 0.0, false, false, false, '', false)
                    end
                    sellers[h.id] = p
                    print(('[sb_shows] ticket man at %s: ped %s exists=%s at %.1f %.1f %.1f'):format(h.id, tostring(p), tostring(DoesEntityExist(p)), pos.x, pos.y, pos.z))
                end
            elseif d > 70.0 and p then
                if DoesEntityExist(p) then DeletePed(p) end
                sellers[h.id] = nil
            end
        end
        Wait(1500)
    end
end)

-- ===== buying, and the show while you are inside =====
CreateThread(function()
    local told = {}
    while true do
        local me = PlayerPedId()
        local at = GetEntityCoords(me)
        local ask, nearH = nil, nil
        for _, h in ipairs(Config.Houses) do
            local pos = sellerSpot(h)
            if #(at - pos) < 2.2 and not yes(IsPedOnMount(me)) then
                nearH = h
                ask = haveTicket(h.id) and ('You have a ticket for ' .. h.name .. '. Go on in.')
                    or ('<kbd>G</kbd>Buy a ticket: %s ($%.2f)'):format(h.name, h.price)
            end
            -- inside the hall
            if inHall(h, at) then
                if haveTicket(h.id) then
                    if not show and (failedAt[h.id] or 0) < GetGameTimer() then
                        show = h.kind == 'film' and startFilm(h, mine[h.id].film) or (h.kind == 'stage' and startStage(h) or nil)
                        if show then show.started = true end
                    end
                    told[h.id] = nil
                elseif not told[h.id] and not (show and show.house.id == h.id) then
                    told[h.id] = true
                    TriggerEvent('vorp:TipRight', ('Buy a ticket from the man at the door ($%.2f).'):format(h.price), 4000)
                end
            else
                told[h.id] = nil
                if show and show.house.id == h.id then stopShow(true) end       -- walked out: the ticket is used up
            end
        end
        if show and not haveTicket(show.house.id) then stopShow(true) end         -- ticket ran out
        if ask ~= shown then shown = ask; SendNUIMessage({ ask = ask }) end
        if nearH and not haveTicket(nearH.id) and yes(IsRawKeyPressed(G)) and not yes(IsNuiFocused()) then
            TriggerServerEvent('sb_shows:buy', nearH.id)
            Wait(1000)
        end
        Wait((nearH or show) and 0 or 500)
    end
end)

-- draw the film onto the screen, every frame; change the stage act when one ends
CreateThread(function()
    while true do
        local s = show
        if s and s.rid then
            local d = nudgeSize[s.house.id] or s.house.draw
            N(0xE550CDE128D56757, s.rid)                                               -- SET_TEXT_RENDER_ID: the theatre screen
            N(0x32DE2BFFDA43E62A)                                                      -- (as the game does before drawing)
            N(0xC0A145540254A840, d[1], d[2], d[3], d[4], 0.0, 255, 255, 255, 255)     -- DRAW_TV_CHANNEL
            Wait(0)
        elseif s and s.peds then
            if GetGameTimer() > s.next then
                s.act = s.act % #Config.Acts + 1
                local len = castAct(s, s.act)
                s.next = GetGameTimer() + (len > 5000 and len or 90000)
            end
            Wait(500)
        else
            Wait(500)
        end
    end
end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    stopShow(false)
    for _, b in ipairs(blips) do RemoveBlip(b) end
    for _, p in pairs(sellers) do if DoesEntityExist(p) then DeletePed(p) end end
end)

-- /screennudge up|down|forward|back|bigger|smaller : line the picture up on your own screen, then tell the admin the numbers
RegisterCommand('screennudge', function(_, args)
    local s = show
    if not (s and s.house.screen) then return TriggerEvent('vorp:TipRight', 'Stand in a picture show while a film plays, then try again.', 5000) end
    local h, what = s.house, (args[1] or ''):lower()
    local sh = nudge[h.id] or { (h.shift or {0.0,0.0})[1], (h.shift or {0.0,0.0})[2] }
    local d = nudgeSize[h.id] or { h.draw[1], h.draw[2], h.draw[3], h.draw[4] }
    if what == 'up' then sh[2] = sh[2] + 0.1 elseif what == 'down' then sh[2] = sh[2] - 0.1
    elseif what == 'forward' then sh[1] = sh[1] + 0.1 elseif what == 'back' then sh[1] = sh[1] - 0.1
    elseif what == 'bigger' then d[3] = math.min(d[3] + 0.05, 1.0); d[4] = math.min(d[4] + 0.05, 1.0)
    elseif what == 'smaller' then d[3] = math.max(d[3] - 0.05, 0.1); d[4] = math.max(d[4] - 0.05, 0.1)
    else return TriggerEvent('vorp:TipRight', 'Use: /screennudge up, down, forward, back, bigger or smaller', 5000) end
    nudge[h.id], nudgeSize[h.id] = sh, d
    if s.proj and DoesEntityExist(s.proj) then
        local r = math.rad(h.projector.w)
        SetEntityCoordsNoOffset(s.proj, h.projector.x - math.sin(r) * sh[1], h.projector.y + math.cos(r) * sh[1], h.projector.z + sh[2], false, false, false)
    end
    local msg = ('Screen %s: forward %.2f, up %.2f, size %.2f'):format(h.id, sh[1], sh[2], d[3])
    print('[sb_shows] ' .. msg); TriggerEvent('vorp:TipRight', msg, 5000)
end, false)

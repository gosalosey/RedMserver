-- Keeps bought parts on your guns. The game forgets them every time a gun is handed to the player again (login, waking up
-- after death, taking it from the satchel). Two steps:
--   1. once per equip the parts go on the PLAYER's gun, all together. Only once: the player visibly re-grips the gun for it.
--   2. the gun's own model is checked, and what it lacks goes straight onto the model, once per equip and only while the
--      gun is in its holster or on the back. NEVER on a gun in the hand: the game answers that by handing the gun over again
--      without the parts, over and over (seen with two pistols: the left one). It puts them on itself at the next holstering.
-- What stuck and what did not is written to the server log ("[gunparts]").
local Core = exports.vorp_core:GetCore()
local N = Citizen.InvokeNative
local saved, state, wasTwin = {}, {}, {}                   -- by weapon id
local function yes(v) return v == true or v == 1 end

local lines = 0
function PartsLog(text)                                    -- client.lua uses it too
    if lines >= 60 then return end
    lines = lines + 1
    TriggerServerEvent('vorp_weapons:partsLog', text)
end

function PartsChanged(id, list) if id then saved[id] = list or {}; state[id] = nil end end      -- client.lua tells us

local function load(model)
    if model == 0 or not yes(IsModelInCdimage(model)) then return end
    RequestModel(model, false)
    local till = GetGameTimer() + 3000
    while not yes(HasModelLoaded(model)) and GetGameTimer() < till do Wait(20) end
end
local function release(parts) for _, p in ipairs(parts) do if (p.model or 0) ~= 0 then SetModelAsNoLongerNeeded(p.model) end end end

local function modelOf(ped, left, hash)                    -- the gun itself: in that hand or holster, or on the back
    for _, at in ipairs(left and { 1, 3 } or { 0, 2, 9, 10, 4, 7 }) do
        local _, h = GetCurrentPedWeapon(ped, true, at, true)
        if h and (h & 0xFFFFFFFF) == (hash & 0xFFFFFFFF) then
            local e = GetCurrentPedWeaponEntityIndex(ped, at)
            if e and e ~= 0 and yes(DoesEntityExist(e)) then return e, at end
        end
    end
end
local function lacks(obj, parts)
    local t = {}
    for _, p in ipairs(parts) do if not yes(N(0x76A18844E743BF91, obj, p.name)) then t[#t + 1] = p end end   -- HAS_WEAPON_GOT_WEAPON_COMPONENT
    return t
end

local function fit(ped, w, twin, same)                     -- twin: two guns of the same model; same: with the same parts
    local hash, parts, now = joaat(w.name), saved[w.id], GetGameTimer()
    if not parts or #parts == 0 then return end
    if not yes(HasPedGotWeapon(ped, hash, 0, false)) then state[w.id] = nil return end
    if wasTwin[w.id] ~= twin then wasTwin[w.id] = twin; state[w.id] = nil end -- a second one was added or put away: both were handed out again
    local s = state[w.id]
    if not s then state[w.id] = { since = now, fixes = {} } return end
    if now - s.since < 1000 then return end                -- let the game finish handing it over first
    if not s.given then
        s.given = now
        local has = 0
        for _, p in ipairs(parts) do if yes(N(0xBBC67A6F965C688A, ped, p.name, hash)) then has = has + 1 end end
        if has < #parts and (not twin or (same and not w.used2)) then
            for _, p in ipairs(parts) do load(p.model or 0) end
            for _, p in ipairs(parts) do N(0x74C9090FDD1BB48E, ped, p.name, hash, true) end  -- _GIVE_WEAPON_COMPONENT_TO_ENTITY, in one go
            SetTimeout(5000, function() release(parts) end) -- the game may put them on a little later
        end
        return
    end
    if now - s.given < 1200 then return end
    local obj, at = modelOf(ped, w.used2, hash)
    if not obj then return end
    if s.obj ~= obj then
        s.obj, s.checked = obj, false
    end
    if s.checked == true then return end
    local miss = lacks(obj, parts)
    if s.checked == false then
        s.checked = true
        if #miss == 0 then
            if not s.told then s.told = true PartsLog(('%s #%s: all %d parts on (place %d)'):format(w.name, w.id, #parts, at)) end
            return
        end
        if at <= 1 then                                    -- in the hand: hands off
            if not s.hand then s.hand = true PartsLog(('%s #%s: lacks %d of %d in the hand (place %d), left alone'):format(w.name, w.id, #miss, #parts, at)) end
            return
        end
        if #s.fixes >= 1 then return end
        s.fixes[#s.fixes + 1] = now
        local onPed = 0
        for _, p in ipairs(parts) do if yes(N(0xBBC67A6F965C688A, ped, p.name, hash)) then onPed = onPed + 1 end end
        for _, p in ipairs(miss) do load(p.model or 0) end
        for _, p in ipairs(miss) do N(0x74C9090FDD1BB48E, obj, p.name, -1, true) end
        SetTimeout(5000, function() release(miss) end)
        SetTimeout(700, function()
            local there = yes(DoesEntityExist(obj))
            PartsLog(('%s #%s: model lacked %d of %d (place %d, player has %d), after adding %s'):format(w.name, w.id, #miss, #parts, at, onPed,
                there and ('lacks %d'):format(#lacks(obj, parts)) or 'the model was replaced'))
        end)
    end
end

local function alike(a, b)
    if not a or not b or #a ~= #b then return false end
    local t = {}
    for _, p in ipairs(a) do t[p.name] = true end
    for _, p in ipairs(b) do if not t[p.name] then return false end end
    return true
end

CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    local list, look = {}, 0
    while true do
        Wait(250)
        local ped = PlayerPedId()
        if yes(IsEntityDead(ped)) then
            state = {}                                     -- the guns are handed out again after waking up
        else
            if GetGameTimer() >= look then
                look = GetGameTimer() + 1000
                local ok, got = pcall(function() return exports.vorp_inventory:equippedWeapons() end)
                list = ok and type(got) == 'table' and got or {}
                local worn, ask = {}, {}
                for _, w in ipairs(list) do
                    worn[w.id] = true
                    if not saved[w.id] then ask[#ask + 1] = w.id end
                end
                for id in pairs(state) do if not worn[id] then state[id] = nil end end     -- put away: start over next time
                for id in pairs(saved) do if not worn[id] then saved[id] = nil end end
                if #ask > 0 then
                    local back = Core.Callback.TriggerAwait('vorp_weapons:partsOf', ask)
                    if type(back) == 'table' then for _, r in ipairs(back) do if not saved[r.id] then saved[r.id] = r.comps end end end
                end
            end
            for _, w in ipairs(list) do
                local other
                for _, o in ipairs(list) do if o.id ~= w.id and o.name == w.name then other = o end end
                fit(ped, w, other ~= nil, other and alike(saved[w.id], saved[other.id]))
            end
        end
    end
end)

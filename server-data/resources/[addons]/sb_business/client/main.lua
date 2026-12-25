-- sb_business (client): the deed clerks at the banks (G), the business book near your own business (U), offers, and the screens.
local clerks, peds = {}, {}
local mine, onDuty = {}, nil
local openCounters = {}                  -- owner counters being worked right now (anyone can shop)
local uiOpen = false
local function Yes(v) return v == true or v == 1 end
local VK_G, VK_U = 0x47, Config.BookKey

local hintShown
local function hint(key, text)
    local k = (key or '') .. (text or '')
    if k == hintShown then return end
    hintShown = k
    SendNUIMessage({ action = 'hint', key = key, text = text })
end
local function focus(on) uiOpen = on SetNuiFocus(on, on) end

---------------------------------------------------------------------------
-- the deed clerks
---------------------------------------------------------------------------
local function loadModel(name)
    local h = joaat(name)
    if not Yes(IsModelValid(h)) then return nil end
    RequestModel(h)
    local till = GetGameTimer() + 5000
    while not Yes(HasModelLoaded(h)) do if GetGameTimer() > till then return nil end Wait(20) end
    return h
end
local function dropPed(k) if peds[k] and DoesEntityExist(peds[k]) then DeletePed(peds[k]) end peds[k] = nil end
local function spawnClerk(c)
    local h = loadModel(Config.Clerk.model)
    if not h then return end
    local p = CreatePed(h, c.x, c.y, c.z, c.h, false, false, false, false)
    if not p or p == 0 then return end
    Citizen.InvokeNative(0x283978A15512B2FE, p, true)            -- SetRandomOutfitVariation
    SetEntityInvincible(p, true)
    FreezeEntityPosition(p, true)
    SetBlockingOfNonTemporaryEvents(p, true)
    SetPedCanRagdoll(p, false)
    SetModelAsNoLongerNeeded(h)
    peds[c.key] = p
end
RegisterNetEvent('sb_business:clerks', function(list)
    for k in pairs(peds) do dropPed(k) end
    clerks = list
end)
RegisterNetEvent('sb_business:mine', function(list, dutyId) mine, onDuty = list or {}, dutyId end)
RegisterNetEvent('sb_business:open', function(list) openCounters = list or {} end)
CreateThread(function()
    Wait(4000)
    TriggerServerEvent('sb_business:clerksPlease')
    TriggerServerEvent('sb_business:hello')
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for _, c in ipairs(clerks) do
            local d = #(me - vector3(c.x, c.y, c.z))
            if d < 60.0 and not peds[c.key] then spawnClerk(c)
            elseif d > 80.0 and peds[c.key] then dropPed(c.key) end
        end
        Wait(1500)
    end
end)
---------------------------------------------------------------------------
-- what is near: a clerk (G: deed office) or your own business (U: business book)
---------------------------------------------------------------------------
CreateThread(function()
    while true do
        local ped = PlayerPedId()
        local me = GetEntityCoords(ped)
        local wait = 500
        if uiOpen or Yes(IsPedOnMount(ped)) or Yes(IsPedInAnyVehicle(ped, false)) or Yes(IsEntityDead(ped)) then hint()
        else
            local clerk
            for _, c in ipairs(clerks) do if #(me - vector3(c.x, c.y, c.z)) < Config.Clerk.reach then clerk = c break end end
            local b
            if not clerk then for _, m in ipairs(mine) do if #(me - vector3(m.x, m.y, m.z)) < Config.Reach then b = m break end end end
            local shop
            if not clerk and not b then for _, o in ipairs(openCounters) do if #(me - vector3(o.x, o.y, o.z)) < Config.Reach then shop = o break end end end
            if clerk then
                hint('G', 'Deed office: buy or sell a business')
                wait = 0
                if Yes(IsRawKeyPressed(VK_G)) then TriggerServerEvent('sb_business:deedOpen') Wait(400) end
            elseif b then
                hint('U', 'Business book: ' .. b.label .. (onDuty == b.id and ' (on duty)' or ''))
                wait = 0
                if Yes(IsRawKeyPressed(VK_U)) then TriggerServerEvent('sb_business:bookOpen', b.id) Wait(400) end
            elseif shop then
                hint('U', shop.label .. ': the owner\'s counter')
                wait = 0
                if Yes(IsRawKeyPressed(VK_U)) then TriggerServerEvent('sb_business:counterOpen', shop.id) Wait(400) end
            else hint() end
        end
        Wait(wait)
    end
end)

---------------------------------------------------------------------------
-- screens
---------------------------------------------------------------------------
RegisterNetEvent('sb_business:deed', function(v) focus(true) SendNUIMessage({ action = 'deed', v = v }) end)
RegisterNetEvent('sb_business:book', function(v) focus(true) SendNUIMessage({ action = 'book', v = v }) end)
RegisterNetEvent('sb_business:historyRows', function(id, rows) SendNUIMessage({ action = 'history', id = id, rows = rows }) end)
RegisterNetEvent('sb_business:closeBook', function() focus(false) SendNUIMessage({ action = 'close' }) end)
RegisterNetEvent('sb_business:counter', function(v) focus(true) SendNUIMessage({ action = 'counter', v = v }) end)
RegisterNetEvent('sb_business:itemResults', function(id, list) SendNUIMessage({ action = 'items', id = id, list = list }) end)
RegisterNetEvent('sb_business:offer', function(o) focus(true) SendNUIMessage({ action = 'offer', o = o }) end)

-- people standing close, for hiring or selling to (the server checks the distance again)
local function nearby()
    local out, me = {}, GetEntityCoords(PlayerPedId())
    for _, pl in ipairs(GetActivePlayers()) do
        if pl ~= PlayerId() then
            local p = GetPlayerPed(pl)
            if p ~= 0 and #(GetEntityCoords(p) - me) < 5.0 then out[#out + 1] = { id = GetPlayerServerId(pl), name = GetPlayerName(pl) } end
        end
    end
    return out
end

RegisterNUICallback('close', function(_, cb) focus(false) cb('ok') end)
RegisterNUICallback('deedBuy', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_business:deedBuy', d.id) end cb('ok') end)
RegisterNUICallback('deedSell', function(_, cb) TriggerServerEvent('sb_business:deedSell') cb('ok') end)
RegisterNUICallback('act', function(d, cb)
    if type(d) == 'table' and type(d.id) == 'string' and type(d.action) == 'string' then TriggerServerEvent('sb_business:act', d.id, d.action, d.a1, d.a2, d.a3) end
    cb('ok')
end)
RegisterNUICallback('history', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_business:history', d.id) end cb('ok') end)
RegisterNUICallback('stock', function(d, cb)
    if type(d) == 'table' and type(d.id) == 'string' and type(d.action) == 'string' and type(d.item) == 'string' then TriggerServerEvent('sb_business:stock', d.id, d.action, d.item, d.a1, d.a2) end
    cb('ok')
end)
RegisterNUICallback('itemSearch', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' and type(d.q) == 'string' then TriggerServerEvent('sb_business:itemSearch', d.id, d.q) end cb('ok') end)
RegisterNUICallback('counterBuy', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_business:counterBuy', d.id, d.item, d.n, d.price) end cb('ok') end)
RegisterNUICallback('counterSell', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_business:counterSell', d.id, d.item, d.n, d.price) end cb('ok') end)
RegisterNUICallback('counterPeek', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' then TriggerServerEvent('sb_business:counterOpen', d.id) end cb('ok') end)
RegisterNUICallback('order', function(d, cb) if type(d) == 'table' and type(d.id) == 'string' and type(d.item) == 'string' then TriggerServerEvent('sb_business:order', d.id, d.item, d.n) end cb('ok') end)
RegisterNUICallback('nearby', function(_, cb) cb(nearby()) end)
RegisterNUICallback('answer', function(d, cb) focus(false) TriggerServerEvent('sb_business:answer', type(d) == 'table' and d.yes == true) cb('ok') end)

AddEventHandler('onResourceStop', function(r)
    if r ~= GetCurrentResourceName() then return end
    for k in pairs(peds) do dropPed(k) end
    if uiOpen then SetNuiFocus(false, false) end
end)

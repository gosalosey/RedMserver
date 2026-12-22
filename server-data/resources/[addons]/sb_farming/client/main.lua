-- Farming (client): shows the plants, G at a plant tends it (water or harvest), seeds and jugs are used from the satchel.
local plants, objs, nearId, busy = {}, {}, nil, false
local G = 0x47
local function Yes(v) return v == true or v == 1 end
local function v3(p) return vector3(p.x, p.y, p.z) end
local askShown
local function ask(key, text)                                -- the prompt box, sent only when it changes
    local k = (key or '') .. '|' .. (text or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text })
end

local function modelOf(p) local c = Config.Crops[p.seed] return c and (p.ripe and c.ripe or c.young) end
local function drop(id) local o = objs[id] objs[id] = nil if o and DoesEntityExist(o.e) then DeleteObject(o.e) end end
local function show(id)
    local p = plants[id]
    local m = p and modelOf(p)
    if not m then return end
    if objs[id] and objs[id].m == m then return end
    drop(id)
    local h = joaat(m)
    if not IsModelValid(h) then return end
    RequestModel(h)
    local till = GetGameTimer() + 3000
    while not HasModelLoaded(h) do if GetGameTimer() > till then return end Wait(10) end
    if not plants[id] or objs[id] then return end
    local o = CreateObjectNoOffset(h, p.x, p.y, p.z, false, false, false, false)
    if not o or o == 0 then return end
    SetEntityHeading(o, (id * 47) % 360 + 0.0)
    FreezeEntityPosition(o, true)
    SetEntityCollision(o, false, false)
    SetModelAsNoLongerNeeded(h)
    objs[id] = { e = o, m = m }
end

RegisterNetEvent('sb_farming:all', function(list)
    local seen = {}
    for _, p in ipairs(list) do plants[p.id] = p seen[p.id] = true end
    for id in pairs(plants) do if not seen[id] then plants[id] = nil drop(id) end end
end)
RegisterNetEvent('sb_farming:one', function(p) plants[p.id] = p end)
RegisterNetEvent('sb_farming:gone', function(id) plants[id] = nil drop(id) end)
CreateThread(function() Wait(5000) TriggerServerEvent('sb_farming:hello') end)

local function kneel(secs)                                 -- a moment of work at the plant
    local me = PlayerPedId()
    TaskStartScenarioInPlaceHash(me, joaat('WORLD_HUMAN_FARMER_WEEDING'), -1, true, 0, GetEntityHeading(me), false)
    Wait(secs * 1000)
    ClearPedTasks(me)
    local t = GetGameTimer() + 3000
    while Yes(IsPedUsingAnyScenario(me)) and GetGameTimer() < t do Wait(100) end
end
RegisterNetEvent('sb_farming:plantHere', function(seed)
    if busy then return end
    local me = PlayerPedId()
    if Yes(IsPedOnMount(me)) or Yes(IsPedInAnyVehicle(me, false)) then return TriggerEvent('vorp:TipRight', 'Get down to plant.', 3000) end
    busy = true
    kneel(4)
    TriggerServerEvent('sb_farming:plant', seed)
    busy = false
end)
RegisterNetEvent('sb_farming:fillHere', function()
    if not Yes(IsEntityInWater(PlayerPedId())) then return TriggerEvent('vorp:TipRight', 'Stand in a river or lake to fill the jug.', 4000) end
    TriggerServerEvent('sb_farming:fill')
end)

CreateThread(function()                                    -- stream plants in and out
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for id, p in pairs(plants) do
            local d = #(me - v3(p))
            if d < Config.Stream then show(id) elseif objs[id] and d > Config.Stream + 15 then drop(id) end
        end
        for id in pairs(objs) do if not plants[id] then drop(id) end end
        Wait(1500)
    end
end)

CreateThread(function()                                    -- the plant you stand at: G to tend
    while true do
        local me = PlayerPedId()
        local at, best, far = GetEntityCoords(me), nil, Config.TendReach
        for id, p in pairs(plants) do
            local d = #(at - v3(p) - vector3(0, 0, 1.0))
            if d < far then best, far = id, d end
        end
        nearId = best
        if best and not busy and not Yes(IsPedOnMount(me)) then
            local p, c = plants[best], Config.Crops[plants[best].seed]
            if p.ripe then ask('G', 'Harvest ' .. c.label)
            elseif p.wet then ask(nil, ('%s: %d%% grown, watered'):format(c.label, p.pct))
            else ask('G', ('Water the %s (%d%% grown, dry)'):format(c.label, p.pct)) end
            if not p.wet or p.ripe then
                if Yes(IsRawKeyPressed(G)) then
                    busy = true
                    if p.ripe then kneel(3) end
                    TriggerServerEvent('sb_farming:tend', best)
                    Wait(800)
                    busy = false
                end
            end
            Wait(0)
        else ask() Wait(300) end
    end
end)

AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then for id in pairs(objs) do drop(id) end end end)

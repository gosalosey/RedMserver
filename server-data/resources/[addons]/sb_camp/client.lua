-- Tents and bedrolls (client): finds level ground, puts the thing there, rest and pack up.
local N, INT = Citizen.InvokeNative, Citizen.ResultAsInteger()
local G, Z = 0x47, 0x5A
local camp, resting, spot, shown = nil, false, nil, nil
local function yes(v) return v == true or v == 1 end
local function tip(m) TriggerEvent('vorp:TipRight', m, 5000) end
local function load(list)
    for _, m in ipairs(list) do
        local h = joaat(m)
        if yes(IsModelValid(h)) then
            RequestModel(h, false)
            local till = GetGameTimer() + 5000
            while not yes(HasModelLoaded(h)) and GetGameTimer() < till do Wait(20) end
            if yes(HasModelLoaded(h)) then return h end
        end
    end
end
local function ground(x, y, z) local hit, g = GetGroundZFor_3dCoord(x, y, z + 1.2, false); return yes(hit) and g or nil end

RegisterNetEvent('sb_camp:try', function(item)
    local t, me = Config.Things[item], PlayerPedId()
    if not t or camp then return end
    if yes(IsPedOnMount(me)) or yes(IsPedInAnyVehicle(me, true)) or yes(IsEntityInWater(me)) or GetInteriorFromEntity(me) ~= 0 then
        return tip(('You cannot put the %s down here.'):format(t.label))
    end
    local p, h = GetEntityCoords(me), GetEntityHeading(me)
    local at = GetOffsetFromEntityInWorldCoords(me, 0.0, t.ahead, 0.0)
    local mid = ground(at.x, at.y, p.z)
    if not mid then return tip('There is no room for it here.') end
    local low, high = mid, mid
    for _, o in ipairs({ { .8, 0 }, { -.8, 0 }, { 0, .8 }, { 0, -.8 } }) do
        local g = ground(at.x + o[1], at.y + o[2], p.z) or mid + 99.0
        low, high = math.min(low, g), math.max(high, g)
    end
    if high - low > 0.7 or math.abs(mid - (p.z - 1.0)) > 1.2 then return tip('The ground is too steep here.') end
    spot = { x = at.x, y = at.y, z = mid, h = h }
    TriggerServerEvent('sb_camp:place')
end)

RegisterNetEvent('sb_camp:placed', function(item)
    local t, s = Config.Things[item], spot
    if not s then return TriggerServerEvent('sb_camp:pack') end
    local mine = { item = item, at = vector3(s.x, s.y, s.z), h = s.h, props = {} }
    camp = mine
    local lists = { t.models }
    if t.bed then lists[2] = { t.bed } end
    for _, list in ipairs(lists) do
        local m = load(list)
        local o = m and CreateObject(m, s.x, s.y, s.z, true, true, false, false, false)
        if o and o ~= 0 and yes(DoesEntityExist(o)) then
            SetEntityHeading(o, s.h); PlaceObjectOnGroundProperly(o, true); FreezeEntityPosition(o, true); SetEntityAsMissionEntity(o, true, true)
            mine.props[#mine.props + 1] = o
            SetModelAsNoLongerNeeded(m)
        end
    end
    if #mine.props == 0 then tip('That could not be put down here.') return TriggerServerEvent('sb_camp:pack') end
    Wait(500)
    local nets = {}
    for _, o in ipairs(mine.props) do if yes(DoesEntityExist(o)) then nets[#nets + 1] = NetworkGetNetworkIdFromEntity(o) end end
    if camp == mine then TriggerServerEvent('sb_camp:props', nets) end
end)
local function away()
    for _, o in ipairs(camp and camp.props or {}) do if yes(DoesEntityExist(o)) then SetEntityAsMissionEntity(o, true, true); DeleteEntity(o) end end
    camp = nil
end
local function up(me) resting = false; ClearPedTasks(me) end
RegisterNetEvent('sb_camp:packed', function() if resting then up(PlayerPedId()) end; away() end)

local MOVE = { 0x8FD015D8, 0xD27782E3, 0x7065027D, 0xB4E465B5 }      -- W S A D
local function moved() for _, k in ipairs(MOVE) do if yes(IsControlPressed(0, k)) then return true end end return false end
local function rest(me)
    resting = true
    local t = Config.Things[camp.item]
    TaskStartScenarioAtPosition(me, joaat('WORLD_HUMAN_SLEEP_GROUND_PILLOW'), camp.at.x, camp.at.y, camp.at.z, camp.h, -1, false, true)
    tip('Resting: you slowly heal. Move to get up.')
    Wait(1500)
    local next = GetGameTimer() + Config.Every * 1000
    while resting and camp and not moved() and not yes(IsEntityDead(me)) do
        if GetGameTimer() > next then
            next = GetGameTimer() + Config.Every * 1000
            for core = 0, 1 do                             -- 0 = health, 1 = stamina
                local v = N(0x36731AC041289BB1, me, core, INT)                                        -- _GET_ATTRIBUTE_CORE_VALUE
                if type(v) == 'number' then N(0xC6258F41D86676E0, me, core, math.min(100, v + t.heal)) end      -- _SET_ATTRIBUTE_CORE_VALUE
            end
            SetEntityHealth(me, math.min(GetEntityMaxHealth(me, false), GetEntityHealth(me) + t.heal), 0)
        end
        Wait(0)
    end
    if resting then up(me) end
end

CreateThread(function()
    while true do
        local ask, me = nil, PlayerPedId()
        if camp then
            local d = #(GetEntityCoords(me) - camp.at)
            if d > Config.Far then TriggerServerEvent('sb_camp:pack'); Wait(2000)
            elseif d < Config.Reach and not resting and not yes(IsEntityDead(me)) and not yes(IsNuiFocused()) and not yes(IsPedOnMount(me)) then
                ask = '<kbd>G</kbd>Lie down &nbsp; <kbd>Z</kbd>Pack up'
            end
        end
        if ask ~= shown then shown = ask; SendNUIMessage({ ask = ask }) end
        if ask and yes(IsRawKeyPressed(G)) then CreateThread(function() rest(me) end); Wait(800)
        elseif ask and yes(IsRawKeyPressed(Z)) then TriggerServerEvent('sb_camp:pack'); Wait(800)
        else Wait(ask and 0 or 300) end
    end
end)

-- a camp left standing by a crash, a restart or another character is handed back
local function hello() if resting then up(PlayerPedId()) end; away(); TriggerServerEvent('sb_camp:pack') end
RegisterNetEvent('vorp:SelectedCharacter', function() Wait(8000) hello() end)
CreateThread(function() Wait(5000) hello() end)
AddEventHandler('onResourceStop', function(r) if r == GetCurrentResourceName() then if resting then up(PlayerPedId()) end away() end end)

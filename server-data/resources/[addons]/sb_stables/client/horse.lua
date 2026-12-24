-- Your horse and wagon out in the world (client). The server says which one, and keeps the books.
local K = Config.Keys
local N = Citizen.InvokeNative
local INT = Citizen.ResultAsInteger()
local rides = {}                        -- horse / wagon -> { ped, data }
local following, prompts, calling = false, nil, 0
Horse = {}                              -- shared with shop.lua

function Horse.tip(msg) TriggerEvent('vorp:TipRight', msg, 4000) end
function Horse.load(model)
    local hash = joaat(model)
    if not IsModelValid(hash) then print('[sb_stables] this game does not know the model ' .. tostring(model)); return nil end
    RequestModel(hash, false)
    local till = GetGameTimer() + 10000
    while not HasModelLoaded(hash) do if GetGameTimer() > till then return nil end Wait(10) end
    return hash
end
local function update(ped) N(0xCC8CA3E88256E58F, ped, false, true, true, true, false) end                        -- _UPDATE_PED_VARIATION
function Horse.wear(ped, hash) N(0xD3A7B003ED343FD9, ped, hash, true, true, true); update(ped) end               -- _APPLY_SHOP_ITEM_TO_PED
function Horse.takeOff(ped, hash) N(0x0D7FFA1B2F69ED82, ped, hash, 0, false); update(ped) end                    -- _REMOVE_SHOP_ITEM_FROM_PED
function Horse.dress(ped, gender, gear)
    N(0x283978A15512B2FE, ped, true)                                                                             -- _SET_RANDOM_OUTFIT_VARIATION: gives it its coat
    N(0x5653AB26C82938CF, ped, 41611, gender == 'mare' and 1.0 or 0.0)                                           -- _SET_CHAR_EXPRESSION
    for _, hash in pairs(gear or {}) do N(0xD3A7B003ED343FD9, ped, hash, true, true, true) end
    update(ped)
end
function Horse.out(kind) local r = rides[kind or 'horse']; return r and DoesEntityExist(r.ped) and r.ped or nil, r and r.data end

local function core(ped, i) return N(0x36731AC041289BB1, ped, i, INT) or 0 end                                   -- _GET_ATTRIBUTE_CORE_VALUE
local function setCore(ped, i, v) N(0xC6258F41D86676E0, ped, i, math.floor(math.max(0, math.min(100, v)))) end   -- _SET_ATTRIBUTE_CORE_VALUE

-- what the bond does for the horse
local RANKS = { health = 0, stamina = 1, handling = 4, speed = 5, accel = 6 }
local function applyBond(ped, data)
    local p, hash = Rules.perks(data.level), joaat(data.model)
    local points = N(0x94A7F191DB49A44D, hash, 7, p.native, INT) or 0                                            -- GET_DEFAULT_ATTRIBUTE_POINTS_NEEDED_FOR_RANK
    if points > 0 or p.native == 1 then N(0x09A59688C26D88DF, ped, 7, points) end                                -- SET_ATTRIBUTE_POINTS (bonding)
    N(0xA69899995997A63B, ped, p.native)                                                                         -- _SET_MOUNT_BONDING_LEVEL
    for k, attr in pairs(RANKS) do if p[k] > 0 then N(0x920F9488BD115EFB, ped, attr, p[k]) end end               -- SET_ATTRIBUTE_BONUS_RANK
    N(0x1913FE4CBF41C463, ped, 113, p.calm == true)                                                              -- SET_PED_CONFIG_FLAG: no shocking events
    N(0x1913FE4CBF41C463, ped, 312, p.calm == true)                                                              -- does not bolt from gunshots
end

local FLAGS = { [6] = true, [136] = false, [208] = true, [209] = true, [211] = true, [277] = true, [297] = true, [300] = false, [301] = false, [319] = true,
    [400] = true, [412] = false, [419] = false, [438] = false, [439] = false, [440] = false, [561] = true }      -- as vorp_stables set them
local function makeMine(ped, data)
    local me, player = PlayerPedId(), PlayerId()
    N(0xADB3F206518799E8, ped, joaat('PLAYER'))                                                                  -- relationship
    N(0xD2CB0FB0FDCB473D, player, ped)                                                                           -- _SET_PED_AS_SADDLE_HORSE_FOR_PLAYER
    N(0x931B241409216C1F, me, ped, false)                                                                        -- SET_PED_OWNS_ANIMAL
    N(0xB8B6430EAD2D2437, ped, joaat('PLAYER_HORSE'))                                                            -- personality
    N(0xE6D4E435B56D5BD0, player, ped)                                                                           -- _SET_PLAYER_OWNS_MOUNT: saddlebags prompt
    N(0xDF93973251FB2CA5, player, true)                                                                          -- _SET_PLAYER_MOUNT_STATE_ACTIVE
    N(0xAEB97D84CDF3C00B, ped, false)                                                                            -- not wild
    for flag, v in pairs(FLAGS) do N(0x1913FE4CBF41C463, ped, flag, v) end
    for _, p in ipairs({ 49, 50 }) do N(0xA3DB37EDF9A74635, player, ped, p, 1, true) end                         -- hide the game's own brush and feed prompts: ours do that
    setCore(ped, 0, data.health); setCore(ped, 1, data.stamina)
    applyBond(ped, data)
end

local function forget(kind)
    local r = rides[kind]
    rides[kind] = nil
    if kind == 'horse' then
        following = false
        if prompts then for _, p in pairs(prompts.list) do UiPromptDelete(p) end prompts = nil end
    end
    if r and r.ped and DoesEntityExist(r.ped) then
        if kind == 'wagon' then DeleteVehicle(r.ped) else DeletePed(r.ped) end
    end
end
local function sendCores()
    local ped = Horse.out('horse')
    if ped and not IsEntityDead(ped) then TriggerServerEvent('sb_stables:cores', core(ped, 0), core(ped, 1)) end
end
local function come(ped) ClearPedTasks(ped, true, true); N(0x6A071245EB0D1882, ped, PlayerPedId(), -1, 3.0, 5.0, 0.0, 0) end       -- TASK_GO_TO_ENTITY

RegisterNetEvent('sb_stables:spawn', function(data)
    forget(data.kind)
    local hash = Horse.load(data.model)
    if not hash then TriggerServerEvent('sb_stables:home', data.kind); return Horse.tip(data.name .. ' could not be brought here.') end
    local me = PlayerPedId()
    local at = GetOffsetFromEntityInWorldCoords(me, 0.0, -10.0, 0.0)
    local _, road = GetClosestRoad(at.x, at.y, at.z, 0.0, 25, true)
    if road and #(road - GetEntityCoords(me)) < 50.0 then at = road end
    local ped
    if data.kind == 'wagon' then ped = CreateVehicle(hash, at.x, at.y, at.z, GetEntityHeading(me), true, true, false, true)
    else ped = CreatePed(hash, at.x, at.y, at.z, GetEntityHeading(me), true, true, false, false) end
    local till = GetGameTimer() + 4000
    while not DoesEntityExist(ped) and GetGameTimer() < till do Wait(0) end
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(ped) then TriggerServerEvent('sb_stables:home', data.kind); return Horse.tip(data.name .. ' could not be brought here.') end
    N(0x9587913B9E772D29, ped, true)                                                                             -- PLACE_ENTITY_ON_GROUND_PROPERLY
    SetEntityAsMissionEntity(ped, true, true)
    rides[data.kind] = { ped = ped, data = data }
    local blip = N(0x23F74C2FDA6E7C61, -1230993421, ped)                                                         -- BLIP_ADD_FOR_ENTITY
    N(0x9CB1A1623062F402, blip, data.name)
    if data.kind == 'horse' then
        Horse.dress(ped, data.gender, data.gear)
        N(0x4A48B6E03BABB4AC, ped, data.name)                                                                    -- name on the prompt
        makeMine(ped, data)
        come(ped)
    else Horse.tip(data.name .. ' is waiting on the road nearby. U opens it, J next to it sends it back.') end
    till = GetGameTimer() + 4000
    while DoesEntityExist(ped) and not NetworkGetEntityIsNetworked(ped) and GetGameTimer() < till do Wait(50) end
    if DoesEntityExist(ped) then TriggerServerEvent('sb_stables:spawned', data.id, NetworkGetNetworkIdFromEntity(ped)) end
end)
RegisterNetEvent('sb_stables:gone', function(kind, id) local r = rides[kind]; if r and r.data.id == id then forget(kind) end end)
RegisterNetEvent('sb_stables:gear', function(id, gear)
    local ped, data = Horse.out('horse')
    if not ped or data.id ~= id then return end
    for cat, hash in pairs(data.gear) do if gear[cat] ~= hash then Horse.takeOff(ped, hash) end end
    for cat, hash in pairs(gear) do if data.gear[cat] ~= hash then Horse.wear(ped, hash) end end
    data.gear = gear
end)
RegisterNetEvent('sb_stables:bond', function(data, up, xp)
    local ped, mine = Horse.out('horse')
    if ped and mine.id == data.id then
        mine.level, mine.xp = data.level, data.xp
        if up then applyBond(ped, data) end
    end
    local l = Config.Levels[data.level]
    SendNUIMessage({ action = 'bond', up = up, xp = xp, name = data.name, level = data.level, title = l.name, perk = l.perk, into = data.into, need = data.need })
end)
RegisterNetEvent('sb_stables:showCard', function(data)
    local ped = Horse.out('horse')
    if ped then data.health, data.stamina = core(ped, 0), core(ped, 1) end
    local l, nxt = Config.Levels[data.level], Config.Levels[data.level + 1]
    data.title, data.next = l.name, nxt and { level = data.level + 1, perk = nxt.perk } or nil
    SendNUIMessage({ action = 'card', horse = data })
end)

---------------------------------------------------------------------------
-- brushing and feeding
---------------------------------------------------------------------------
local function clean(ped)
    N(0x6585D955A68452A5, ped)                                                                                   -- CLEAR_PED_ENV_DIRT
    N(0x8FE22675A5A45817, ped)                                                                                   -- CLEAR_PED_BLOOD_DAMAGE
end
-- from the saddle: the game's own clips for a rider, on the upper body so you stay seated
local MOUNTED = {
    brush = { dict = 'mech_animal_interaction@horse@mounted@brushing', rider = 'idle_a', horse = 'brushing_horse', prop = 'p_brushHorse02x', flag = 49 },
    feed  = { dict = 'mech_animal_interaction@horse@mounted@feeding', rider = 'feeding_player', horse = 'feeding_horse', prop = 's_horsnack_haycube01x', flag = 48 },
}
local caring = 0
function Horse.careMounted(ped, what, health, stamina)
    local me, a = PlayerPedId(), MOUNTED[what]
    caring = GetGameTimer() + 5500
    RequestAnimDict(a.dict)
    local till = GetGameTimer() + 3000
    while not HasAnimDictLoaded(a.dict) and GetGameTimer() < till do Wait(10) end
    local hash, prop = Horse.load(a.prop), nil
    if hash then
        local at = GetEntityCoords(me)
        prop = CreateObject(hash, at.x, at.y, at.z, true, true, false)
        AttachEntityToEntity(prop, me, GetEntityBoneIndexByName(me, 'PH_R_Hand'), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, true, true, false, true, 1, true, false, false)
        SetModelAsNoLongerNeeded(hash)
    end
    if HasAnimDictLoaded(a.dict) then
        TaskPlayAnim(me, a.dict, a.rider, 4.0, -4.0, 4500, a.flag, 0.0, false, 0, false, '', false)
        TaskPlayAnim(ped, a.dict, a.horse, 4.0, -4.0, 4500, a.flag, 0.0, false, 0, false, '', false)
    end
    Wait(4500)
    if prop and DoesEntityExist(prop) then DeleteObject(prop) end
    StopAnimTask(me, a.dict, a.rider, 1.0)
    RemoveAnimDict(a.dict)
    if not DoesEntityExist(ped) then return end
    StopAnimTask(ped, a.dict, a.horse, 1.0)
    if what == 'brush' then clean(ped) end
    setCore(ped, 0, core(ped, 0) + health); setCore(ped, 1, core(ped, 1) + stamina)
end
RegisterNetEvent('sb_stables:care', function(what, health, stamina)
    local ped, me = Horse.out('horse'), PlayerPedId()
    if not ped then return end
    if GetMount(me) == ped then return Horse.careMounted(ped, what, health, stamina) end
    ClearPedTasks(me)
    if what == 'brush' then N(0xCD181A959CFDD7F4, me, ped, joaat('Interaction_Brush'), joaat('p_brushHorse02x'), true)              -- TASK_ANIMAL_INTERACTION
    else N(0xCD181A959CFDD7F4, me, ped, joaat('Interaction_Food'), joaat('s_horsnack_haycube01x'), true) end
    Wait(5000)
    if not DoesEntityExist(ped) then return end
    if what == 'brush' then clean(ped) end
    setCore(ped, 0, core(ped, 0) + health); setCore(ped, 1, core(ped, 1) + stamina)
end)

---------------------------------------------------------------------------
-- calling
---------------------------------------------------------------------------
function Horse.call(kind)
    if GetGameTimer() < calling then return end
    calling = GetGameTimer() + 1600
    local ped, me = Horse.out(kind), PlayerPedId()
    if ped and kind == 'horse' and not IsEntityDead(ped) and #(GetEntityCoords(ped) - GetEntityCoords(me)) < Config.WhistleRange then
        if GetMount(me) ~= ped then following = false; come(ped) end
        return
    end
    if ped and kind == 'wagon' and #(GetEntityCoords(ped) - GetEntityCoords(me)) < 12.0 then
        if IsPedInAnyVehicle(me, false) then return Horse.tip('Step down first.') end
        TriggerServerEvent('sb_stables:home', 'wagon')
        return Horse.tip('Your wagon goes back to the stable.')
    end
    if ped and kind == 'horse' then sendCores() end
    if kind == 'wagon' then return TriggerServerEvent('sb_stables:wagonList') end   -- more than one: the player picks
    TriggerServerEvent('sb_stables:call', kind)
end
local picking = false
RegisterNetEvent('sb_stables:wagonList', function(list)
    if type(list) ~= 'table' or #list == 0 then return TriggerServerEvent('sb_stables:call', 'wagon') end      -- the server says why not
    if #list == 1 then return TriggerServerEvent('sb_stables:call', 'wagon', list[1].id) end
    picking = true
    SetNuiFocus(true, true)
    SendNUIMessage({ action = 'pickWagon', list = list })
end)
RegisterNUICallback('pickWagon', function(d, cb)
    cb('ok')
    if not picking then return end
    picking = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'pickWagon', list = false })
    local id = d and tonumber(d.id)
    if id then TriggerServerEvent('sb_stables:call', 'wagon', math.tointeger(id)) end
end)
local function sendHome(ped)
    following = false
    sendCores()
    ClearPedTasks(ped, true, true)
    N(0xFD45175A6DFD7CE9, ped, PlayerPedId(), 3, 0, -1.0, -1, 0)                                                 -- TASK_FLEE_PED
    SetTimeout(7000, function() if Horse.out('horse') == ped and GetMount(PlayerPedId()) ~= ped then TriggerServerEvent('sb_stables:home', 'horse') end end)
end

local function pressed(k) return IsControlJustPressed(0, k) or IsDisabledControlJustPressed(0, k) end
local function targetPrompts(ped)                        -- added to the list the game shows when you look at your horse
    if prompts and prompts.ped == ped then return end
    local group, list = N(0xB796970BD125FCE8, ped, INT), {}                                                      -- _UI_PROMPT_GET_GROUP_ID_FOR_TARGET_ENTITY
    for _, t in ipairs({ { 'brush', 'Brush' }, { 'feed', 'Feed' }, { 'follow', 'Follow / Stay' }, { 'card', 'How is it doing?' } }) do
        local p = UiPromptRegisterBegin()
        UiPromptSetControlAction(p, K[t[1]])
        UiPromptSetText(p, VarString(10, 'LITERAL_STRING', t[2]))
        UiPromptSetEnabled(p, true); UiPromptSetVisible(p, true)
        UiPromptSetStandardMode(p, true)
        UiPromptSetGroup(p, group, 0)
        UiPromptRegisterEnd(p)
        list[t[1]] = p
    end
    prompts = { ped = ped, list = list }
end

-- in the saddle: B and R work while the horse stands still
local function saddleCare(me, ped)
    local now, _, weapon = GetGameTimer(), GetCurrentPedWeapon(me, true, 0, true)
    if GetEntitySpeed(ped) > 1.0 or now < caring or IsPauseMenuActive() or (weapon and weapon ~= 0 and weapon ~= joaat('WEAPON_UNARMED')) then return end      -- R loads a gun
    for what, key in pairs({ brush = 0x42, feed = 0x52 }) do                     -- the B and R keys themselves: the game mutes its horse care controls for riders
        if pressed(K[what]) or IsRawKeyPressed(key) then
            caring = now + 1500                          -- one press, one time
            TriggerServerEvent('sb_stables:care', what)
            return
        end
    end
end

CreateThread(function()
    repeat Wait(1000) until LocalPlayer.state.IsInSession
    while true do
        Wait(0)
        local me = PlayerPedId()
        if not Horse.shopping and not IsNuiFocused() and not IsEntityDead(me) then
            if IsControlJustPressed(0, K.horse) then Horse.call('horse') end
            if IsControlJustPressed(0, K.wagon) then Horse.call('wagon') end
            local ped, data = Horse.out('horse')
            if ped then
                local dist, mounted = #(GetEntityCoords(ped) - GetEntityCoords(me)), GetMount(me) == ped
                if mounted then
                    following = false
                    saddleCare(me, ped)
                    -- rearing up: Ctrl + X, once it knows you well enough
                    if IsControlPressed(0, 0xE16B9AAD) and pressed(0x8CC9CD42) and GetGameTimer() > (data.reared or 0) then
                        data.reared = GetGameTimer() + 6000
                        if Rules.perks(data.level).rear then N(0xA09CFD29100F06C3, ped, 1, 0, 0)                  -- TASK_HORSE_ACTION
                        else Horse.tip(data.name .. ' does not trust you enough for that yet.') end
                    end
                elseif dist < 50.0 and not IsEntityDead(ped) then
                    if IsControlJustPressed(0, K.flee) then sendHome(ped) end
                    if dist < 5.0 then
                        if pressed(joaat('INPUT_OPEN_SATCHEL_HORSE_MENU')) then TriggerServerEvent('sb_stables:cargo', 'horse') end
                        if dist < 3.5 and N(0x27F89FDC16688A7A, PlayerId(), ped, false) then                     -- IS_PLAYER_TARGETTING_ENTITY
                            targetPrompts(ped)
                            if pressed(K.brush) then TriggerServerEvent('sb_stables:care', 'brush')
                            elseif pressed(K.feed) then TriggerServerEvent('sb_stables:care', 'feed')
                            elseif pressed(K.card) then TriggerServerEvent('sb_stables:card')
                            elseif pressed(K.follow) then
                                following = not following
                                if not following then ClearPedTasks(ped, true, true) end
                                Horse.tip(data.name .. (following and ' follows you.' or ' stays here.'))
                            end
                        end
                    end
                end
            end
            local wagon = Horse.out('wagon')
            if wagon and IsControlJustPressed(0, K.cargo) and #(GetEntityCoords(wagon) - GetEntityCoords(me)) < 6.0 then TriggerServerEvent('sb_stables:cargo', 'wagon') end
        end
    end
end)

-- slower things: following, going down, remembering how it feels
CreateThread(function()
    local n = 0
    while true do
        Wait(1000)
        n = n + 1
        local ped, data = Horse.out('horse')
        if ped then
            if IsEntityDead(ped) then
                if not data.down then data.down = true; TriggerServerEvent('sb_stables:down') end
            else
                if following and #(GetEntityCoords(ped) - GetEntityCoords(PlayerPedId())) > 5.0 and n % 2 == 0 then
                    N(0x6A071245EB0D1882, ped, PlayerPedId(), -1, 3.0, 3.0, 0.0, 0)                              -- TASK_GO_TO_ENTITY
                end
                if n % 30 == 0 then sendCores() end
            end
        end
    end
end)

-- the little reminder in the corner, for as long as you sit on your own horse
CreateThread(function()
    local shown = false
    while true do
        Wait(300)
        local ped = Horse.out('horse')
        local show = ped ~= nil and GetMount(PlayerPedId()) == ped and not Horse.shopping and not IsNuiFocused() and not IsPauseMenuActive()
        if show ~= shown then shown = show; SendNUIMessage({ action = 'hint', show = show }) end
    end
end)

RegisterCommand(Config.CardCommand, function() TriggerServerEvent('sb_stables:card') end, false)
CreateThread(function() Wait(5000); TriggerEvent('chat:addSuggestion', '/' .. Config.CardCommand, 'How your horse is doing') end)
AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    forget('horse'); forget('wagon')
end)

exports('GetWagon', function() return (Horse.out('wagon')) end)        -- for sb_wagonwork and the freight companies

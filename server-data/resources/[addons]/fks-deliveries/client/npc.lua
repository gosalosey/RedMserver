---------------------------------------------------------------------------
-- Company clerks: one local ped per company, created only while a player is close, map blips and the talk prompt.
-- One loop: 1.5 s between checks when far from every clerk, every frame only while a prompt can show.
---------------------------------------------------------------------------
Npc = {}

local peds = {}        -- [companyId] = ped
local blips = {}
local group = Prompts.Group()
local talk = Prompts.Make(group, Config.Keys.talk, _L('talk'), false)

local function Pos(co) return vector3(co.npc.coords.x, co.npc.coords.y, co.npc.coords.z) end

function Npc.IsOpen(co)
    local h = co.hours
    if not h then return true end
    local hour = GetClockHours()
    if h[1] <= h[2] then return hour >= h[1] and hour < h[2] end
    return hour >= h[1] or hour < h[2]     -- over midnight
end

local function Spawn(co)
    local c = co.npc.coords
    local hash = LoadModel(co.npc.model)
    if not hash then
        print(('^1[fks-deliveries] invalid NPC model %s (%s)^0'):format(tostring(co.npc.model), co.id))
        return nil
    end
    local ped = CreatePed(hash, c.x, c.y, c.z - 1.0, c.w or 0.0, false, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    if not DoesEntityExist(ped) then return nil end
    PedOutfit(ped)
    PlaceEntityOnGroundProperly(ped)
    SetEntityInvincible(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityCanBeDamaged(ped, false)
    FreezeEntityPosition(ped, true)
    if co.npc.scenario then
        TaskStartScenarioInPlace(ped, joaat(co.npc.scenario), -1, true, false, false, false)
    end
    return ped
end

local function Despawn(id)
    local ped = peds[id]
    if ped and DoesEntityExist(ped) then DeleteEntity(ped) end
    peds[id] = nil
end

local function MakeBlips()
    for _, co in ipairs(Config.Companies) do
        if co.enabled ~= false and co.blip then
            blips[#blips + 1] = Blips.Point(Pos(co), co.blip.sprite or 'blip_post_office', co.blip.label or co.label)
        end
    end
end

CreateThread(function()
    MakeBlips()
    local spawnD = Config.NpcSpawnDistance or 60.0
    while true do
        local me = GetEntityCoords(PlayerPedId())
        local near, nearD, minD = nil, nil, 9999.0
        for _, co in ipairs(Config.Companies) do
            if co.enabled ~= false then
                local d = #(me - Pos(co))
                if d < minD then minD = d end
                if d < spawnD and not peds[co.id] then
                    peds[co.id] = Spawn(co)
                elseif d > spawnD + 15.0 and peds[co.id] then
                    Despawn(co.id)
                end
                if d <= (co.distance or 2.5) and (not nearD or d < nearD) then near, nearD = co, d end
            end
        end

        if near and not UI.IsOpen() then
            -- every frame while in reach of a clerk
            local co = near
            local t = GetGameTimer() + 1500
            while GetGameTimer() < t do
                local ped = PlayerPedId()
                if #(GetEntityCoords(ped) - Pos(co)) > (co.distance or 2.5) or IsEntityDead(ped) or UI.IsOpen() then break end
                Prompts.Show(talk, true)
                Prompts.Active(group, co.label)
                if Prompts.Done(talk, false) then
                    Prompts.Show(talk, false)
                    if Npc.IsOpen(co) then
                        Menu.Open(co)
                    else
                        Notify(_L('closed', co.hours[1], co.hours[2]), 'error')
                    end
                    Wait(500)
                    break
                end
                Wait(0)
            end
            Prompts.Show(talk, false)
        else
            Wait(minD < 15.0 and 250 or 1500)
        end
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res ~= GetCurrentResourceName() then return end
    for id in pairs(peds) do Despawn(id) end
    for _, b in ipairs(blips) do Blips.Remove(b) end
end)

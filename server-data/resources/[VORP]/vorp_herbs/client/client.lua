local LIB <const> = Import({ "/config", "entities", "prompts" })
local Config <const> = LIB.Config --[[@as vorp_herbs_config]]
local Core <const> = exports.vorp_core:GetCore()
local Object <const> = LIB.Object   ---[[@as ENTITIES]]
local Prompts <const> = LIB.Prompts ---[[@as PROMPTS]]
local isPicking = false
local PLAYER_IS_DEAD = false

local function PlayerPick(index, plantCoords, isProp)
    if not isPicking then
        isPicking = true
        SetTimeout(15000, function() isPicking = false end) -- (added) never stuck if the server does not answer
        Core.Callback.TriggerAsync("vorp_herbs:CheckItemsCapacity", function(canCarryAll, looted)
            if canCarryAll then
                local ped <const> = CACHE.Ped
                TaskTurnPedToFaceCoord(ped, plantCoords.x, plantCoords.y, plantCoords.z, -1)
                Wait(2000)
                ClearPedTasks(ped)
                local dict = "mech_ransack@shelf@h150cm@d80cm@reach_up@pickup@vertical@right_50cm@a"
                RequestAnimDict(dict)
                repeat Wait(0) until HasAnimDictLoaded(dict)
                TaskPlayAnim(ped, dict, "enter_rf", 8.0, 8.0, -1, 1, 0, false, false, false)
                TaskPlayAnim(ped, dict, "base", 8.0, 8.0, -1, 1, 0, false, false, false)
                Wait(700)
                ClearPedTasks(ped)
                RemoveAnimDict(dict)
            elseif not canCarryAll and looted then
                Core.NotifyRightTip(Config.Language.cantpick, 4000)
            elseif not canCarryAll then
                Core.NotifyRightTip(Config.Language.NoRoomForItems, 4000)
            end
            Wait(1000)
            isPicking = false
        end, index, plantCoords, isProp)
    end
end

local function createPlant(v)
    return Object:Create({
        Model = v.plantModel,
        Pos = v.coords,
        Options = { PlaceOnGround = true },
    })
end

local function createPrompt(v, index, isProp, coords)
    return Prompts:Register({
        locations = { { coords = coords, label = v.name, distance = 2.5 } },
        prompts = { { type = 'Hold', key = Config.ControlAction, label = Config.Language.PromptText, mode = 'Hold', holdTime = 3000 } },
        sleep = 700,
    }, function()
        if not isPicking then
            PlayerPick(index, coords, isProp)
        end
    end, true)
end

-- creates models or uses just location
CreateThread(function()
    repeat Wait(5000) until LocalPlayer.state.IsInSession

    while true do
        local sleep = 1000

        if not PLAYER_IS_DEAD then
            local ped <const> = CACHE.Ped
            local pedCoords <const> = GetEntityCoords(ped)
            for k, v in ipairs(Config.Plants) do
                -- is location for prop or no prop spawn
                if v.coords and v.islocation then
                    local distance <const> = #(pedCoords - v.coords)
                    if distance and distance <= 100 then
                        if not v.plant and v.placeprop and v.plantModel then
                            v.plant = createPlant(v)
                        end

                        if not v.prompt then
                            v.prompt = createPrompt(v, k, false, v.coords)
                        end
                    else
                        if v.plant then
                            v.plant:Delete()
                            v.plant = nil
                        end
                        if v.prompt then
                            v.prompt:Destroy()
                            v.prompt = nil
                        end
                    end
                end
            end
        end
        Wait(sleep)
    end
end)


-- (added) which plants were just picked, by anybody: key -> when it can be picked again
local picked = {}
local function keyOf(coords) return string.format("%.1f_%.1f_%.1f", coords.x, coords.y, coords.z) end
RegisterNetEvent("vorp_herbs:picked", function(list)
    for key, seconds in pairs(list) do picked[key] = GetGameTimer() + seconds * 1000 end
end)
local function canPick(key)
    if picked[key] and GetGameTimer() >= picked[key] then picked[key] = nil end
    return not picked[key]
end

-- (added) the plants of the world by model. Some share a model: then each spot always gives the same one of them
local byModel = {}
for k, v in ipairs(Config.Plants) do
    if v.plantModel and not v.placeprop and not v.islocation then
        local hash = GetHashKey(v.plantModel) & 0xFFFFFFFF
        byModel[hash] = byModel[hash] or {}
        table.insert(byModel[hash], k)
    end
end
local function plantAt(hash, coords)
    local list = byModel[hash]
    return list[(math.floor(coords.x) + math.floor(coords.y)) % #list + 1]
end

local function findPlants(me, reach)
    local found, seen = {}, {}
    local function note(entity, hash)
        local coords = GetEntityCoords(entity)
        local distance = #(me - coords)
        local key = keyOf(coords)
        for _, v in ipairs(Config.Plants) do -- it stands on a fixed spot, which is listed below
            if v.coords and v.islocation and #(v.coords - coords) < 1.5 then return end
        end
        if distance <= reach and not seen[key] then
            seen[key] = true
            found[#found + 1] = { key = key, index = plantAt(hash, coords), coords = coords, distance = distance, isProp = true }
        end
    end
    for _, object in ipairs(GetGamePool("CObject")) do
        local hash = GetEntityModel(object) & 0xFFFFFFFF
        if byModel[hash] then note(object, hash) end
    end
    for hash in pairs(byModel) do -- some plants are not in that list until they are asked for
        local object = GetClosestObjectOfType(me.x, me.y, me.z, reach, hash, false, false, false)
        if object and object ~= 0 and DoesEntityExist(object) then note(object, hash) end
    end
    for k, v in ipairs(Config.Plants) do -- the ones on a fixed spot; they have their own prompt
        if v.coords and v.islocation then
            local distance = #(me - v.coords)
            if distance <= reach then found[#found + 1] = { key = "spot" .. k, index = k, coords = v.coords, distance = distance } end
        end
    end
    table.sort(found, function(a, b) return a.distance < b.distance end)
    return found
end

-- the floating specks
local effect, sparks = nil, {}
local function start(coords)
    local s = Config.Sparkle
    for _, e in ipairs(effect and { effect } or s.effects) do
        local asset = joaat(e[1])
        local ready = HasNamedPtfxAssetLoaded(asset)
        if ready ~= true and ready ~= 1 then
            RequestNamedPtfxAsset(asset)
            local till = GetGameTimer() + 2000
            repeat Wait(50) ready = HasNamedPtfxAssetLoaded(asset) until ready == true or ready == 1 or GetGameTimer() > till
        end
        if ready == true or ready == 1 then
            UseParticleFxAsset(e[1])
            local handle = StartParticleFxLoopedAtCoord(e[2], coords.x, coords.y, coords.z + s.height, 0.0, 0.0, 0.0, s.size, false, false, false, false)
            if handle and handle ~= 0 then
                if not effect then effect = e print("[vorp_herbs] specks: " .. e[2]) end
                return handle
            end
        end
    end
end
local function stop(key)
    if sparks[key] then StopParticleFxLooped(sparks[key], false) end
    sparks[key] = nil
end
AddEventHandler("onResourceStop", function(name)
    if name == GetCurrentResourceName() then for key in pairs(sparks) do stop(key) end end
end)

CreateThread(function()
    repeat Wait(5000) until LocalPlayer.state.IsInSession
    TriggerServerEvent("vorp_herbs:whatIsPicked")
    local prompt, promptKey
    while true do
        local plants = not PLAYER_IS_DEAD and findPlants(GetEntityCoords(CACHE.Ped), Config.Sparkle.distance) or {}

        local lit, count = {}, 0
        for _, p in ipairs(plants) do
            if count < Config.Sparkle.most and canPick(p.key) then
                lit[p.key], count = true, count + 1
                if not sparks[p.key] then sparks[p.key] = start(p.coords) end
            end
        end
        for key in pairs(sparks) do if not lit[key] then stop(key) end end

        -- "Pick" for the nearest plant. It is let go when you walk on, so the next plant of the same kind works too
        if not isPicking then
            local near
            for _, p in ipairs(plants) do if p.isProp and p.distance <= 2.5 then near = p break end end
            if promptKey ~= (near and near.key) then
                if prompt then prompt:Destroy() end
                prompt, promptKey = nil, near and near.key
                if near then prompt = createPrompt(Config.Plants[near.index], near.index, true, near.coords) end
            end
        end
        Wait(700)
    end
end)


AddEventHandler("vorp_core:Client:OnPlayerDeath", function()
    PLAYER_IS_DEAD = true
end)

RegisterNetEvent("vorp_core:Client:OnPlayerRevive", function()
    PLAYER_IS_DEAD = false
end)

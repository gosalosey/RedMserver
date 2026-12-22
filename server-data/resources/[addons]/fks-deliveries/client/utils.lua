-- Client helpers: server calls, native prompts, blips, markers, GPS, models.
Prompts, Blips = {}, {}

function Notify(msg, kind, duration)
    Bridge.Notify({ title = _L('title'), description = msg, type = kind or 'inform', duration = duration })
end

-- server callback (yields): ok, ... (the rate limit lives on the server, so no ox_lib throttle here)
function Server(name, ...)
    local r = table.pack(pcall(lib.callback.await, 'fks-deliveries:' .. name, false, ...))
    if not r[1] then
        print(('^1[fks-deliveries] %s: %s^0'):format(name, tostring(r[2])))
        return false, _L('error')
    end
    return table.unpack(r, 2, r.n)
end

---------------------------------------------------------------------------
-- Prompts
---------------------------------------------------------------------------
local function Var(text) return CreateVarString(10, 'LITERAL_STRING', text) end

function Prompts.Group() return GetRandomIntInRange(0, 0xffffff) end

function Prompts.Make(group, key, text, hold)
    local p = PromptRegisterBegin()
    PromptSetControlAction(p, key)
    PromptSetText(p, Var(text))
    PromptSetEnabled(p, false)
    PromptSetVisible(p, false)
    if hold then PromptSetHoldMode(p, type(hold) == 'number' and hold or true) else PromptSetStandardMode(p, true) end
    PromptSetGroup(p, group, 0)
    PromptRegisterEnd(p)
    return p
end

function Prompts.Text(p, text) PromptSetText(p, Var(text)) end

function Prompts.Show(p, on)
    PromptSetVisible(p, on)
    PromptSetEnabled(p, on)
end

function Prompts.Active(group, label) PromptSetActiveGroupThisFrame(group, Var(label)) end

function Prompts.Done(p, hold)
    if hold then return PromptHasHoldModeCompleted(p) end
    return PromptHasStandardModeCompleted(p)
end

---------------------------------------------------------------------------
-- Blips
---------------------------------------------------------------------------
function Blips.Point(coords, sprite, name, scale)
    local blip = Citizen.InvokeNative(0x554D9D53F696D002, 1664425300, coords.x, coords.y, coords.z)  -- BlipAddForCoords
    SetBlipSprite(blip, type(sprite) == 'string' and joaat(sprite) or sprite, true)
    if scale then SetBlipScale(blip, scale) end
    Citizen.InvokeNative(0x9CB1A1623062F402, blip, name)                                         -- SetBlipName
    return blip
end

function Blips.Entity(entity, sprite, name)
    local blip = Citizen.InvokeNative(0x23F74C2FDA6E7C61, -1230993421, entity)                    -- BlipAddForEntity
    SetBlipSprite(blip, type(sprite) == 'string' and joaat(sprite) or sprite, true)
    Citizen.InvokeNative(0x9CB1A1623062F402, blip, name)
    return blip
end

function Blips.Remove(blip)
    if blip and DoesBlipExist(blip) then RemoveBlip(blip) end
end

---------------------------------------------------------------------------
-- Ground marker (cylinder)
---------------------------------------------------------------------------
local MARKER = 0x94FDAE17
function DrawZone(c, radius)
    local col = Config.Markers.color
    Citizen.InvokeNative(0x2A32FAA57B937173, MARKER, c.x, c.y, c.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
        radius * 2.0, radius * 2.0, 1.2, col[1], col[2], col[3], col[4], false, false, 2, false, nil, nil, false)  -- DrawMarker
end

---------------------------------------------------------------------------
-- On-screen checkpoint: an icon drawn over the spot plus the live distance under it. Call every frame.
-- Texture from the game's own dictionaries (Config.Checkpoint), text the same way county-supplies draws 3D text.
---------------------------------------------------------------------------
local function DistText(d)
    if d >= 1000.0 then return ('%.1f km'):format(d / 1000.0) end
    return ('%d m'):format(math.floor(d + 0.5))
end

function Checkpoint(c, from)
    local C = Config.Checkpoint
    local onScreen, sx, sy = GetScreenCoordFromWorldCoord(c.x, c.y, c.z + C.height)
    if not onScreen then return end
    if not HasStreamedTextureDictLoaded(C.dict) then
        RequestStreamedTextureDict(C.dict, false)
    else
        local col = C.color
        DrawSprite(C.dict, C.texture, sx, sy, C.size[1], C.size[2], 0.0, col[1], col[2], col[3], col[4], false)
    end
    SetTextScale(C.textScale, C.textScale)
    SetTextFontForCurrentCommand(1)
    SetTextColor(255, 255, 255, 230)
    SetTextCentre(1)
    DisplayText(Var(DistText(#(from - vector3(c.x, c.y, c.z)))), sx, sy + C.size[2] * 0.6)
end

---------------------------------------------------------------------------
-- GPS route (RedM multi route natives; skipped when the build does not have them)
---------------------------------------------------------------------------
function Route(coords)
    if type(ClearGpsMultiRoute) == 'function' then ClearGpsMultiRoute() end
    if not coords or not Config.Markers.gpsRoute or type(StartGpsMultiRoute) ~= 'function' then return end
    StartGpsMultiRoute(joaat('COLOR_YELLOW'), true, true)
    AddPointToGpsMultiRoute(coords.x, coords.y, coords.z)
    SetGpsMultiRouteRender(true)
end

---------------------------------------------------------------------------
-- Models / peds
---------------------------------------------------------------------------
function LoadModel(model)
    local hash = type(model) == 'number' and model or joaat(model)
    if not IsModelValid(hash) then return nil end
    RequestModel(hash)
    local t = GetGameTimer() + 8000
    while not HasModelLoaded(hash) and GetGameTimer() < t do Wait(10) end
    return HasModelLoaded(hash) and hash or nil
end

-- RedM peds are invisible until they wear an outfit
function PedOutfit(ped)
    Citizen.InvokeNative(0x283978A15512B2FE, ped, true)                              -- SetRandomOutfitVariation
    local t = GetGameTimer() + 3000
    while not Citizen.InvokeNative(0xA0BC8FAED8CFEB3C, ped) and GetGameTimer() < t do  -- IsPedReadyToRender
        Wait(10)
    end
    Citizen.InvokeNative(0xCC8CA3E88256E58F, ped, false, true, true, true, false)    -- UpdatePedVariation
    SetEntityVisible(ped, true)
end

-- waits until a networked entity has a network id
function NetIdOf(entity)
    local t = GetGameTimer() + 3000
    while not NetworkGetEntityIsNetworked(entity) and GetGameTimer() < t do
        NetworkRegisterEntityAsNetworked(entity)
        Wait(10)
    end
    local netId = NetworkGetNetworkIdFromEntity(entity)
    SetNetworkIdExistsOnAllMachines(netId, true)
    return netId
end

function EntityFromNet(netId)
    if not netId or not NetworkDoesNetworkIdExist(netId) then return nil end
    local e = NetworkGetEntityFromNetworkId(netId)
    if e and e ~= 0 and DoesEntityExist(e) then return e end
    return nil
end

-- point on the ground (or the same z when there is no collision yet)
function GroundAt(x, y, z)
    for _, h in ipairs({ z + 30.0, z + 5.0, z + 60.0 }) do
        local ok, gz = GetGroundZFor_3dCoord(x, y, h, false)
        if ok and gz and gz ~= 0.0 then return vector3(x, y, gz) end
    end
    return vector3(x, y, z)
end

---------------------------------------------------------------------------
-- The `close` action has one handler per script: every file adds its own
---------------------------------------------------------------------------
local closeCbs = {}
function OnUIClose(cb) closeCbs[#closeCbs + 1] = cb end
UI.On('close', function(d)
    for _, cb in ipairs(closeCbs) do cb(d) end
end)

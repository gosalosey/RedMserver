---------------------------------------------------------------------------
-- Security: rate limits on every request, a log of suspicious actions (console + optional Discord webhook)
-- and the guarded callback helper used by every server file.
---------------------------------------------------------------------------
Security = {}

local S = Config.Security
local last = {}          -- [src] = { [key] = GetGameTimer() }

-- true when the player may do `key` now (and records it)
function Security.Allow(src, key, ms)
    local now = GetGameTimer()
    local t = last[src]
    if not t then t = {} last[src] = t end
    if t[key] and now - t[key] < (ms or S.rateLimit) then return false end
    t[key] = now
    return true
end

local function Webhook(text)
    if not S.webhook or S.webhook == '' then return end
    PerformHttpRequest(S.webhook, function() end, 'POST', json.encode({ username = 'fks-deliveries', content = text }),
        { ['Content-Type'] = 'application/json' })
end

-- suspicious action: console, webhook and a server event other resources can listen to
function Security.Flag(src, reason, detail)
    local P = Bridge.GetPlayer(src)
    local who = ('%s [%s] cid=%s'):format(GetPlayerName(src) or '?', tostring(src), P and P.cid or '?')
    local text = ('[fks-deliveries] SUSPICIOUS %s: %s %s'):format(who, reason, detail and json.encode(detail) or '')
    if S.log then print('^1' .. text .. '^0') end
    Webhook(text)
    TriggerEvent('fks-deliveries:suspicious', src, reason, detail)
end

-- lib.callback with a rate limit and error isolation: fn(src, ...) -> ok, ...
function Security.Callback(name, fn, ms)
    lib.callback.register('fks-deliveries:' .. name, function(src, ...)
        if not Security.Allow(src, name, ms) then return false, _L('too_fast') end
        local r = table.pack(pcall(fn, src, ...))
        if not r[1] then
            print(('^1[fks-deliveries] callback %s failed: %s^0'):format(name, tostring(r[2])))
            return false, _L('error')
        end
        return table.unpack(r, 2, r.n)
    end)
end

-- net event with a rate limit (events are fire-and-forget: too fast = dropped)
function Security.Event(name, fn, ms)
    RegisterNetEvent('fks-deliveries:' .. name, function(...)
        local src = source
        if not Security.Allow(src, name, ms) then return end
        local ok, err = pcall(fn, src, ...)
        if not ok then print(('^1[fks-deliveries] event %s failed: %s^0'):format(name, tostring(err))) end
    end)
end

function Security.PedPos(src)
    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    return GetEntityCoords(ped)
end

function Security.Entity(netId)
    if type(netId) ~= 'number' then return nil end
    local e = NetworkGetEntityFromNetworkId(netId)
    if e and e ~= 0 and DoesEntityExist(e) then return e end
    return nil
end

AddEventHandler('playerDropped', function()
    last[source] = nil
end)

-- Moonshine (client): G at a still, K at a fence.
local G, K = 0x47, 0x4B
local function Yes(v) return v == true or v == 1 end
local askShown
local function ask(key, text)
    local k = (key or '') .. '|' .. (text or '')
    if k == askShown then return end
    askShown = k
    SendNUIMessage({ action = 'ask', key = key, text = text })
end
local hashes = {}
for _, m in ipairs(Config.Models) do hashes[#hashes + 1] = joaat(m) end
local function stillNear(at)
    for _, h in ipairs(hashes) do
        local o = GetClosestObjectOfType(at.x, at.y, at.z, Config.UseReach, h, false, false, false)
        if o and o ~= 0 then return o end
    end
end

CreateThread(function()
    while true do
        local me = PlayerPedId()
        local at, wait = GetEntityCoords(me), 400
        local still, fence = nil, nil
        if not Yes(IsEntityDead(me)) and not Yes(IsPedOnMount(me)) then
            still = stillNear(at)
            for _, f in ipairs(Config.Fences) do if #(at - f.at) < Config.FenceReach then fence = f end end
        end
        if still then
            wait = 0
            ask('G', 'Use the still')
            if Yes(IsRawKeyPressed(G)) then ask() TriggerServerEvent('sb_moonshine:use') Wait(900) end
        elseif fence then
            wait = 0
            ask('K', 'Sell moonshine on the quiet')
            if Yes(IsRawKeyPressed(K)) then ask() TriggerServerEvent('sb_moonshine:sell') Wait(900) end
        else ask() end
        Wait(wait)
    end
end)

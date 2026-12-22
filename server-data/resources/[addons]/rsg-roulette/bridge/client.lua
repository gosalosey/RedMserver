-- VORP port: RSGCore-compatible helpers + a key prompt in place of rsg-target
local Core = exports.vorp_core:GetCore()

RSGCore = {
    Functions = {
        RequestModel = function(model, timeout)
            local hash = type(model) == 'string' and joaat(model) or model
            if not IsModelValid(hash) then return false end
            RequestModel(hash, false)
            local t = GetGameTimer() + (timeout or 10000)
            while not HasModelLoaded(hash) do
                if GetGameTimer() > t then return false end
                Wait(10)
            end
            return true
        end,
        Notify = function(data)
            Core.NotifyRightTip(data.description or data.title or '', data.duration or 3000)
        end,
        AwaitCallback = function(name, _, ...)
            return Core.Callback.TriggerAwait(name, ...)
        end,
    },
}

-- rsg-target replacement: sphere zones with a "Press G" prompt
local zones, nextId = {}, 0
local promptGroup = GetRandomIntInRange(0, 0xffffff)
local prompt
local KEY = 0x760A9C6F -- [G], same key vorp_banking uses

CreateThread(function()
    prompt = UiPromptRegisterBegin()
    UiPromptSetControlAction(prompt, KEY)
    UiPromptSetText(prompt, VarString(10, 'LITERAL_STRING', locale('play_roulette')))
    UiPromptSetEnabled(prompt, true)
    UiPromptSetVisible(prompt, true)
    UiPromptSetStandardMode(prompt, true)
    UiPromptSetGroup(prompt, promptGroup, 0)
    UiPromptRegisterEnd(prompt)

    while true do
        local sleep = 750
        local pos = GetEntityCoords(PlayerPedId())
        for _, z in pairs(zones) do
            local opt = z.options[1]
            if opt and #(pos - z.coords) <= math.max(z.radius, opt.distance or 2.0) then
                sleep = 0
                UiPromptSetActiveGroupThisFrame(promptGroup, VarString(10, 'LITERAL_STRING', opt.label or 'Roulette'), 0, 0, 0, 0)
                if UiPromptHasStandardModeCompleted(prompt, 0) then opt.onSelect() Wait(500) end
                break
            end
        end
        Wait(sleep)
    end
end)

RouletteTarget = {
    addSphereZone = function(def)
        nextId = nextId + 1
        zones[nextId] = def
        return nextId
    end,
    removeZone = function(id) zones[id] = nil end,
}

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() and prompt then UiPromptDelete(prompt) end
end)

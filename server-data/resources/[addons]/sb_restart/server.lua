-- Kick everyone before a restart, so the game saves them (no rollback).
-- The restart script writes a new number into kick.txt; when it changes, everyone is sent off with a message.
local last = LoadResourceFile(GetCurrentResourceName(), 'kick.txt')
CreateThread(function()
    while true do
        Wait(2000)
        local now = LoadResourceFile(GetCurrentResourceName(), 'kick.txt')
        if now and now ~= last then
            last = now
            local list = GetPlayers()
            print(('[sb_restart] restart coming: sending off %d player(s)'):format(#list))
            for _, id in ipairs(list) do DropPlayer(id, 'Server restarting. Your progress is saved. Back in about 2 minutes.') end
        end
    end
end)

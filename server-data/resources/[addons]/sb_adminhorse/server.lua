-- /adminhorse  (admins only) - spawn the test horse
-- /adminhorse remove  - send it away
local function isAdmin(src)
    if IsPlayerAceAllowed(src, 'group.admin') or IsPlayerAceAllowed(src, 'command') then return true end
    local ok, Core = pcall(function() return exports.vorp_core:GetCore() end)
    if ok and Core then
        local user = Core.getUser(src)
        if user and user.getGroup == 'admin' then return true end
    end
    return false
end

RegisterCommand('adminhorse', function(src, args)
    if src == 0 then return end
    if not isAdmin(src) then
        TriggerClientEvent('vorp:TipRight', src, "Admins only", 3000)
        return
    end
    TriggerClientEvent('sb_adminhorse:spawn', src, args[1] == 'remove')
end, false)

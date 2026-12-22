---------------------------------------------------------------------------
-- Admin commands (Config.AdminGroups / ACE 'command', checked by the fks-core bridge)
---------------------------------------------------------------------------
if not Config.Admin.commands then return end

local function Reply(src, msg)
    if src == 0 then print('[fks-deliveries] ' .. msg) else Bridge.Notify(src, { title = _L('title'), description = msg, type = 'inform' }) end
end

Bridge.OnReady(function()
    Bridge.RegisterAdminCommand('deliveries_cancel', _L('cmd_cancel'), { { name = 'id', help = _L('cmd_player_id') } }, function(src, args)
        local target = tonumber(args[1])
        if not target or not Missions.Get(target) then return Reply(src, _L('cmd_no_mission')) end
        Missions.Fail(target, 'admin')
        Reply(src, _L('cmd_done'))
    end)

    Bridge.RegisterAdminCommand('deliveries_reset', _L('cmd_reset'), { { name = 'id', help = _L('cmd_player_id') } }, function(src, args)
        local target = tonumber(args[1])
        local pl = target and Bridge.GetPlayer(target)
        if not pl then return Reply(src, _L('cmd_no_player')) end
        Prog.Forget(pl.cid)
        DB.DeletePlayer(tostring(pl.cid))
        Reply(src, _L('cmd_done'))
    end)

    Bridge.RegisterAdminCommand('deliveries_refresh', _L('cmd_refresh'), {}, function(src)
        Contracts.Refresh()
        Reply(src, _L('cmd_done'))
    end)

    Bridge.RegisterAdminCommand('deliveries_market', _L('cmd_market'), { { name = 'reset', help = 'reset' } }, function(src, args)
        if args[1] == 'reset' then
            Market.Reset()
            return Reply(src, _L('cmd_done'))
        end
        for town in pairs(Config.Locations) do
            local parts = {}
            for _, row in ipairs(Market.Town(town)) do
                if math.abs(row.value - 1.0) > 0.01 then parts[#parts + 1] = ('%s=%.2f'):format(row.good, row.value) end
            end
            print(('[fks-deliveries] %s: %s'):format(town, table.concat(parts, ' ')))
        end
        Reply(src, _L('cmd_market_printed'))
    end)
end)

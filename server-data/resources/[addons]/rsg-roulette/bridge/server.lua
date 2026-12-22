-- VORP port: minimal RSGCore-compatible object backed by vorp_core (cash = currency 0)
local Core = exports.vorp_core:GetCore()

local function wrapPlayer(src)
    local user = Core.getUser(src)
    if not user then return nil end
    local char = user.getUsedCharacter
    if not char then return nil end
    local P = { PlayerData = {
        citizenid = tostring(char.charIdentifier),
        charinfo = { firstname = char.firstname or '', lastname = char.lastname or '' },
    } }
    P.Functions = {
        GetMoney = function(kind)
            if kind ~= 'cash' then return 0 end
            return (Core.getUser(src) and Core.getUser(src).getUsedCharacter.money) or 0
        end,
        AddMoney = function(kind, amount)
            if kind ~= 'cash' or not amount or amount <= 0 then return false end
            local c = Core.getUser(src) and Core.getUser(src).getUsedCharacter
            if not c then return false end
            c.addCurrency(0, amount)
            return true
        end,
        RemoveMoney = function(kind, amount)
            if kind ~= 'cash' or not amount or amount <= 0 then return false end
            local c = Core.getUser(src) and Core.getUser(src).getUsedCharacter
            if not c or c.money < amount then return false end
            c.removeCurrency(0, amount)
            return true
        end,
    }
    return P
end

RSGCore = {
    Functions = {
        GetPlayer = wrapPlayer,
        CreateCallback = function(name, fn)
            Core.Callback.Register(name, function(source, cb, ...) fn(source, cb, ...) end)
        end,
        HasPermission = function(src, _)
            local user = Core.getUser(src)
            return IsPlayerAceAllowed(src, 'group.admin') or (user and user.getGroup == 'admin') or false
        end,
    },
    Commands = {
        Add = function(name, help, _, _, fn)
            RegisterCommand(name, function(src, args) if src > 0 then fn(src, args) end end, false)
        end,
    },
}

-- translate RSG notify events into VORP notifications
local _TCE = TriggerClientEvent
function TriggerClientEvent(name, target, data, ...)
    if name == 'RSGCore:Client:Notify' and type(data) == 'table' then
        return _TCE('vorp:TipRight', target, data.description or data.title or '', data.duration or 4000)
    end
    return _TCE(name, target, data, ...)
end

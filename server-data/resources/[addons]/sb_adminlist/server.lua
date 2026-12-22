-- /adminlist (admins only): a list of every item and weapon; click one, choose how many, get it.
-- Every request is checked here again: who asks, whether the thing exists, how many, and whether it fits.
local MAX_ITEMS <const>, MAX_WEAPONS <const> = 1000, 5
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local busy = {}

local function yes(v) return v == true or v == 1 end
local function isAdmin(src)
    if yes(IsPlayerAceAllowed(src, 'group.admin')) or yes(IsPlayerAceAllowed(src, 'command')) then return true end
    local user = Core.getUser(src)
    return user ~= nil and user.getGroup == 'admin'
end
local function hasCharacter(src) local u = Core.getUser(src) return u ~= nil and u.getUsedCharacter ~= nil end
local function answer(src, ok, msg) TriggerClientEvent('sb_adminlist:answer', src, ok, msg) end

local function weapon(name) local W = SHARED_DATA and SHARED_DATA.WEAPONS return W and W[name] or nil end

RegisterCommand('adminlist', function(src)
    if src == 0 then return end
    if not isAdmin(src) then return Core.NotifyRightTip(src, 'Admins only.', 4000) end
    if not hasCharacter(src) then return end
    local list = {}
    for _, r in ipairs(MySQL.query.await('SELECT item, label FROM items') or {}) do list[#list + 1] = { n = r.item, l = r.label } end
    for name, w in pairs(SHARED_DATA and SHARED_DATA.WEAPONS or {}) do list[#list + 1] = { n = name, l = w.Name or name, w = true } end
    table.sort(list, function(a, b)
        local x, y = a.l:lower(), b.l:lower()
        if x ~= y then return x < y end
        return a.n < b.n
    end)
    TriggerLatentClientEvent('sb_adminlist:open', src, 200000, list, MAX_ITEMS, MAX_WEAPONS)
end, false)

local function giveItem(src, name, n)
    local item = Inv:getItemDB(name)
    if not item then return answer(src, false, 'That item is not loaded. If it was just added, restart the server.') end
    if not yes(Inv:canCarryItem(src, name, n)) then
        local lo, hi = 0, n                                   -- how many do fit?
        while hi - lo > 1 do
            local mid = (lo + hi) // 2
            if yes(Inv:canCarryItem(src, name, mid)) then lo = mid else hi = mid end
        end
        return answer(src, false, lo > 0 and ('You only have room for %d of these.'):format(lo) or 'You cannot carry any more of these.')
    end
    if not Inv:addItem(src, name, n) then return answer(src, false, 'The inventory refused it.') end
    return true, item.label or name
end
local function giveWeapon(src, name, n)
    local got = 0
    for _ = 1, n do
        if not yes(Inv:canCarryWeapons(src, 1, nil, name)) or not Inv:createWeapon(src, name, {}) then break end
        got = got + 1
    end
    if got == 0 then return answer(src, false, 'You cannot carry another weapon like that.') end
    return true, weapon(name).Name or name, got
end

RegisterNetEvent('sb_adminlist:give', function(name, n, isWeapon)
    local src = source
    if not isAdmin(src) then return print(('[sb_adminlist] %s (%s) asked for items but is not an admin'):format(GetPlayerName(src), src)) end
    if busy[src] or not hasCharacter(src) then return end
    n = math.tointeger(tonumber(n))
    if type(name) ~= 'string' or not n or n < 1 or n > (isWeapon and MAX_WEAPONS or MAX_ITEMS) then return answer(src, false, 'That amount does not work.') end
    if isWeapon and not weapon(name) then return answer(src, false, 'There is no such weapon.') end
    busy[src] = true
    local ran, done, label, got = pcall(isWeapon and giveWeapon or giveItem, src, name, n)
    busy[src] = nil
    if not ran then print('[sb_adminlist] ' .. tostring(done)) return answer(src, false, 'Something went wrong. See the server log.') end
    if not done then return end
    got = got or n
    print(('[sb_adminlist] %s gave themselves %d x %s'):format(GetPlayerName(src), got, name))
    answer(src, true, got < n and ('%d x %s added. There was no room for more.'):format(got, label) or ('%d x %s added.'):format(got, label))
end)
AddEventHandler('playerDropped', function() busy[source] = nil end)

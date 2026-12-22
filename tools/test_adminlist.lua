-- lua test_adminlist.lua <sb_adminlist folder>
local R, ev, cmd, sent, admin, bag, guns, room = arg[1], {}, {}, {}, true, {}, 0, 30
function RegisterNetEvent(n, f) ev[n] = f end function AddEventHandler() end function RegisterCommand(n, f) cmd[n] = f end
function TriggerClientEvent(n, _, ...) sent[#sent + 1] = { n, ... } end
function TriggerLatentClientEvent(n, _, _, ...) sent[#sent + 1] = { n, ... } end
function IsPlayerAceAllowed() return admin and 1 or 0 end function GetPlayerName() return 'P' end
SHARED_DATA = { WEAPONS = { WEAPON_LASSO = { Name = 'Lasso' } } }
MySQL = { query = { await = function() return { { item = 'wood', label = 'Soft Wood' }, { item = 'egg', label = 'Egg' } } end } }
exports = { vorp_core = { GetCore = function() return { NotifyRightTip = function() end, getUser = function() return { getGroup = 'user', getUsedCharacter = {} } end } end },
    vorp_inventory = { getItemDB = function(_, n) return n == 'wood' and { label = 'Soft Wood' } or nil end, canCarryItem = function(_, _, i, n) return (bag[i] or 0) + n <= room end,
        addItem = function(_, _, i, n) bag[i] = (bag[i] or 0) + n return true end, canCarryWeapons = function() return guns < 3 end, createWeapon = function() guns = guns + 1 return true end } }
dofile(R .. '/server.lua')
local n = 0 local function ok(v, m) n = n + 1 if not v then error('FAILED: ' .. m, 2) end end
local function give(...) source = 1 sent[#sent + 1] = { '-' } ev['sb_adminlist:give'](...) return sent[#sent] end
cmd.adminlist(1) local o = sent[#sent] ok(o[1] == 'sb_adminlist:open' and #o[2] == 3 and o[2][1].l == 'Egg' and o[2][2].w, 'list, sorted, with weapons')
ok(give('wood', 10)[2] == true and bag.wood == 10, 'gives 10') ok(give('wood', 50)[3]:find('room for 20') and bag.wood == 10, 'says how many fit')
for _, bad in ipairs({ 0, -5, 1.5, 1001, 'x', 0 / 0, math.huge }) do give('wood', bad) end give('wood') give({}, 1) ok(bag.wood == 10, 'bad amounts refused')
ok(give('nothing', 1)[2] == false, 'unknown item') ok(give('WEAPON_X', 1, true)[2] == false, 'unknown weapon')
ok(give('WEAPON_LASSO', 5, true)[3]:find('^3 x Lasso') and guns == 3, 'weapons until full') ok(give('WEAPON_LASSO', 1, true)[2] == false, 'no room')
admin = false local c = #sent cmd.adminlist(1) ok(#sent == c, 'no list for players') give('wood', 1) ok(bag.wood == 10 and sent[#sent][1] == '-', 'no items for players')
print(n .. ' checks passed')

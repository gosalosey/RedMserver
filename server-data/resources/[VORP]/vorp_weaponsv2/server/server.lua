local Core = exports.vorp_core:GetCore()
local inventory = exports.vorp_inventory

RegisterServerEvent("syn_weapons:weaponused", function(data)
    local _source = source
    local id = data.id
    local hash = data.hash
    MySQL.query('SELECT comps, used2 FROM loadout WHERE id = @id ', { id = id }, function(result)
        if result[1] then
            local components = json.decode(result[1].comps)
            TriggerClientEvent("vorp_weapons:givecomp", _source, components, id, hash)
        end
    end)
end)

-- Buying weapon parts. The player's game says which parts it wants on which of its weapons; the server checks the weapon
-- is theirs and they are at a gunsmith, takes only real parts of that weapon (one a slot), and charges its own prices for new ones.
local parts = {}                                          -- weapon name -> part number -> the part
for weapon, list in pairs(json.decode(LoadResourceFile(GetCurrentResourceName(), "wepcomps.json")) or {}) do
    parts[weapon] = {}
    for _, l in pairs(list) do
        local price = CompPrice(l)
        if price then parts[weapon][l.name] = { label = l.label, model = l.model, comp = l.comp, type = l.type, name = l.name, price = price } end
    end
end
local function nearGunsmith(src)
    local p = GetEntityCoords(GetPlayerPed(src))
    for _, s in ipairs(Config.General.customizeAtStores or {}) do
        if #(p - vector3(s.x, s.y, s.z)) < 6.0 then return true end
    end
    for _, s in pairs(Config.General.customizationLocations or {}) do
        if #(p - vector3(s.Pos.x, s.Pos.y, s.Pos.z)) < 6.0 then return true end
    end
end
local buying = {}
local function buyMods(src, weaponid, names)
    local user = Core.getUser(src)
    local Character = user and user.getUsedCharacter
    if not Character or math.type(weaponid) ~= "integer" or type(names) ~= "table" or #names > 40 then return false end
    if not Config.General.customizeForAll then
        local ok = false
        for _, j in ipairs(Config.General.job) do ok = ok or j == Character.job end
        if not ok or (tonumber(Character.jobGrade) or 0) < Config.General.jobrankcustomization then return false end
    end
    if not nearGunsmith(src) then return false end
    local row = MySQL.single.await("SELECT name, comps FROM loadout WHERE id = ? AND charidentifier = ?", { weaponid, Character.charIdentifier })
    local known = row and parts[row.name]
    if not known then return false end
    local had = {}
    for _, c in pairs(json.decode(row.comps or "[]") or {}) do if type(c) == "table" and c.name then had[c.name] = true end end
    local list, slots, total = {}, {}, 0
    for _, n in ipairs(names) do
        local p = known[n]
        if not p then return false end
        local slot = p.comp .. "|" .. tostring(p.type)
        if slots[slot] then return false end
        slots[slot] = true
        list[#list + 1] = { label = p.label, model = p.model, comp = p.comp, type = p.type, name = p.name }
        if not had[n] then total = total + p.price end
    end
    local wallet = Config.General.customizationcurrency == 0 and Character.money or Character.gold
    if wallet < total then
        Core.NotifyRightTip(src, Config.Language.cantafford .. (" ($%d)"):format(total), 3000)
        return false
    end
    if total > 0 then Character.removeCurrency(Config.General.customizationcurrency, total) end
    MySQL.update.await("UPDATE loadout SET comps = ? WHERE id = ?", { json.encode(list), weaponid })
    TriggerEvent("vorp_inventory:partsBought", weaponid, list) -- the satchel's own copy, or the parts are lost when the gun is given away
    Core.NotifyRightTip(src, Config.Language.craftingwepmods .. (total > 0 and (" ($%d)"):format(total) or ""), 5000)
    TriggerClientEvent("vorp_weapons:applymods", src, list, weaponid)
    return true
end
-- Your weapons the gunsmith can work on, for the list in the gun shop.
Core.Callback.Register("vorp_weapons:myWeapons", function(source, cb)
    local user = Core.getUser(source)
    local Character = user and user.getUsedCharacter
    if not Character then return cb({}) end
    local rows = MySQL.query.await("SELECT id, name, label, custom_label, comps FROM loadout WHERE charidentifier = ? AND dropped = 0 ORDER BY id", { Character.charIdentifier }) or {}
    local list = {}
    for _, r in ipairs(rows) do
        if r.name and parts[r.name] and next(parts[r.name]) then
            local label = (r.custom_label ~= nil and r.custom_label ~= "") and r.custom_label or r.label or r.name
            list[#list + 1] = { id = r.id, name = r.name, label = label, comps = json.decode(r.comps or "[]") or {} }
        end
        if #list >= 60 then break end
    end
    cb(list)
end)

-- What a player's game says about the parts it put on (client/keepparts.lua): only for the log, nothing is decided by it.
local logged = {}
RegisterServerEvent("vorp_weapons:partsLog", function(text)
    local src = source
    logged[src] = (logged[src] or 0) + 1
    if logged[src] > 60 or type(text) ~= "string" then return end
    print(("[gunparts] player %s: %s"):format(src, text:sub(1, 200):gsub("[^%w%p ]", ""):gsub("%^", "")))
end)
AddEventHandler("playerDropped", function() logged[source] = nil end)

-- The parts on the guns a player wears (client/keepparts.lua puts them back on whenever the game forgets them).
Core.Callback.Register("vorp_weapons:partsOf", function(source, cb, ids)
    local user = Core.getUser(source)
    local Character = user and user.getUsedCharacter
    if not Character or type(ids) ~= "table" then return cb({}) end
    local want, list = {}, {}
    for i = 1, math.min(#ids, 20) do want[ids[i]] = true end
    for _, r in ipairs(MySQL.query.await("SELECT id, comps FROM loadout WHERE charidentifier = ?", { Character.charIdentifier }) or {}) do
        if want[r.id] then
            local comps = {}
            for _, c in pairs(json.decode(r.comps or "[]") or {}) do if type(c) == "table" and c.name then comps[#comps + 1] = { name = c.name, model = c.model or 0 } end end
            list[#list + 1] = { id = r.id, comps = comps }
        end
    end
    cb(list)
end)

RegisterServerEvent("vorp_weapons:buymods", function(weaponid, names)
    local src = source
    if buying[src] then return end
    buying[src] = true
    local ok, done = pcall(buyMods, src, weaponid, names)
    buying[src] = nil
    if not ok then print("[vorp_weapons] buymods: " .. tostring(done)) end
    if not (ok and done) then TriggerClientEvent("vorp_weapons:nomods", src) end
end)
AddEventHandler("playerDropped", function() buying[source] = nil end)


Core.Callback.Register("vorp_weapons:getjob", function(source, cb)
    local User = Core.getUser(source)
    local Character = User.getUsedCharacter
    local job = Character.job
    local rank = Character.jobGrade
    return cb({ job, rank })
end)


CreateThread(function()
    for _, value in pairs(Config.ammo) do
        for _, m in pairs(value) do
            -- adds ammo to the gunbelt
            inventory:registerUsableItem(m.item, function(data)
                local _source = data.source
                local ammo = inventory:getUserAmmo(_source)
                local count = ammo[m.key] or 0
                if count >= m.maxammo or (m.qt + count) > m.maxammo then
                    return Core.NotifyObjective(_source, "cant use more ammo, max allowed reached", 5000)
                end

                local result = inventory:addBullets(_source, m.key, m.qt)
                if result then
                    inventory:subItemById(_source, data.item.id)
                end
            end, GetCurrentResourceName())
        end
    end
end)

-- R with a short gunbelt: open one box from the satchel. The player's game names the kinds of ammo that fit, in order;
-- what they really carry and how much is in a box is decided here.
local boxes, opening = {}, {}
for _, value in pairs(Config.ammo) do
    for _, m in pairs(value) do boxes[m.key] = m end
end
Core.Callback.Register("vorp_weapons:openBox", function(source, cb, types)
    if opening[source] or type(types) ~= "table" then return cb(false) end
    opening[source] = true
    local ok, opened = pcall(function()
        for i = 1, math.min(#types, 12) do
            local m = type(types[i]) == "string" and boxes[types[i]]
            local item = m and inventory:getItem(source, m.item)
            if item then
                local count = (inventory:getUserAmmo(source) or {})[m.key] or 0
                if count + m.qt <= m.maxammo and inventory:subItemById(source, item.id) then
                    if inventory:addBullets(source, m.key, m.qt) then return m.key end
                    inventory:addItem(source, m.item, 1) -- the belt would not take it: back in the satchel
                end
            end
        end
        return false
    end)
    opening[source] = nil
    if not ok then print("[vorp_weapons] openBox: " .. tostring(opened)) end
    cb(ok and opened or false)
end)
AddEventHandler("playerDropped", function() opening[source] = nil end)

local function contain(table, element)
    for _, v in pairs(table) do
        if v == element then
            return false
        end
    end
    return true
end

function SendWebhookMessage(webhook, message)
    if webhook ~= nil and webhook ~= "" and webhook ~= 0 then
        PerformHttpRequest(webhook, function()
            end,
            'POST',
            json.encode({ content = message }),
            {
                ['Content-Type'] = 'application/json'
            }
        )
    end
end

RegisterServerEvent("vorp_weapons:itemscheck", function(item, materials, craftcost)
    local _source = source
    local checkingtable = {}
    local accepted
    local Character = Core.getUser(_source).getUsedCharacter
    local charmoney = Character.money
    local playername = Character.firstname .. ' ' .. Character.lastname

    for k, v in pairs(materials) do
        local count = inventory:getItemCount(_source, nil, v.name)
        if count - v.amount >= 0 then
            accepted = "true"
        else
            accepted = "false"
        end
        table.insert(checkingtable, accepted)
    end

    local function subItems()
        for k, v in pairs(materials) do
            inventory:subItem(_source, v.name, v.amount)
        end
    end

    local function canCarryItems()
        local canCarry = inventory:canCarryItem(_source, item, 1)
        if not canCarry then
            return false
        end
        return true
    end

    if not canCarryItems() then
        TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
        return Core.NotifyRightTip(_source, Config.Language.cantcarryitem, 3000)
    end

    if not contain(checkingtable, "false") then
        TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
        Core.NotifyRightTip(_source, Config.Language.nomaterial, 3000)
        return
    end

    if Config.craftingcost then
        if charmoney >= craftcost then
            Character.removeCurrency(0, craftcost)
        else
            TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
            Core.NotifyRightTip(_source, Config.Language.nomoneycraft, 3000)
            return
        end
    end

    TriggerClientEvent("vorp_weapons:itemcheckpassed", _source)
    inventory:addItem(_source, item, 1)
    Core.NotifyRightTip(_source, Config.Language.crafting, 3000)
    local message = Config.Language.vorp_weapons .. playername .. Config.Language.crafted .. item
    local adminwebhook = "" -- add here admin webhook
    SendWebhookMessage(adminwebhook, message)
    subItems()
end)

RegisterServerEvent("vorp_weapons:itemscheck2", function(label, item, materials, craftcost)
    local _source = source
    local checkingtable = {}
    local accepted
    local Character = Core.getUser(_source).getUsedCharacter
    local charmoney = Character.money
    local playername = Character.firstname .. ' ' .. Character.lastname

    for k, v in pairs(materials) do
        Wait(100)
        local count = inventory:getItemCount(_source, nil, v.name)
        if count - v.amount >= 0 then
            accepted = "true"
        else
            accepted = "false"
        end
        table.insert(checkingtable, accepted)
    end

    if not contain(checkingtable, "false") then
        TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
        Core.NotifyRightTip(_source, Config.Language.nomaterial, 3000)
        return
    end

    local function subItem()
        for k, v in pairs(materials) do
            inventory:subItem(_source, v.name, v.amount)
        end
    end

    local function CanCarryWep()
        local canCarry = inventory:canCarryWeapons(_source, 1, nil, item:upper())
        if not canCarry then
            return false
        end
        return true
    end

    if not CanCarryWep() then
        TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
        Core.NotifyRightTip(_source, Config.Language.cantcarrywep, 3000)
        return
    end

    if Config.General.craftingcost then
        if charmoney >= craftcost then
            Character.removeCurrency(0, craftcost)
        else
            TriggerClientEvent("vorp_weapons:itemcheckfailed", _source)
            Core.NotifyRightTip(_source, Config.Language.nomoneycraft, 5000)
            return
        end
    end

    local ammo = { ["nothing"] = 0 }
    local components = { ["nothing"] = 0 }
    TriggerClientEvent("vorp_weapons:itemcheckpassed2", _source)
    inventory:createWeapon(_source, item, ammo, components)
    Core.NotifyRightTip(_source, Config.Language.crafting, 5000)
    local message = Config.Language.vorp_weapons .. playername .. Config.Language.crafted .. label
    local adminwebhook = "" -- add here webhook
    SendWebhookMessage(adminwebhook, message)
    subItem()
end)

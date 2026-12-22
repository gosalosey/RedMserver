-- Moonshine (server): which still you stand at comes from sb_settlement; the batch is kept per still.
local Core, Inv = exports.vorp_core:GetCore(), exports.vorp_inventory
local busy, earned = {}, {}

local function tell(src, msg) Core.NotifyRightTip(src, msg, 5000) end
local function character(src) local u = Core.getUser(src) local c = u and u.getUsedCharacter return c and c.charIdentifier and c or nil end
local function where(src) local ped = GetPlayerPed(src) if not ped or ped == 0 then return end return GetEntityCoords(ped) end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) end
local function now() return os.time() end
local function stillNear(src)
    local ok, id = pcall(function() return exports.sb_settlement:PieceNear(src, 'still', Config.UseReach + 2.0) end)
    return ok and id or nil
end
local function batch(id) local s = GetResourceKvpString('s:' .. id) return s and json.decode(s) or nil end
local function setBatch(id, b) if b then SetResourceKvp('s:' .. id, json.encode(b)) else DeleteResourceKvp('s:' .. id) end end
local function crime(src, points, what)
    if GetResourceState('sb_wanted') == 'started' then pcall(function() exports.sb_wanted:Add(src, points, what) end) end
end

RegisterNetEvent('sb_moonshine:use', function()
    local src = source
    if busy[src] then return end
    local id = stillNear(src)
    if not id then return end
    busy[src] = true
    local b = batch(id)
    if b then
        if b.ready > now() then
            busy[src] = nil
            return tell(src, ('Still bubbling: about %d more minutes.'):format(math.ceil((b.ready - now()) / 60)))
        end
        if not Inv:canCarryItem(src, 'moonshine', b.jars) then busy[src] = nil return tell(src, 'Your satchel is too full for the jars.') end
        setBatch(id, nil)
        Inv:addItem(src, 'moonshine', b.jars)
        busy[src] = nil
        return tell(src, ('You bottled %d jars of moonshine.'):format(b.jars))
    end
    local miss = {}
    for item, n in pairs(Config.Recipe) do
        local have = tonumber(Inv:getItemCount(src, nil, item)) or 0
        if have < n then miss[#miss + 1] = ('%d %s'):format(n - have, item) end
    end
    local jug = Inv:getItem(src, 'wateringcan')
    if not jug then miss[#miss + 1] = 'a full water jug' end
    if #miss > 0 then busy[src] = nil return tell(src, 'For a batch you still need: ' .. table.concat(miss, ', ') .. '.') end
    local taken = {}
    for item, n in pairs(Config.Recipe) do
        if Inv:subItem(src, item, n) == false then
            for i, m in pairs(taken) do Inv:addItem(src, i, m) end
            busy[src] = nil
            return
        end
        taken[item] = n
    end
    Inv:subItemID(src, jug.id, nil, nil, 1)
    Inv:addItem(src, 'wateringcan_empty', 1)
    setBatch(id, { ready = now() + Config.Minutes * 60, jars = Config.Makes })
    busy[src] = nil
    tell(src, ('The mash is cooking. Come back in %d minutes to bottle it.'):format(Config.Minutes))
end)

RegisterNetEvent('sb_moonshine:sell', function()
    local src = source
    if busy[src] then return end
    local p, c = where(src), character(src)
    if not p or not c then return end
    local at
    for _, f in ipairs(Config.Fences) do if dist(p, f.at) < Config.FenceReach + 1.5 then at = f end end
    if not at then return end
    busy[src] = true
    local have = math.min(tonumber(Inv:getItemCount(src, nil, 'moonshine')) or 0, Config.MaxSale)
    if have <= 0 then busy[src] = nil return tell(src, '"Got anything for me? No? Then move along."') end
    local id, hour = c.charIdentifier, now() // 3600
    local e = earned[id]
    if not e or e.hour ~= hour then e = { hour = hour, sum = 0 } earned[id] = e end
    local room = math.floor((Config.HourCap - e.sum) / Config.Price)
    if room <= 0 then busy[src] = nil return tell(src, '"I can\'t move any more this hour. Come back later."') end
    local n = math.min(have, room)
    if Inv:subItem(src, 'moonshine', n) == false then busy[src] = nil return end
    local pay = n * Config.Price
    e.sum = e.sum + pay
    c.addCurrency(0, pay)
    tell(src, ('Sold %d jars on the quiet for $%.2f.'):format(n, pay))
    if math.random(100) <= Config.Seen then
        crime(src, Config.SeenPoints, 'selling moonshine')
        tell(src, 'Somebody saw that deal. Word will get around.')
    end
    busy[src] = nil
end)
AddEventHandler('playerDropped', function() busy[source] = nil end)

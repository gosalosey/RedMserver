---------------------------------------------------------------------------
-- Dynamic market: demand[town][good] multiplier. Deliveries lower it, ticks pull it back to the base value
-- with a small random drift, always inside [min, max].
---------------------------------------------------------------------------
Market = {}

local M = Config.Market
local demand = {}      -- [town] = { [good] = value } (only goods that differ from 1.0 or were touched)
local dirty = {}

local function Base(town, good)
    local t = M.demand[town]
    return t and t[good] or 1.0
end

local function Clamp(v) return math.max(M.min, math.min(M.max, v)) end

function Market.Get(town, good)
    if not M.enabled then return 1.0 end
    local t = demand[town]
    local v = t and t[good]
    if v == nil then return Base(town, good) end
    return v
end

local function Set(town, good, v)
    demand[town] = demand[town] or {}
    demand[town][good] = Clamp(v)
    dirty[town] = true
end

-- a delivery of `qty` units of `good` reached `town`
function Market.Delivered(town, good, qty)
    if not M.enabled then return end
    Set(town, good, Market.Get(town, good) - (M.perUnit or 0) * qty)
end

local function Save()
    if not M.persist then return end
    for town in pairs(dirty) do DB.SaveMarket(town, demand[town] or {}) end
    dirty = {}
end

local function Tick()
    for town in pairs(Config.Locations) do
        for good in pairs(Config.Cargo) do
            local cur, base = Market.Get(town, good), Base(town, good)
            local nextV = cur + (base - cur) * (M.recovery or 0.2) + (math.random() * 2 - 1) * (M.drift or 0)
            if math.abs(nextV - cur) > 0.0005 then Set(town, good, nextV) end
        end
    end
    Save()
end

-- whole table for one town: { { good, label, value, base, high } } sorted by value
function Market.Town(town)
    local list = {}
    for good in pairs(Config.Cargo) do
        local v = Market.Get(town, good)
        list[#list + 1] = { good = good, label = FD.CargoLabel(good), value = v, base = Base(town, good), high = v >= M.highAt }
    end
    table.sort(list, function(a, b) return a.value == b.value and a.label < b.label or a.value > b.value end)
    return list
end

-- the best opportunities elsewhere: { { town, label, good, goodLabel, value } }
function Market.Top(except, n)
    local list = {}
    for town in pairs(Config.Locations) do
        if town ~= except then
            for good in pairs(Config.Cargo) do
                local v = Market.Get(town, good)
                if v >= M.highAt then
                    list[#list + 1] = { town = town, label = FD.LocationLabel(town), good = good, goodLabel = FD.CargoLabel(good), value = v }
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.value > b.value end)
    while #list > (n or 6) do table.remove(list) end
    return list
end

function Market.Reset()
    demand, dirty = {}, {}
    if M.persist then
        for town in pairs(Config.Locations) do DB.SaveMarket(town, {}) end
    end
end

CreateThread(function()
    if not M.enabled then return end
    if M.persist then
        for town, t in pairs(DB.LoadMarket()) do
            if Config.Locations[town] then
                demand[town] = {}
                for good, v in pairs(t) do
                    if Config.Cargo[good] and tonumber(v) then demand[town][good] = Clamp(tonumber(v)) end
                end
            end
        end
    end
    while true do
        Wait(math.max(1, M.tickMinutes) * 60000)
        Tick()
    end
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then Save() end
end)

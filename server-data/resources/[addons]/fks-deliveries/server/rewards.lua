---------------------------------------------------------------------------
-- Rewards: the formula, the integrity table, per-hour limits and the actual payment. Server only.
---------------------------------------------------------------------------
Rewards = {}

local R = Config.Contracts.reward
local paidLog = {}     -- [cid] = { { at, amount } } payments in the last hour

-- gross value of a contract when it is generated (market demand frozen at that moment)
function Rewards.Gross(c)
    local cargo = Config.Cargo[c.cargo]
    local km = c.distance / 1000
    local base = km * R.perKm + cargo.value * c.qty * R.cargoValue + cargo.weight * c.qty * R.perWeight

    local dem, total = 0, 0
    for _, s in ipairs(c.stops) do
        dem = dem + Market.Get(s.loc, c.cargo) * s.qty
        total = total + s.qty
    end
    dem = total > 0 and dem / total or 1.0
    c.demand = dem

    local mult = (1 + c.risk * R.risk) * (1 + c.urgency * R.urgency) * (1 + (#c.stops - 1) * R.perStop) * dem
    return math.max(R.min, base * mult)
end

-- the player's own bonuses: level, town reputation of the destinations, chain
function Rewards.Bonus(c, p)
    local rep, total = 0, 0
    for _, s in ipairs(c.stops) do
        rep = rep + FD.CityRepBonus(Prog.CityRep(p, s.loc)) * s.qty
        total = total + s.qty
    end
    rep = total > 0 and rep / total or 0
    return FD.LevelBonus(p.level) + rep + (c.chainBonus or 0)
end

-- what the contract would pay with 100% integrity, for this player
function Rewards.Estimate(c, p)
    local v = c.gross * (1 + Rewards.Bonus(c, p)) * (c.mult or 1.0)
    return math.floor(math.min(R.maxPerContract, math.max(R.min, v)) + 0.5)
end

function Rewards.IntegrityMult(integrity)
    if integrity <= Config.Integrity.failAt then return 0 end
    for _, row in ipairs(Config.Integrity.rewardTable) do
        if integrity >= row.min then return row.mult end
    end
    return 0
end

local function HourTotal(cid)
    local log, now, sum = paidLog[cid] or {}, os.time(), 0
    local keep = {}
    for _, e in ipairs(log) do
        if now - e.at < 3600 then keep[#keep + 1] = e sum = sum + e.amount end
    end
    paidLog[cid] = keep
    return sum
end

-- pays `amount` in cash respecting the hourly limit; returns what was really paid
function Rewards.Pay(src, pl, amount, reason)
    amount = math.floor(amount + 0.5)
    if amount <= 0 or not pl then return 0 end
    local cid = tostring(pl.cid)
    local room = R.maxPerHour - HourTotal(cid)
    if room <= 0 then
        Security.Flag(src, 'hourly_limit', { wanted = amount })
        return 0
    end
    if amount > room then
        Security.Flag(src, 'hourly_limit', { wanted = amount, paid = room })
        amount = room
    end
    pl.add('cash', amount, reason or 'fks-deliveries')
    table.insert(paidLog[cid], { at = os.time(), amount = amount })
    return amount
end

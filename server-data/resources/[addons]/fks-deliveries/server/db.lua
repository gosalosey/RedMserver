---------------------------------------------------------------------------
-- Database. Tables are created on start (sql/install.sql has the same statements for manual installs).
-- Queries: one SELECT when a character first opens a company / takes a contract (then cached),
-- one UPSERT when a contract ends, one per town on market ticks (only with Config.Market.persist).
---------------------------------------------------------------------------
DB = { ready = false }

CreateThread(function()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `fks_deliveries_players` (
            `cid`        VARCHAR(60) NOT NULL,
            `xp`         INT UNSIGNED NOT NULL DEFAULT 0,
            `level`      SMALLINT UNSIGNED NOT NULL DEFAULT 1,
            `completed`  INT UNSIGNED NOT NULL DEFAULT 0,
            `failed`     INT UNSIGNED NOT NULL DEFAULT 0,
            `earned`     BIGINT UNSIGNED NOT NULL DEFAULT 0,
            `distance`   BIGINT UNSIGNED NOT NULL DEFAULT 0,
            `city_rep`   TEXT NULL,
            `stats`      TEXT NULL,
            `updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
            PRIMARY KEY (`cid`),
            KEY `idx_level` (`level`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS `fks_deliveries_market` (
            `city`       VARCHAR(40) NOT NULL,
            `demand`     TEXT NOT NULL,
            `updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
            PRIMARY KEY (`city`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
    ]])
    DB.ready = true
end)

function DB.Wait()
    local t = GetGameTimer() + 15000
    while not DB.ready and GetGameTimer() < t do Wait(100) end
    return DB.ready
end

local function Decode(s)
    if not s or s == '' then return {} end
    local ok, v = pcall(json.decode, s)
    return ok and type(v) == 'table' and v or {}
end

function DB.LoadPlayer(cid)
    DB.Wait()
    local row = MySQL.single.await('SELECT * FROM `fks_deliveries_players` WHERE `cid` = ?', { cid })
    if not row then return nil end
    row.city_rep = Decode(row.city_rep)
    row.stats = Decode(row.stats)
    return row
end

function DB.SavePlayer(p)
    MySQL.insert([[
        INSERT INTO `fks_deliveries_players` (`cid`, `xp`, `level`, `completed`, `failed`, `earned`, `distance`, `city_rep`, `stats`, `updated_at`)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON DUPLICATE KEY UPDATE `xp` = VALUES(`xp`), `level` = VALUES(`level`), `completed` = VALUES(`completed`),
            `failed` = VALUES(`failed`), `earned` = VALUES(`earned`), `distance` = VALUES(`distance`),
            `city_rep` = VALUES(`city_rep`), `stats` = VALUES(`stats`), `updated_at` = VALUES(`updated_at`)
    ]], { p.cid, p.xp, p.level, p.completed, p.failed, p.earned, math.floor(p.distance), json.encode(p.city_rep), json.encode(p.stats), os.time() })
end

function DB.DeletePlayer(cid)
    MySQL.update('DELETE FROM `fks_deliveries_players` WHERE `cid` = ?', { cid })
end

function DB.LoadMarket()
    DB.Wait()
    local rows = MySQL.query.await('SELECT `city`, `demand` FROM `fks_deliveries_market`') or {}
    local out = {}
    for _, r in ipairs(rows) do out[r.city] = Decode(r.demand) end
    return out
end

function DB.SaveMarket(city, demand)
    MySQL.insert('INSERT INTO `fks_deliveries_market` (`city`, `demand`, `updated_at`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `demand` = VALUES(`demand`), `updated_at` = VALUES(`updated_at`)',
        { city, json.encode(demand), os.time() })
end

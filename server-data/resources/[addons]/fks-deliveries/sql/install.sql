-- fks-deliveries · database
-- The resource creates these tables on start (server/db.lua). Import this file only if your database user
-- cannot create tables.

-- Career per character. cid = VORP charIdentifier / RSG citizenid (fks-core Bridge.GetPlayer().cid)
CREATE TABLE IF NOT EXISTS `fks_deliveries_players` (
    `cid`        VARCHAR(60) NOT NULL,
    `xp`         INT UNSIGNED NOT NULL DEFAULT 0,
    `level`      SMALLINT UNSIGNED NOT NULL DEFAULT 1,
    `completed`  INT UNSIGNED NOT NULL DEFAULT 0,
    `failed`     INT UNSIGNED NOT NULL DEFAULT 0,
    `earned`     BIGINT UNSIGNED NOT NULL DEFAULT 0,      -- dollars
    `distance`   BIGINT UNSIGNED NOT NULL DEFAULT 0,      -- metres
    `city_rep`   TEXT NULL,                                -- JSON { town = points }
    `stats`      TEXT NULL,                                -- JSON { wagon, boat, events, best_chain }
    `updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`cid`),
    KEY `idx_level` (`level`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Market demand per town (only used with Config.Market.persist = true)
CREATE TABLE IF NOT EXISTS `fks_deliveries_market` (
    `city`       VARCHAR(40) NOT NULL,
    `demand`     TEXT NOT NULL,                            -- JSON { good = multiplier }
    `updated_at` INT UNSIGNED NOT NULL DEFAULT 0,
    PRIMARY KEY (`city`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Active deliveries are not stored: they live in server memory. A restart ends them, removes the vehicles and
-- gives the deposits back to the players online (see README, "Restarts and disconnects").

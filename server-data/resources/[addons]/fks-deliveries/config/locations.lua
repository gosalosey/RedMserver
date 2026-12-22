---------------------------------------------------------------------------
-- Delivery locations (towns). Contracts start and end here.
--
--   label   name shown everywhere (nil = translated location_<id> from locales/)
--   coords  land delivery zone (vector3): where the wagon stops to unload. Must be reachable by a wagon.
--   radius  size of the delivery zone (metres)
--   dock    OPTIONAL water delivery zone (vector3) for boats: in the water, right next to a pier (the player gets
--           off and unloads standing within Config.Missions.workDistance of the boat). Without it the town gets
--           no maritime contracts.
--   dockRadius  size of the water zone (default 15)
--   pier    OPTIONAL vector3 ON THE PIER next to the dock: with the boat moored at the dock, the player unloads
--           standing here, on land (Config.Missions.pierRadius). Also the loading spot of a chained boat contract
--           that starts in this town. nil = the player unloads standing next to the boat.
--
-- All points were taken in game with /deliveries_coords.
---------------------------------------------------------------------------
Config.Locations = {
    blackwater = {
        coords = vector3(-748.47, -1234.53, 43.33),
        radius = 10.0,
        dock = vector3(-686.82, -1247.48, 40.2),      -- Flat Iron Lake
        pier = nil,          -- vector3 on the pier next to the dock (/deliveries_coords)
    },
    valentine = {
        coords = vector3(-192.14, 643.06, 113.36),
        radius = 10.0,
    },
    strawberry = {
        coords = vector3(-1782.02, -438.88, 155.17),
        radius = 10.0,
    },
    rhodes = {
        coords = vector3(1411.12, -1310.12, 77.65),
        radius = 10.0,
    },
    saintdenis = {
        coords = vector3(2536.59, -1496.38, 45.97),
        radius = 10.0,
        dock = vector3(2520.25, -1568.26, 40.22),
        pier = vector3(2524.66, -1568.21, 45.96),   -- same pier as the company boatLoad
    },
    annesburg = {
        coords = vector3(2973.51, 1398.79, 44.17),
        radius = 10.0,
        dock = vector3(3036.8, 1367.82, 40.22),
        pier = nil,          -- vector3 on the pier next to the dock (/deliveries_coords)
    },
    emerald = {
        coords = vector3(1387.12, 311.59, 87.84),
        radius = 10.0,
    },
    armadillo = {
        coords = vector3(-3723.89, -2592.28, -13.55),
        radius = 10.0,
    },
    tumbleweed = {
        coords = vector3(-5538.21, -2938.45, -1.74),
        radius = 10.0,
    },
    vanhorn = {
        coords = vector3(2973.08, 478.38, 47.06),
        radius = 10.0,
        dock = vector3(3007.35, 474.04, 40.26),
        pier = nil,          -- vector3 on the pier next to the dock (/deliveries_coords)
    },
}

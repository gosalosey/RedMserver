Config = {}

-- ============================================================
--  Bounty Hunting - story-mode style bounties for VORP
-- ============================================================

Config.PostersPerBoard   = 3          -- wanted posters pinned on each board
Config.RefreshMinutes    = 30         -- new posters every X minutes (taken ones come back after this too)
Config.TimeLimitMinutes  = 45         -- bounty expires if not handed in by then
Config.SearchRadius      = 120.0      -- size of the yellow search circle on the map
Config.SpawnDistance     = 260.0      -- target appears when you get this close to the hideout
Config.SpotDistance      = 45.0       -- target "spots" you (and reacts) at this distance
Config.EscapeDistance    = 380.0      -- a live, un-tied target this far from you for EscapeSeconds escapes
Config.EscapeSeconds     = 15
Config.HandInDistance    = 20.0       -- you and the bounty must be this close to the sheriff's board
Config.DeadRewardFactor  = 0.5        -- dead bounties pay this share of the reward (story mode: "Dead or Alive" but less for dead)
Config.BoardDistance     = 2.0        -- how close to stand to read the board
Config.ShowBoardBlips    = true

-- Hunting as a posse (needs sb_posse): when a member takes a poster the whole posse is on the hunt.
Config.Posse = {
    bonusPerRider = 0.25,    -- the sheriff pays this much more for every extra rider; the total is split evenly
    shareDistance = 250.0,   -- only riders this close to the sheriff's board at the hand-in are paid
    extraGang     = 1,       -- this many more gunmen for every extra rider ...
    maxGang       = 8,       -- ... up to this many in all
    nearTarget    = 300.0,   -- a rider this close to the target can keep the hunt going when another dies or falls behind
}

-- reward ranges (cash). Gang size and behaviour push the price up.
-- gold: a little gold on top (in gold bars, like the gold the bank keeps); dead pays DeadRewardFactor of it too,
-- and a posse splits it like the cash.
Config.Tiers = {
    { label = "Petty",     min = 15,  max = 35,  gold = 0.10, gang = { 0, 0 }, weight = 40 },
    { label = "Wanted",    min = 35,  max = 75,  gold = 0.25, gang = { 1, 2 }, weight = 40 },
    { label = "Notorious", min = 75,  max = 160, gold = 0.50, gang = { 2, 4 }, weight = 20 },
}

-- how a target reacts when they spot you (chance weights)
Config.Behaviours = {
    flee      = 45,   -- runs for it
    fight     = 35,   -- draws on you (gang joins in)
    surrender = 20,   -- puts their hands up if you get close and aim at them
}

Config.TargetModels = {
    "g_m_m_unibanditos_01", "g_m_m_unicriminals_01", "g_m_m_unicriminals_02",
    "g_m_m_uniduster_01", "g_m_m_uniduster_02", "g_m_m_uniduster_03",
    "g_m_m_unimountainmen_01", "g_m_m_uniswamp_01", "g_m_y_uniexconfeds_01",
    "g_m_m_unigrays_01", "g_m_m_uniinbred_01",
}
Config.GangWeapons = { "WEAPON_REVOLVER_CATTLEMAN", "WEAPON_REPEATER_CARBINE", "WEAPON_PISTOL_VOLCANIC", "WEAPON_SHOTGUN_DOUBLEBARREL" }
Config.IdleScenarios = { "WORLD_HUMAN_SMOKE", "WORLD_HUMAN_SIT_GROUND_COFFEE_DRINK", "WORLD_HUMAN_SIT_DRINK", "WORLD_HUMAN_CROUCH_INSPECT" }

-- Sheriff bounty boards. Coordinates are the real board positions from the game map (mp005_*_bountyboard).
-- imap = board model to load (the map only loads Valentine's by default).
Config.Boards = {
    Valentine      = { label = "Valentine",       x = -272.50,  y = 805.19,   z = 120.16, imap = 886997475, office = vector3(-277.73, 804.84, 119.38) },
    Strawberry     = { label = "Strawberry",      x = -1802.40, y = -358.80,  z = 163.96, imap = -1019371157, office = vector3(-1807.03, -348.47, 164.65) },
    Blackwater     = { label = "Blackwater",      x = -767.01,  y = -1261.62, z = 44.33,  imap = -1293161516, office = vector3(-752.53, -1266.1, 43.43) },
    Rhodes         = { label = "Rhodes",          x = 1353.71,  y = -1303.92, z = 77.64,  imap = 1817836578, office = vector3(1354.9, -1306.85, 76.94) },
    SaintDenis     = { label = "Saint Denis",     x = 2514.29,  y = -1319.93, z = 48.75,  imap = -226455701, office = vector3(2510.0, -1318.0, 48.53) },
    Annesburg      = { label = "Annesburg",       x = 2912.98,  y = 1306.24,  z = 44.71,  imap = 1570947227, office = vector3(2916.59, 1317.09, 44.35) },
    VanHorn        = { label = "Van Horn",        x = 2983.36,  y = 570.90,   z = 45.46,  imap = -428652579 },
    EmeraldStation = { label = "Emerald Station", x = 1519.74,  y = 441.25,   z = 91.52,  imap = -214604861 },
    Wallace        = { label = "Wallace Station", x = -1293.81, y = 397.51,   z = 94.37,  imap = -605257184 },
    Riggs          = { label = "Riggs Station",   x = -1092.68, y = -578.70,  z = 83.14,  imap = 1418611013 },
    Armadillo      = { label = "Armadillo",       x = -3623.05, y = -2599.21, z = -13.04, imap = 59120723, office = vector3(-3610.4, -2599.16, -13.88) },
    Tumbleweed     = { label = "Tumbleweed",      x = -5525.95, y = -2926.90, z = -1.20,  imap = 1296658155, office = vector3(-5531.39, -2935.31, -1.91) },
    Benedict       = { label = "Benedict Point",  x = -5225.82, y = -3477.25, z = -19.70, imap = -1975145165 },
}
Config.HideoutRange = 2400.0 -- a board offers hideouts within this distance

-- Hideouts: real camps, shacks and cabins from the game map (vorp_imapviewtool data).
Config.Hideouts = {
    { x = -2133.42, y = -1794.11, z = 142.35 }, -- abandonedcamp_talltrees (Blackwater)
    { x = 1894.61, y = -743.06, z = 41.52 }, -- amb_camp_bay_squat_macomb (Rhodes)
    { x = 2040.78, y = -1639.40, z = 41.37 }, -- amb_camp_bay_story_copperhead (SaintDenis)
    { x = 2073.67, y = -407.98, z = 44.76 }, -- amb_camp_bay_story_specter (SaintDenis)
    { x = -2126.09, y = -567.35, z = 138.10 }, -- AMB_CAMP_BGV_006 (Strawberry)
    { x = -1469.43, y = -482.91, z = 130.57 }, -- AMB_CAMP_BGV_BASKET (Strawberry)
    { x = -2215.78, y = -297.08, z = 177.38 }, -- AMB_CAMP_BGV_DEAD01 (Strawberry)
    { x = -771.02, y = -956.09, z = 57.85 }, -- AMB_CAMP_BGV_EXPLR01 (Blackwater)
    { x = -1913.63, y = -1082.72, z = 76.08 }, -- AMB_CAMP_BGV_GLAMP01 (Strawberry)
    { x = -2750.80, y = -318.14, z = 147.02 }, -- AMB_CAMP_BGV_GOLD01 (Strawberry)
    { x = -1670.62, y = 296.17, z = 106.70 }, -- AMB_CAMP_BGV_HUNT01 (Wallace)
    { x = -2453.96, y = -262.62, z = 168.99 }, -- amb_camp_bgv_Mount_View_1 (Strawberry)
    { x = -1234.41, y = -87.73, z = 84.82 }, -- amb_camp_bgv_Mount_View_2 (Wallace)
    { x = -567.93, y = 144.73, z = 44.83 }, -- amb_camp_bgv_robbery (Valentine)
    { x = -2072.80, y = -1424.29, z = 126.32 }, -- amb_camp_bgv_skinners (Strawberry)
    { x = -1586.05, y = -697.55, z = 135.35 }, -- amb_camp_bgv_trap01 (Strawberry)
    { x = -2724.94, y = 165.78, z = 159.48 }, -- AMB_CAMP_BGV_WAGON01 (Strawberry)
    { x = 797.38, y = 1511.24, z = 204.83 }, -- amb_camp_gre_story_hunter (Valentine)
    { x = 712.79, y = 1882.34, z = 239.11 }, -- amb_camp_gre_story_treasure (Valentine)
    { x = -1232.92, y = -930.06, z = 69.25 }, -- amb_camp_grt_story_manzanita (Riggs)
    { x = -1597.20, y = 1120.05, z = 273.91 }, -- amb_camp_grz_finale2 (Wallace)
    { x = -1967.81, y = -2707.99, z = 67.30 }, -- amb_camp_hen_story_harlow (Armadillo)
    { x = -332.83, y = 186.00, z = 63.44 }, -- amb_camp_hrt_agro (Valentine)
    { x = 495.75, y = -294.93, z = 143.79 }, -- amb_camp_hrt_story_cannibal (EmeraldStation)
    { x = -701.37, y = -465.58, z = 41.73 }, -- amb_camp_hrt_story_chelonian (Riggs)
    { x = 1851.28, y = 170.14, z = 98.91 }, -- amb_camp_roa_creep01 (EmeraldStation)
    { x = 2366.62, y = 1589.21, z = 86.51 }, -- amb_camp_roa_rc_calloway (Annesburg)
    { x = 1845.96, y = 936.90, z = 120.63 }, -- amb_camp_roa_story_pigfarm (EmeraldStation)
    { x = 2377.19, y = 1072.50, z = 85.16 }, -- amb_camp_roa_story_princess (Annesburg)
    { x = 2470.67, y = 111.99, z = 45.67 }, -- amb_camp_roa_story_rhodes (VanHorn)
    { x = 718.63, y = -1436.18, z = 46.43 }, -- amb_camp_scm_story_murfee (Rhodes)
    { x = 2075.07, y = 1003.42, z = 112.58 }, -- amb_camps_roa_00 (EmeraldStation)
    { x = -2255.62, y = -1915.48, z = 117.11 }, -- amb_camps_tal_00 (Armadillo)
    { x = -2004.54, y = -1165.63, z = 100.03 }, -- amb_camp_tal_story_emranch (Strawberry)
    { x = -1667.51, y = -1339.90, z = 84.60 }, -- bee_01_camp (Blackwater)
    { x = -2459.88, y = 841.23, z = 146.85 }, -- big_01__interior_shack_bv_int_milo_ (Wallace)
    { x = -1412.44, y = -2671.54, z = 43.38 }, -- bpl_01_interior_bpl_swampcabin_int_milo_ (Blackwater)
    { x = 1336.62, y = -2294.65, z = 50.33 }, -- cat_01__interior_cat_shack01_int_milo_ (Rhodes)
    { x = -397.03, y = 1729.40, z = 218.11 }, -- che_01__interior_che_cabin1_milo_ (Valentine)
    { x = -1352.70, y = 2441.74, z = 310.82 }, -- col_01__interior_col_cabin_int_milo_ (Valentine)
    { x = 673.77, y = -1255.15, z = 43.46 }, -- dewclm_p_camp_02 (Rhodes)
    { x = -1596.60, y = 1838.83, z = 299.22 }, -- dis_grz_00_frozencamp01 (Wallace)
    { x = -972.60, y = 2664.90, z = 320.18 }, -- dis_grz_00_frozencamp02 (Valentine)
    { x = -1219.95, y = 2098.50, z = 339.96 }, -- dis_grz_00_frozencamp04 (Valentine)
    { x = -1961.72, y = 2159.28, z = 328.43 }, -- grishkg2_01__interior_gri_g2_shack_int_milo_ (Wallace)
    { x = -2532.09, y = 1174.29, z = 226.92 }, -- her_01_interior_but_shack_int_milo_ (Wallace)
    { x = 880.69, y = 418.42, z = 111.82 }, -- hrt_camp_hunting2 (EmeraldStation)
    { x = -132.00, y = -33.56, z = 96.16 }, -- hso_p_camp_02 (Valentine)
    { x = 890.00, y = 1273.03, z = 235.02 }, -- k_11_p_chelonian_camp (EmeraldStation)
    { x = 1185.42, y = -101.51, z = 94.92 }, -- kud_01_interior_shack_urr_int_milo_ (EmeraldStation)
    { x = 2253.51, y = -789.48, z = 46.17 }, -- lak_01__interior_lak_hideout_int_milo_ (SaintDenis)
    { x = -3400.68, y = -3305.40, z = -4.01 }, -- ldj_01_interior_ldj_shack01_int_milo_ (Armadillo)
    { x = 1622.92, y = -362.75, z = 77.16 }, -- lnn_01__interior_lnn_lonnie_shack_int_milo_ (EmeraldStation)
    { x = -547.52, y = 391.18, z = 87.72 }, -- m_08_odr3_camp (Valentine)
    { x = -1491.64, y = 1249.22, z = 314.91 }, -- mic_hid_interior_mic_hideout_int_milo_ (Wallace)
    { x = -1810.68, y = -867.42, z = 106.63 }, -- mp004_campdef_bgv_two_rocks (Strawberry)
    { x = 2274.80, y = -375.13, z = 42.75 }, -- mp004_campdef_bluewater (SaintDenis)
    { x = -5908.04, y = -3030.32, z = 1.78 }, -- mp004_campdef_gap_breach (Tumbleweed)
    { x = -5690.13, y = -3358.70, z = -22.16 }, -- mp004_campdef_gap_ridge (Tumbleweed)
    { x = -1399.88, y = -1078.45, z = 76.98 }, -- mp004_campdef_grt_plains (Riggs)
    { x = -2561.20, y = -2865.05, z = 71.75 }, -- mp004_campdef_hennigans (Armadillo)
    { x = 123.53, y = 415.05, z = 137.20 }, -- mp004_campdef_hrt_hilltop (Valentine)
    { x = -2547.84, y = 557.32, z = 141.66 }, -- mp004_campdef_little_creek (Strawberry)
    { x = 752.96, y = -919.15, z = 51.87 }, -- mp004_campdef_radleys (Rhodes)
    { x = 903.74, y = -383.56, z = 89.86 }, -- n_11p_blackwhite_setupcamp (Rhodes)
    { x = 2370.70, y = -862.54, z = 44.80 }, -- new_rur_03_interior_shack_sw_int_milo_ (SaintDenis)
    { x = -2368.56, y = -1324.99, z = 147.66 }, -- p_05p_rcevellynmiller_camp01 (Strawberry)
    { x = -5850.24, y = -3743.91, z = -24.17 }, -- scr_01_interior_scr_shack_int_milo_ (Benedict)
    { x = -1494.57, y = -770.18, z = 107.03 }, -- sea_camp_01_ (Riggs)
    { x = 3027.07, y = 1777.85, z = 85.99 }, -- shack_ai (Annesburg)
    { x = 2091.43, y = -278.93, z = 42.80 }, -- shack_cs (EmeraldStation)
    { x = 1983.60, y = 1193.64, z = 172.98 }, -- shack_cwb (EmeraldStation)
    { x = -155.73, y = 1490.18, z = 116.91 }, -- shack_dr (Valentine)
    { x = -805.25, y = -219.30, z = 138.53 }, -- shack_ds (Riggs)
    { x = -2111.13, y = 1839.04, z = 255.98 }, -- shack_fe2 (Wallace)
    { x = -1021.59, y = 1691.39, z = 243.69 }, -- shack_fe (Valentine)
    { x = 1586.95, y = 2193.13, z = 324.38 }, -- shack_gf (Annesburg)
    { x = -2371.57, y = 473.96, z = 131.68 }, -- shack_hb (Strawberry)
    { x = 1889.83, y = 297.70, z = 78.29 }, -- shack_hf (EmeraldStation)
    { x = 2734.76, y = 1689.50, z = 123.11 }, -- shack_it_01 (Annesburg)
    { x = 2627.96, y = 1696.63, z = 116.43 }, -- shack_it_02 (Annesburg)
    { x = 1462.66, y = 811.17, z = 103.31 }, -- shack_lc (EmeraldStation)
    { x = 2687.83, y = 908.28, z = 92.11 }, -- shack_lon_ (VanHorn)
    { x = 1112.38, y = -976.40, z = 70.03 }, -- shack_lt (Rhodes)
    { x = 2519.29, y = 693.36, z = 77.85 }, -- shack_pl (VanHorn)
    { x = -2172.66, y = -254.51, z = 184.36 }, -- shack_rc (Strawberry)
    { x = 345.29, y = -668.71, z = 43.15 }, -- shack_rf (Rhodes)
    { x = -689.84, y = 1043.59, z = 136.11 }, -- shack_sc (Valentine)
    { x = 1709.04, y = -1003.34, z = 44.13 }, -- shack_sk2 (Rhodes)
    { x = 1388.80, y = -2082.57, z = 53.52 }, -- shack_sp (Rhodes)
    { x = 1897.55, y = -1863.38, z = 44.26 }, -- sha_ext_shutters_normal (Rhodes)
    { x = -62.74, y = 1237.73, z = 172.49 }, -- six_01__interior_six_cabin_int_milo_ (Valentine)
    { x = -1810.84, y = -2393.10, z = 44.37 }, -- swc_01_interior_swc_shack01_int_milo_ (Blackwater)
    { x = -3958.30, y = -2125.16, z = -3.47 }, -- twi_01_interior_twi_shack01_int_milo_ (Armadillo)
    { x = -3552.31, y = -3009.69, z = 13.17 }, -- ven_01_interior_ven_shack01_int_milo_ (Armadillo)
    { x = -1817.66, y = 659.47, z = 133.23 }, -- wat_01__interior_wat_cabin_int_milo_ (Wallace)
}

Config.FirstNames = { "Jebediah","Silas","Ezekiel","Cornelius","Amos","Thaddeus","Josiah","Ephraim","Obadiah","Lemuel","Virgil","Hiram","Elias","Rufus","Clement","Wendell","Otis","Abner","Cyrus","Luther","Mordecai","Barnabas","Ambrose","Isaiah","Gideon","Augustus","Percival","Leland","Roscoe","Tobias" }
Config.LastNames  = { "Hollister","Crane","McAllister","Pruitt","Doyle","Whitlock","Granger","Bellamy","Thorne","Haskell","Cobb","Merritt","Stroud","Vance","Pickett","Rourke","Garrity","Baines","Calloway","Fenwick","Lyle","Mabry","Kincaid","Ostrander","Rudd","Sloane","Tolliver","Weathers","Yancey","Draper" }
Config.Crimes = {
    "Horse Theft", "Murder", "Armed Robbery", "Cattle Rustling", "Train Robbery",
    "Arson", "Grave Robbing", "Assault on a Lawman", "Bank Fraud", "Moonshining",
    "Kidnapping", "Escaping Custody", "Stagecoach Robbery", "Counterfeiting", "Manslaughter",
}

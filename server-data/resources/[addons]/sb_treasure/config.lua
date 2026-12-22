-- Treasure maps: found now and then while mining, chopping, panning or hunting. Read the clue, ride out, dig.
Config = {}
Config.DigReach   = 4.0     -- metres from the spot to dig (G)
Config.DigSeconds = 9
Config.Warm       = 40.0    -- this close and the ground starts to look disturbed

-- what a chest holds: { item or 'cash' / 'gold', chance in 100, from, to }
Config.Loot = {
    { 'cash', 100, 15, 60 },
    { 'gold', 30, 1, 1 },
    { 'quartz', 30, 1, 3 },
    { 'emerald', 8, 1, 1 },
    { 'diamond', 2, 1, 1 },
    { 'treasure_map', 6, 1, 1 },
}

-- the map is drawn from a real camp, shack or cabin (same list as sb_bounties); the chest lies a short walk from it
Config.Camps = {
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
Config.Towns = {
    { name = "Valentine", x = -272.50, y = 805.19 },
    { name = "Strawberry", x = -1802.40, y = -358.80 },
    { name = "Blackwater", x = -767.01, y = -1261.62 },
    { name = "Rhodes", x = 1353.71, y = -1303.92 },
    { name = "Saint Denis", x = 2514.29, y = -1319.93 },
    { name = "Annesburg", x = 2912.98, y = 1306.24 },
    { name = "Van Horn", x = 2983.36, y = 570.90 },
    { name = "Emerald Station", x = 1519.74, y = 441.25 },
    { name = "Wallace Station", x = -1293.81, y = 397.51 },
    { name = "Riggs Station", x = -1092.68, y = -578.70 },
    { name = "Armadillo", x = -3623.05, y = -2599.21 },
    { name = "Tumbleweed", x = -5525.95, y = -2926.90 },
    { name = "Benedict Point", x = -5225.82, y = -3477.25 }
}

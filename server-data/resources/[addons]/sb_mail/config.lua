-- Mail job: take five parcels from a post office and carry them to people's doors. The places are those of the old vorp_postman.
Config = {}
Config.Key     = 0x5A      -- Z
Config.Keyname = 'Z'
Config.Parcels = 5         -- in one round
Config.Reach   = 3.0       -- metres from the counter, the cart or the address
Config.Base    = 0.75      -- dollars for a parcel
Config.PerKm   = 1.50      -- and this much more for every kilometre from the last stop
Config.MaxPay  = 2.50      -- most for one parcel
Config.Return  = 1.50      -- for bringing the cart back
Config.HourCap = 40.00     -- most a character can earn from mail in an hour
Config.Rest    = 60        -- seconds between rounds
Config.Minutes = 45        -- to finish a round
Config.TopSpeed = 16.0     -- metres a second: parcels that arrive faster than this are not paid
Config.Cart    = 'cart06'
Config.Parcel  = 'p_crate03x'
Config.Clerk   = 'A_M_M_MIDDLESDTOWNFOLK_01'

Config.Offices = {
    { name = 'Valentine', at = vector3(-174.41, 633.3, 114.09), clerk = vector4(-175.44, 631.87, 113.09, 322.36), cart = vector4(-195.84, 639.74, 113.22, 328.75), stops = {
        { name = "the widow's house", at = vector3(-262.92, 762.13, 118.15) },
        { name = "the sheriff's office", at = vector3(-277.82, 806.02, 119.38) },
        { name = "the bank", at = vector3(-304.94, 775.13, 118.7) },
        { name = "the stable", at = vector3(-366.58, 788.99, 116.17) },
        { name = "the clothing store", at = vector3(-328.76, 773.77, 117.44) },
        { name = "the general store", at = vector3(-324.1, 801.55, 117.88) },
        { name = "the doctor's office", at = vector3(-286.25, 804.75, 119.39) },
        { name = "the saloon", at = vector3(-311.58, 805.84, 118.98) },
    } },
    { name = 'Saint Denis', at = vector3(2749.67, -1399.63, 46.19), clerk = vector4(2748.83, -1398.31, 45.18, 207.64), cart = vector4(2748.8, -1406.3, 46.1, 120.21), stops = {
        { name = "the gun shop", at = vector3(2719.1, -1285.09, 49.63) },
        { name = "the barbershop", at = vector3(2656.91, -1179.12, 53.28) },
        { name = "the clothing store", at = vector3(2551.37, -1169.51, 53.68) },
        { name = "the stable", at = vector3(2509.31, -1460.54, 46.32) },
        { name = "the general store", at = vector3(2827.11, -1316.9, 46.76) },
        { name = "the doctor's office", at = vector3(2719.31, -1229.38, 50.37) },
        { name = "the butcher", at = vector3(2832.36, -1227.74, 47.66) },
        { name = "the saloon", at = vector3(2632.93, -1225.34, 53.38) },
    } },
    { name = 'Strawberry', at = vector3(-1765.2, -384.01, 157.74), clerk = vector4(-1763.48, -385.18, 156.75, 54.99), cart = vector4(-1752.8, -407.96, 155.38, 341.0), stops = {
        { name = "the jail", at = vector3(-1812.74, -353.72, 164.65) },
        { name = "the widow's house", at = vector3(-1837.45, -418.93, 161.66) },
        { name = "the hunter's house", at = vector3(-1772.29, -431.75, 155.23) },
        { name = "the stable", at = vector3(-1818.74, -563.32, 156.06) },
        { name = "the general store", at = vector3(-1794.93, -384.95, 159.37) },
        { name = "the doctor's office", at = vector3(-1806.21, -431.72, 158.83) },
        { name = "the butcher", at = vector3(-1750.24, -392.45, 156.31) },
        { name = "the welcome center", at = vector3(-1812.6, -372.02, 162.9) },
    } },
    { name = 'Annesburg', at = vector3(2931.16, 1283.15, 43.66), clerk = vector4(2933.17, 1282.53, 43.66, 69.94), cart = vector4(2926.18, 1290.76, 43.56, 343.7), stops = {
        { name = "the sheriff's office", at = vector3(2907.97, 1310.0, 44.02) },
        { name = "the worker's house", at = vector3(2902.39, 1377.69, 53.55) },
        { name = "the office", at = vector3(2921.91, 1377.79, 55.24) },
        { name = "the pier", at = vector3(3020.16, 1352.33, 41.74) },
        { name = "the general store", at = vector3(2931.63, 1365.69, 44.2) },
        { name = "the mine entrance", at = vector3(2745.83, 1411.81, 97.83) },
        { name = "the gun shop", at = vector3(2943.39, 1318.64, 43.83) },
        { name = "the blacksmith", at = vector3(2877.71, 1366.91, 61.96) },
    } },
    { name = 'Armadillo', at = vector3(-3729.01, -2603.13, -13.92), clerk = vector4(-3729.1, -2601.12, -12.94, 177.52), cart = vector4(-3721.3, -2617.73, -14.39, 274.5), stops = {
        { name = "the widow's house", at = vector3(-3621.53, -2612.85, -14.6) },
        { name = "the sheriff's office", at = vector3(-3622.66, -2600.87, -14.35) },
        { name = "the bank", at = vector3(-3662.62, -2623.25, -14.56) },
        { name = "the cemetery", at = vector3(-3309.67, -2854.24, -7.08) },
        { name = "the church", at = vector3(-3610.45, -2643.2, -11.65) },
        { name = "the general store", at = vector3(-3689.43, -2629.58, -14.39) },
        { name = "the blacksmith", at = vector3(-3683.82, -2564.53, -14.55) },
        { name = "the saloon", at = vector3(-3707.57, -2592.56, -14.3) },
    } },
    { name = 'Blackwater', at = vector3(-875.4, -1328.96, 42.96), clerk = vector4(-875.15, -1326.81, 42.97, 180.06), cart = vector4(-875.53, -1346.85, 42.3, 268.43), stops = {
        { name = "the pier", at = vector3(-682.89, -1242.92, 42.12) },
        { name = "the barbershop", at = vector3(-812.29, -1369.0, 42.76) },
        { name = "the clothing store", at = vector3(-767.2, -1291.89, 42.85) },
        { name = "the stable", at = vector3(-871.06, -1369.59, 42.54) },
        { name = "the general store", at = vector3(-788.07, -1325.96, 42.9) },
        { name = "the church", at = vector3(-974.55, -1179.43, 57.39) },
        { name = "the widow's house", at = vector3(-965.58, -1253.02, 53.0) },
        { name = "the camp", at = vector3(-935.16, -1395.31, 49.66) },
        { name = "the worker's house", at = vector3(-908.39, -1345.17, 44.57) },
        { name = "the nice house", at = vector3(-878.21, -1643.13, 68.17) },
        { name = "the two-story house", at = vector3(-812.52, -1502.17, 62.51) },
        { name = "the bank", at = vector3(-816.81, -1278.16, 42.66) },
        { name = "the saloon", at = vector3(-818.32, -1314.77, 42.68) },
    } },
    { name = 'Rhodes', at = vector3(1225.1, -1293.63, 75.91), clerk = vector4(1226.84, -1295.18, 75.91, 45.33), cart = vector4(1215.48, -1282.48, 75.62, 311.42), stops = {
        { name = "the widow's house", at = vector3(1424.05, -1138.77, 75.04) },
        { name = "the worker's house", at = vector3(1297.15, -1144.67, 81.21) },
        { name = "the church", at = vector3(1290.64, -1232.24, 81.58) },
        { name = "the sheriff's office", at = vector3(1360.48, -1298.34, 76.77) },
        { name = "the bank", at = vector3(1291.99, -1297.14, 76.07) },
        { name = "the nice house", at = vector3(1431.55, -1371.26, 80.76) },
        { name = "the gun shop", at = vector3(1328.11, -1325.86, 76.94) },
        { name = "the general store", at = vector3(1324.77, -1291.74, 76.02) },
        { name = "the doctor's office", at = vector3(1369.34, -1310.74, 76.97) },
        { name = "the camp", at = vector3(1510.53, -1479.32, 71.16) },
        { name = "Gray Woolen Mill", at = vector3(1429.27, -1277.89, 77.07) },
        { name = "the Parlour House", at = vector3(1338.18, -1378.81, 79.5) },
    } },
}

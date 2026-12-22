Config = {}

Config.From, Config.Till = 20, 5     -- game hours: 8 in the evening until 5 in the morning
Config.Cooldown = 120                -- seconds before the same player can go again
Config.Notice = 4                    -- seconds inside before one of the girls comes over
Config.Again = 240                   -- seconds after a "not tonight" before another one tries her luck
Config.Lines = { 'Looking for a good time, cowboy?', 'Lonely tonight, handsome?', 'Buy a girl some company, mister?',
    'You look like you could use some cheering up.', 'Care to spend a little time with me upstairs?' }
Config.Debug = true                  -- writes to the player's own game log where it put her

-- seed = somewhere on the saloon floor: she takes the nearest free spot. An admin can stand somewhere and
--        type /saloonspot to move her there (kept in spots.json).
-- doors = the rooms she may take you to. up = false: one floor only, so it is a back room
Config.Saloons = {
    smithfield = { label = 'Smithfield\'s Saloon', price = 12, model = 'a_f_m_valprostitute_01', names = { 'Anastasia', 'Clara', 'Josephine' }, up = true,
        seed = vector3(-308.4, 803.5, 118.0), doors = { vector3(-307.3, 802.4, 121.0), vector3(-313.0, 801.4, 121.0), vector3(-314.8, 818.2, 121.0), vector3(-307.5, 819.2, 121.0) } },
    keane = { label = 'Keane\'s Saloon', price = 8, model = 'a_f_m_valprostitute_01', names = { 'Dolly', 'Mabel', 'Ruth' }, up = false,
        seed = vector3(-241.6, 769.9, 117.1), doors = { vector3(-239.0, 774.2, 117.1), vector3(-243.7, 765.0, 117.1) } },
    rhodes = { label = 'Rhodes Parlour House', price = 12, model = 'a_f_m_rhdprostitute_01', names = { 'Georgia', 'Savannah', 'Lottie' }, up = true,
        seed = vector3(1342.4, -1374.6, 79.5), doors = { vector3(1338.9, -1380.1, 83.3) } },
    bastille = { label = 'La Bastille', price = 20, model = 'a_f_m_sdfancywhore_01', names = { 'Colette', 'Vivienne', 'Margaux' }, up = true,
        seed = vector3(2634.0, -1227.1, 52.4), doors = { vector3(2631.9, -1224.4, 58.6), vector3(2634.7, -1225.0, 58.6) } },
    doyles = { label = 'Doyle\'s Tavern', price = 10, model = 'a_f_m_nbxwhore_01', names = { 'Nell', 'Odette', 'Bridget' }, up = false,
        seed = vector3(2798.8, -1169.1, 46.9), doors = { vector3(2801.3, -1169.1, 46.9), vector3(2803.3, -1163.5, 46.9) } },
    blackwater = { label = 'Blackwater Saloon', price = 15, model = 'a_f_m_valprostitute_01', names = { 'Evelyn', 'Harriet', 'Rose' }, up = true,
        seed = vector3(-818.0, -1318.0, 42.7), doors = { vector3(-818.6, -1323.6, 46.9), vector3(-825.9, -1321.2, 46.9) } },
    vanhorn = { label = 'Old Light Saloon', price = 6, model = 'a_f_m_vhtprostitute_01', names = { 'Maggie', 'Sal', 'Tess' }, up = false,
        seed = vector3(2946.4, 523.4, 44.4), doors = { vector3(2938.1, 528.4, 44.4), vector3(2943.1, 516.5, 44.4) } },
    armadillo = { label = 'Armadillo Saloon', price = 8, model = 'a_f_m_vhtprostitute_01', names = { 'Rita', 'Pearl', 'Lucinda' }, up = true,
        seed = vector3(-3702.7, -2593.3, -14.3), doors = { vector3(-3697.1, -2597.4, -11.3), vector3(-3697.1, -2592.0, -11.3), vector3(-3697.1, -2587.6, -11.3) } },
    tumbleweed = { label = 'Tumbleweed Saloon', price = 8, model = 'a_f_m_rhdprostitute_01', names = { 'Carmen', 'Opal', 'June' }, up = true,
        seed = vector3(-5512.3, -2912.5, -2.7), doors = { vector3(-5515.0, -2913.2, 0.7) } },
}
Config.Cards = { 'A while later...', 'Some time later...', 'One bottle of whisky later...', 'The candle burned low...' }

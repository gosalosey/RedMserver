-- Work for wagons. Models are the ones sb_stables sells (lower case).
Config = {}

Config.Wagons = {
    huntercart01   = { job = 'hunt',   tip = 'Hunting wagon: carry a carcass or pelt to it and press K. A butcher buys the whole load.' },
    stagecoach001x = { job = 'coach',  fare = 1.0,  party = 3, tip = 'Stagecoach: drive to a coach stop (on the map) and press K to find passengers.' },
    coach2         = { job = 'coach',  fare = 1.15, party = 3, tip = 'Passenger coach: drive to a coach stop (on the map) and press K to find passengers.' },
    stagecoach003x = { job = 'coach',  fare = 1.35, party = 4, tip = 'Express coach: drive to a coach stop (on the map) and press K. Better fares.' },
    chuckwagon000x = { job = 'chuck',  plates = { 5, 8 },  tip = 'Chuck wagon: stop in a town (on the map) and press K to find a hungry crew. It can haul freight too.' },
    chuckwagon002x = { job = 'chuck',  plates = { 8, 14 }, tip = 'Large chuck wagon: stop in a town (on the map) and press K to find a bigger hungry crew. It can haul freight too.' },
    cart06         = { job = 'market', tip = 'Market cart: fill it (U), park in a town (on the map), step down and press K to open your stall. It can haul freight too.' },
}
Config.FreightTip = 'This wagon can haul freight: talk to a freight clerk in any town.'

Config.HourCap   = 75.0     -- most a character earns from coaches, meals and the stall together in one hour
Config.StopReach = 30.0     -- metres from a stop that count as being there
Config.MaxSpeed  = 22.0     -- metres per second: a trip done faster than this is not paid

-- the hunting wagon
Config.Hunt = { room = 20, reach = 5.0, butcherReach = 30.0 }

-- passengers
Config.Coach = { minTrip = 1200.0, base = 2.00, perKm = 1.40, perHead = 0.25, max = 25.0, tip = 0.30, bump = 12, rest = 20, offerSecs = 60,
    hurry = { chance = 25, secsPerKm = 110, spare = 90, extra = 0.35 } }      -- some are in a hurry and pay more when you are on time

-- hungry crews
Config.Chuck = { minTrip = 1000.0, base = 2.00, perKm = 0.60, variety = 0.20, kinds = 3, minutes = 60, max = 45.0, rest = 60 }
-- the stall
Config.Market = { reach = 8.0, every = { 18, 35 }, take = { 1, 3 }, walk = 9 }

-- ready meals: what one plate is worth to a crew. The stall sells them a little cheaper
Config.Meals = {
    steak = 2.00, seasoned_steak = 2.25, cooked_beef = 2.00, beefjerky = 1.25, beefstew = 3.00, consumable_steakpie = 3.25, cookedpork = 2.00,
    seasoned_pork = 2.25, porknapples = 2.75, bacon = 1.50, consumable_breakfast = 3.00, cookedmutton = 2.00, muttonstew = 3.00, cookedbird = 1.75,
    birdstew = 2.75, consumable_chickenpie = 3.00, plainsmallgame = 1.75, consumable_game = 1.50, CookedBigGameMeat = 2.25,
    SaltedCookedBigGameMeat = 2.50, cookedvenison = 2.25, venisonroast = 3.25, cookedstringy = 1.25, cookedgamey = 1.50, cookedherptile = 1.50,
    cookedgator = 2.25, cookedfish = 1.75, friedsmallfish = 1.25, cookedfishmeat = 2.25, consumable_trout = 2.00, consumable_salmon = 2.00,
    cookedbluegil = 2.50, fishchips = 2.75, boiledcrawfish = 1.50, boiledegg = 1.00, scrambledeggs = 1.75, steakeggs = 3.25, steakveg = 3.00,
    consumable_meat_greavy = 3.00, bakedpotato = 1.25, roastcorn = 1.00, vegstew = 2.25, bread = 1.25, consumable_applepie = 2.50,
    consumable_blueberrypie = 2.50,
}
Config.StallMeal = 0.85
Config.Goods = {            -- other things the stall sells
    potato = 0.45, carrots = 0.45, corn = 0.45, sugar = 0.55, apple = 0.40, wheat = 0.35, blueberry = 0.35, egg = 0.50, milk = 1.00,
    honey = 1.00, flour = 1.00, wool = 5.25, leather = 1.50, Big_Leather = 2.50, consumable_peach = 0.40, consumable_coffee = 0.60,
}

-- coach stops and market places: next to the road in every town
Config.Stops = {
    { name = 'Valentine',     at = vector3(-192.14, 643.06, 113.36) },
    { name = 'Strawberry',    at = vector3(-1782.02, -438.88, 155.17) },
    { name = 'Blackwater',    at = vector3(-748.47, -1234.53, 43.33) },
    { name = 'Rhodes',        at = vector3(1411.12, -1310.12, 77.65) },
    { name = 'Saint Denis',   at = vector3(2536.59, -1496.38, 45.97) },
    { name = 'Emerald Ranch', at = vector3(1387.12, 311.59, 87.84) },
    { name = 'Van Horn',      at = vector3(2973.08, 478.38, 47.06) },
    { name = 'Annesburg',     at = vector3(2973.51, 1398.79, 44.17) },
    { name = 'Armadillo',     at = vector3(-3723.89, -2592.28, -13.55) },
    { name = 'Tumbleweed',    at = vector3(-5538.21, -2938.45, -1.74) },
}
-- the butchers of vorp_hunting
Config.Butchers = {
    vector3(-339.01, 767.64, 115.56), vector3(-1753.14, -392.42, 155.26), vector3(-754.0, -1285.16, 43.03), vector3(2934.51, 1301.16, 43.48),
    vector3(2991.84, 572.02, 43.36), vector3(1297.58, -1277.59, 74.88), vector3(-3691.44, -2623.15, -14.75), vector3(-5510.37, -2947.01, -1.89),
    vector3(-1435.61, -2330.28, 43.66), vector3(2819.54, -1331.21, 45.00),
}

Config.Travellers = { 'a_m_m_valtownfolk_01', 'a_f_m_valtownfolk_01', 'a_m_m_rhdtownfolk_01', 'a_f_m_rhdtownfolk_01', 'a_m_m_blwtownfolk_01',
    'a_f_m_blwtownfolk_01', 'a_m_m_rhdupperclass_01', 'a_f_m_rhdupperclass_01', 'a_m_m_blwupperclass_01', 'a_f_m_blwupperclass_01',
    'a_m_m_sdfancytravellers_01', 'a_m_m_sdroughtravellers_01' }
Config.Crew = { 'a_m_m_vallaborer_01', 'a_m_m_strlaborer_01', 'a_m_m_blwlaborer_01', 'a_m_m_valfarmer_01', 'a_m_m_rancher_01' }
Config.Who = { 'A traveller', 'A couple', 'A family of three', 'A party of four' }
Config.Chat = { 'Passenger: "Fine country out here."', 'Passenger: "My sister swore the train was quicker. I told her, where is the fun in that?"',
    'Passenger: "Wake me when we get there."', 'Passenger: "I heard there are bandits on this road."', 'Passenger: "You handle those horses well."',
    'Passenger: "I have family waiting. It has been two years."' }

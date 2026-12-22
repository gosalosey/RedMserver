-- The Long Haul. Every goal counts from the moment its chapter starts:
--   runs = deliveries, careful = arrived with at least Config.Careful percent of the cargo whole, kinds = deliveries of these contract types
Config = {}
Config.Careful = 95
Config.Reach = 3.0
Config.Kinds = { perishable = 'fresh goods', fragile = 'fragile goods', multistop = 'routes with more stops', urgent = 'urgent orders', valuable = 'valuables' }

Config.Chapters = {
    { title = 'A Seat on the Wagon', runs = 1, reward = { money = 5, items = { { 'consumable_haycube', 5 }, { 'horsebrush', 1 } } },
      text = 'Nobody here knows your name, friend, and that is fine. My grandmother started this line with one mule and a cart with three good wheels. She hired people the same way I do: bring one load in, and then we talk. Take any contract off the board.' },
    { title = 'Word Gets Around', runs = 4, reward = { money = 10, items = { { 'bread', 6 }, { 'bandage', 3 } } },
      text = 'You came back, and so did my wagon. That already puts you ahead of the last two. Four more, and I will tell the other towns that you can be sent for.' },
    { title = 'Eggs and Window Glass', runs = 4, careful = 3, reward = { money = 10, wagon = { 'cart01', 'Old Faithful' } },
      text = 'Fast is easy. Whole is hard. A shopkeeper in Rhodes opened a crate last week and poured the china out like sugar. Bring me loads that arrive in one piece, and there is an old farm cart behind the office that could be yours. It belonged to my grandmother.' },
    { title = 'The Rival', runs = 6, kinds = { fragile = 2 }, reward = { money = 20, items = { { 'pocket_watch', 1 } } },
      text = 'There is another outfit on the road now: Hollis Crane and Sons. Cheaper than us, they say. They are also the reason two bridges have tolls all of a sudden. Crane will not touch fragile goods, so that is where we beat them. Show the shops what careful looks like.' },
    { title = 'Four Good Legs', runs = 10, careful = 5, reward = { money = 20, horse = { 'A_C_Horse_Shire_DarkBay', 'Samson' } },
      text = 'Crane offered one of our drivers double to quit, and he took it. He left his horse behind, though. Samson is a Shire, gentle as Sunday, and strong enough to pull a church. He needs somebody who stays. Ten loads, and I will know that is you.' },
    { title = 'Every Door on the Road', runs = 10, kinds = { multistop = 3 }, reward = { money = 30, items = { { 'gold_nugget', 2 }, { 'whisky', 2 } } },
      text = 'The small places get forgotten: one sack here, two crates there. Crane says they are not worth the axle grease. I say people remember who came. Take the routes with more stops. Knock on every door.' },
    { title = 'The Long Night', runs = 15, kinds = { urgent = 3 }, reward = { money = 40, items = { { 'goldring', 1 }, { 'diamond', 1 } } },
      text = 'There is fever up north and the doctor there is out of nearly everything. Orders are coming in faster than we can write them down. No speeches today. Please hurry.' },
    { title = 'What Crane Wanted', runs = 15, careful = 10, reward = { money = 50, wagon = { 'supplywagon', 'The Long Haul' } },
      text = 'He came in himself this morning, hat in his hands. The fever took half his drivers off the road, and his sons have gone home. He asked whether we would take over his contracts and his people. I said yes to both. That means more wagons than drivers, so if you can carry this load, one of them is yours.' },
    { title = 'Other People\'s Treasure', runs = 15, kinds = { valuable = 3 }, reward = { money = 75, items = { { 'goldbar', 1 }, { 'emerald', 1 } } },
      text = 'The bank used to send its strongboxes with armed men. Now they ask for you by name. Think about that a moment. Then check your rifle, because others know your name as well.' },
    { title = 'The Name on the Door', runs = 20, careful = 12, reward = { money = 100, horse = { 'A_C_Horse_Turkoman_Gold', 'Meridian' } },
      text = 'My grandmother had a saying: a road belongs to whoever keeps it open. I am getting old, and I had a painter in this week. Go and look at the door. There are two names on it now. Twenty more loads while the paint dries, partner. There is something golden waiting for you in the stable.' },
}
-- after the story: the same thing again and again
Config.Season = { title = 'Partner of the Line', runs = 25, careful = 10, reward = { money = 60, items = { { 'goldbar', 1 } } },
    text = 'The story is told, partner, but the road is still there. Every season the line shares what it earned with the people who kept it moving.' }

-- the clerks of fks-deliveries (config/companies.lua)
Config.Clerks = {
    vector3(-190.51, 638.21, 113.35), vector3(-743.31, -1229.3, 43.35), vector3(1411.63, -1319.3, 77.66), vector3(2537.09, -1501.95, 45.97),
    vector3(2981.18, 1399.01, 44.13), vector3(2979.34, 470.07, 48.22), vector3(-1780.1, -440.65, 155.08), vector3(-3712.72, -2571.17, -13.7),
    vector3(-5546.39, -2931.93, -1.71),
}

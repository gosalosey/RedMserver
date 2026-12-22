// Everything you are likely to change lives here.
window.SERVER = {
  nameTop: "Copper Creek",
  nameBottom: "Territory",
  tagline: "Good water, bad company, and gold in the gravel.",
  discord: "",          // e.g. "discord.gg/yourcode" - left empty, nothing is shown

  // Songs play in order, then start over. Put files in html/music (use .ogg) and list them here.
  // The credit is a condition of this song's free licence, so keep it while you use the song.
  music: [
    { file: "music/smoking-gun.ogg", credit: "Music: “Smoking Gun” by Kevin MacLeod (incompetech.com), CC BY 4.0" }
  ],
  volume: 0.45,         // 0 to 1

  secondsPerPicture: 11,
  // zoom: "in" or "out". x and y say which part of the photo to keep in view (percent).
  pictures: [
    { file: "img/rider-storm.jpg",  zoom: "in",  x: 70, y: 92 },
    { file: "img/lantern.jpg",      zoom: "in",  x: 50, y: 20 },
    { file: "img/ghost-town.jpg",   zoom: "out", x: 50, y: 70 },
    { file: "img/dust.jpg",         zoom: "in",  x: 90, y: 95 },
    { file: "img/cowboys-1887.jpg", zoom: "in",  x: 60, y: 90 },
    { file: "img/valley.jpg",       zoom: "out", x: 50, y: 50 },
    { file: "img/horses.jpg",       zoom: "in",  x: 60, y: 45 },
    { file: "img/bodie.jpg",        zoom: "in",  x: 50, y: 50 },
    { file: "img/ridge.jpg",        zoom: "out", x: 30, y: 45 },
    { file: "img/butte.jpg",        zoom: "in",  x: 75, y: 50 }
  ],

  tips: [
    "Stand in a river, use a Gold Pan from your satchel, and see what the water gives up.",
    "General stores sell gold pans, and they buy back flakes and nuggets.",
    "Bounty boards stand in towns from Valentine to Tumbleweed. Pick a poster and ride out.",
    "A live bounty pays the full reward. A dead one pays half.",
    "Hogtie your bounty and bring them back to the town where you took the poster.",
    "Poker is dealt in Saint Denis and Blackwater. Blackjack in Rhodes, Blackwater and Van Horn.",
    "Some outlaws ride alone. Others have friends with rifles. The poster tells you which."
  ]
};

VORP Core RedM server (official VORP txAdmin recipe, latest from GitHub, Dec 2026)
+ gold panning (bcc-goldpanning + bcc-utils, bcc-minigames, feather-progressbar)

FIRST TIME
 1. Get a Steam Web API key: https://steamcommunity.com/dev/apikey
    Paste it into server-data\secrets.cfg  (set steam_webApiKey "...")
 2. Run SETUP_DATABASE.bat (asks for your MariaDB root password once).
 3. Run START_SERVER.bat. In RedM press F8:  connect localhost:30120
    Steam must be running - VORP identifies players by Steam.
 4. Admin: find your steam:11000... id in the console when you join, put it in the
    add_principal line at the bottom of server-data\server.cfg, restart.

GOLD PANNING
 Buy at any general store (Tools tab): Gold Pan, Empty Mud Bucket, Empty Watering Can,
 Gold Wash Table. At a river: use the buckets to fill them, place the Wash Table, wash.
 Sell Gold Flakes / Gold Nuggets back to general stores.
FISHING: vorp_fishing - buy rod + bait at stores/BlackwaterFishing, use the rod near water.

MOVING TO ANOTHER COMPUTER
 1. OLD computer: stop the server, run SAVE_DATABASE.bat (makes copper_creek_database.sql).
 2. Copy the whole VORPCore-Fivem folder to the new computer.
 3. NEW computer: install MariaDB 11.6 or newer (https://mariadb.org/download/), then run
    SETUP_DATABASE.bat, then START_SERVER.bat.
 copper_creek_database.sql and server-data\secrets.cfg are private: never share them.

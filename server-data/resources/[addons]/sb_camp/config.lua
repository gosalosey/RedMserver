-- Tents and bedrolls: use one from the satchel, rest in it, pack it up again. It can never be lost: see server.lua.
Config = {}
Config.Reach = 2.5         -- metres
Config.Far   = 150.0       -- walk further away than this and it is packed up for you
Config.Every = 10          -- seconds between two bits of healing
Config.Things = {          -- models: the first one the game knows is used. heal = health and core gained each time
    bedroll = { label = 'bedroll', models = { 'p_bedrollopen01x' }, ahead = 1.3, heal = 4 },
    tent    = { label = 'tent', models = { 'p_ambtentoilskin01x', 'p_amb_tent01x', 'mp005_s_posse_tent_trader01x' }, ahead = 2.6, heal = 7, bed = 'p_bedrollopen01x' },
}

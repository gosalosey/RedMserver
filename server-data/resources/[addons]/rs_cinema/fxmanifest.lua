games { 'rdr3' }
fx_version 'cerulean'
lua54 'yes'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
name 'rs_cinema'
author 'riversafe33 (set up for Copper Creek)'
description 'Picture shows in Valentine, Blackwater and Saint Denis, and live stage shows in Saint Denis'
shared_scripts { 'client/moviesandshows.lua', 'config.lua' }
client_script 'client/client.lua'
server_script 'server/server.lua'
dependencies { 'vorp_core', 'vorp_inventory', 'vorp_menu' }

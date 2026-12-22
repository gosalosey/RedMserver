fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_trains'
description 'Passenger trains that keep running round the map, with ticket clerks at the stations'
version '1.0.0'
shared_scripts { 'config.lua', 'shared/track.lua', 'shared/rail.lua' }
client_script 'client/main.lua'
server_scripts { 'server/plan.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core' }

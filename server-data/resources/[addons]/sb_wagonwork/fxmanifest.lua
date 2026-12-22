fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'sb_wagonwork'
description 'Work for the wagons from sb_stables: hunting wagon, coaches, chuck wagons and the market cart'
version '1.0.0'

shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
ui_page 'html/index.html'
file 'html/index.html'
dependencies { 'vorp_core', 'vorp_inventory', 'oxmysql', 'sb_stables' }

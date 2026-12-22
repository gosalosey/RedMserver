fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'sb_freight'
description 'The Long Haul: a quest line with prizes on top of fks-deliveries'
version '1.0.0'

shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
ui_page 'html/index.html'
file 'html/index.html'
dependencies { 'vorp_core', 'vorp_inventory', 'oxmysql', 'sb_stables' }

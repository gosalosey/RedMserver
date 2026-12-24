fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_farming'
description 'Garden plots (from Wasteland Core): place a plot, Left Alt to plant, water, harvest'
version '3.0.0'
shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
dependencies { 'vorp_core', 'vorp_inventory', 'oxmysql', 'sb_settlement', 'sb_settlement_props' }
ui_page 'html/index.html'
files { 'html/index.html' }

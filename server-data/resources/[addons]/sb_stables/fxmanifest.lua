fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'sb_stables'
description 'Stables for VORP: horses, tack, wagons, trade-ins and a bond that grows as you ride. Replaces vorp_stables'
version '1.0.0'

shared_scripts { 'shared/catalog.lua', 'config.lua', 'shared/rules.lua' }
client_scripts { 'client/horse.lua', 'client/shop.lua' }
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }

ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/app.js' }

dependencies { 'vorp_core', 'vorp_inventory', 'oxmysql' }

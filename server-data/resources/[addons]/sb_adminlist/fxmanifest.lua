fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_adminlist'
description '/adminlist: admins pick any item or weapon from a list and give it to themselves'
version '1.0.0'
client_script 'client.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', '@vorp_inventory/config/weapons.lua', 'server.lua' }
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core', 'vorp_inventory', 'oxmysql' }

fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_contracts'
description 'Timber and ore haul contracts: gather the goods, deliver them, paid by distance'
version '1.0.0'
shared_script 'config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core', 'vorp_inventory' }

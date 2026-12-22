fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_treasure'
description 'Treasure maps with written clues: no markers, ride out and dig'
version '1.0.0'
shared_script 'config.lua'
client_script 'client/main.lua'
server_script 'server/main.lua'
dependencies { 'vorp_core', 'vorp_inventory' }
ui_page 'html/index.html'
files { 'html/index.html' }

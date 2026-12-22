fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_parlour'
description 'Saloon pastimes: play the piano for tips, and bet on Five Finger Fillet'
version '1.0.0'
shared_scripts { 'config.lua', 'furniture.lua' }
client_scripts { 'client/piano.lua', 'client/knife.lua', 'client/main.lua' }
server_script 'server/main.lua'
ui_page 'html/index.html'
files { 'html/index.html', 'html/piano.js' }
dependencies { 'vorp_core' }

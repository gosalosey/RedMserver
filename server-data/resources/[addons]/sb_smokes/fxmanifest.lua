fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_smokes'
description 'Cigarettes, cigars and chewing tobacco: light up, click for a drag, F to put it away'
version '1.0.0'
shared_script 'config.lua'
client_script 'client.lua'
server_script 'server.lua'
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core', 'vorp_inventory' }

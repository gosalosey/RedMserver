fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_shows'
description 'Picture shows (Valentine, Blackwater, Saint Denis Fontana) and the cancan stage show (Theatre Raleur): buy a ticket at the door'
version '1.0.0'
shared_script 'config.lua'
client_script 'client.lua'
server_script 'server.lua'
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core' }

fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'
name 'sb_skills'
description 'Skills that grow as you use them: hunting, fishing, mining, woodcutting, panning, crafting'
version '1.0.0'
shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/index.html' }
dependencies { 'vorp_core', 'oxmysql' }

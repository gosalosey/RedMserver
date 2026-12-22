fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'sb_loading'
description 'Photographic western loading screen. Name, tips, pictures and music are in html/config.js'
version '2.0.0'

loadscreen 'html/index.html'
loadscreen_manual_shutdown 'yes'
loadscreen_cursor 'yes'
client_script 'client.lua'

files { 'html/*.html', 'html/*.css', 'html/*.js', 'html/fonts/*', 'html/img/*.jpg', 'html/music/*' }

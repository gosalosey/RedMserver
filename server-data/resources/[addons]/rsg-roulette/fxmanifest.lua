fx_version 'cerulean'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
game 'rdr3'
lua54 'yes'

author 'RexShack'
name 'rsg-roulette'
description 'Multiplayer roulette tables for RSG Framework (ported to VORP)'
version '3.0.2'

ui_page 'web/build/index.html'

files {
    'web/build/**/*',
    'locales/*.json',
}

shared_scripts {
    'bridge/locale.lua',
    'shared/config.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/*.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/*.lua',
}

dependencies {
    'vorp_core',
    'oxmysql',
}

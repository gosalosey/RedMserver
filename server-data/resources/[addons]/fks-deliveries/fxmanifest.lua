-- fks-deliveries · Copyright (C) 2026 FKS · Licensed under the GNU GPL v3 or later (see LICENSE)
fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'
lua54 'yes'

name 'fks-deliveries'
author 'FKS'
description 'Commercial logistics for RedM (VORP / RSG): dynamic contracts, cargo, multi-stop and chained routes, market, events, career'
version '1.0.1'
license 'GPL-3.0-or-later'
fks_core_version '2.1.2' -- minimum fks-core version (bridge, shared UI with Tracker/Sheet, JSON pack)

shared_scripts {
    '@ox_lib/init.lua',
    '@fks-core/import.lua',
    'config/main.lua',
    'config/locations.lua',
    'config/companies.lua',
    'config/cargo.lua',
    'config/vehicles.lua',
    'config/contracts.lua',
    'config/market.lua',
    'config/progression.lua',
    'config/events.lua',
    'locales/*.lua',
    'shared/locale.lua',
    'shared/utils.lua',
}

client_scripts {
    'client/utils.lua',
    'client/npc.lua',
    'client/vehicle.lua',
    'client/mission.lua',
    'client/cargo.lua',
    'client/events.lua',
    'client/menu.lua',
    'client/dev.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/version.lua',
    'server/security.lua',
    'server/db.lua',
    'server/progression.lua',
    'server/market.lua',
    'server/rewards.lua',
    'server/contracts.lua',
    'server/missions.lua',
    'server/events.lua',
    'server/admin.lua',
}

-- the interface is drawn by fks-core (shared FKS UI): this resource ships no html / css / js

-- + fks-core 2.1.2+ (required) - not listed below so that, when it is missing, the console shows the download link
-- + a framework (vorp_core or rsg-core)
-- + optional: fks-stables (player-owned wagons), fks-gangs (blocks deliveries during a gang contract)
dependencies {
    'ox_lib',
    'oxmysql',
}

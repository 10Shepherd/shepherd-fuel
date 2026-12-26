fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'shepherd-fuel'
description 'Standalone fuel and EV charging with server-side consumption'
version '1.2.0'

dependencies {
    '/server:7290',
    '/onesync',
    'ox_lib',
    'ox_target',
}

shared_scripts {
    '@ox_lib/init.lua',
    'config/main.lua',
    'config/vehicles.lua',
    'config/stations.lua',
    'data/vehicle_classes.lua',
    'shared/fuel.lua',
}

client_scripts {
    'client/state.lua',
    'client/jerrycan.lua',
    'client/refuel.lua',
    'client/stations.lua',
}

server_scripts {
    'server/snapshot.lua',
    'server/ledger.lua',
    'server/stafflog.lua',
    'server/jerrycan.lua',
    'server/sessions.lua',
    'server/main.lua',
}

files {
    'locales/*.json',
}

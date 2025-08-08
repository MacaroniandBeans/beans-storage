fx_version 'cerulean'
lua54 'yes'
game 'gta5'

author 'MacaroniandBeans'
description 'Storage Unit'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_scripts {
    'client.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server.lua'
}

dependencies {
    'ox_lib',
    'oxmysql',
    'qb-core'
}

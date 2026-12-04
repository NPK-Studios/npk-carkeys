fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'NPKStudios [www.npkstudios.pl]'
description 'NPKStudios - Car Keys'
version '1.0.0'

dependencies {
    '/onesync',
    'npk-bridge',
    'ox_lib',
}

shared_scripts {
    '@ox_lib/init.lua',
    '@npk-bridge/imports.lua',
    'shared/config.lua',
}

client_script 'modules/main/client.lua'
server_script 'modules/main/server.lua'

ui_page 'web/dist/index.html'

files {
    'web/dist/**',
    'locales/*.json',
}

escrow_ignore {
    'shared/config.lua',
    'locales/*.json',
}

fx_version 'cerulean'
game 'gta5'

name 'GTNX_CORE'
author 'pity'
description 'Core'
version '1.0.0'

lua54 'yes'

shared_scripts {
  'shared/version.lua',
  'shared/locales_es.lua',
  'shared/config.lua',
  'shared/feature_flags.lua',
  'shared/permissions.lua',
  'shared/rpc.lua',
}

server_scripts {
  'server/security.lua',
  'server/rate_limit.lua',
  'server/identifiers.lua',
  'server/permissions.lua',
  'server/players.lua',
  'server/characters.lua',
  'server/callbacks.lua',
  'server/events.lua',
  'server/boot.lua',
  'server/main.lua',
  'server/exports.lua',
}

client_scripts {
  'client/events.lua',
  'client/keybinds.lua',
  'client/main.lua',
  'client/exports.lua',
}

dependencies {
  'oxmysql'
}

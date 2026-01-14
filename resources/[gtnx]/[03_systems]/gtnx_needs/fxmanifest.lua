fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_needs'
author 'GTNX'
description 'Sistema de necesidades'
version '1.0.0'

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/hunger_thirst.lua',
  'server/stress.lua',
  'server/health_rules.lua',
  'server/exports.lua',
}

client_scripts {
  'client/effects.lua',
  'client/exports.lua',
}

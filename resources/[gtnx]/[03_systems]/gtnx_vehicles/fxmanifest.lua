fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_vehicles'
author 'pity'
description 'core de vehiculos'
version '1.0.0'

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/catalog.lua',
  'server/registry.lua',
  'server/ownership.lua',
  'server/garages.lua',
  'server/keys.lua',
  'server/maintenance.lua',
  'server/insurance.lua',
  'server/impound.lua',
  'server/stats.lua',
  'server/exports.lua',
}

client_scripts {
  'client/garages.lua',
  'client/keys.lua',
  'client/maintenance.lua',
  'client/exports.lua',
}

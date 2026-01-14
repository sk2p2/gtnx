fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_tax'
author 'pity'
description 'Sistema de impuestos'
version '1.0.0'

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/treasury.lua',
  'server/invoices.lua',
  'server/vehicle_tax.lua',
  'server/property_tax.lua',
  'server/engine.lua',
  'server/delinquency.lua',
  'server/cycle.lua',
  'server/exports.lua',
}

client_scripts {
  'client/ui_push.lua',
  'client/exports.lua',
}

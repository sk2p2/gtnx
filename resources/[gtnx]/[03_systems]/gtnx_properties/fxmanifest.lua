fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_properties'
author 'pity'
description 'Propiedades (momo)'
version '1.0.0'

ui_page 'html/properties_staff.html'

files {
  'html/properties_staff.html',
  'html/properties_staff.js',
  'html/properties_staff.css',
}

shared_scripts {
  'shared/config.lua',
  'shared/locales_es.lua',
}

server_scripts {
  'server/db.lua',
  'server/registry.lua',
  'server/ownership.lua',
  'server/access.lua',
  'server/interiors.lua',
  'server/storage.lua',
  'server/billing.lua',
  'server/stats.lua',
  'server/exports.lua',
}

client_scripts {
  'client/interactions.lua',
  'client/enter_exit.lua',
  'client/furnishing.lua',
  'client/exports.lua',
}

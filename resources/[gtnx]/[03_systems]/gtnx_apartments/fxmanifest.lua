fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_apartments'
author 'GTNX'
description 'Apartments system: catalog, buy/rent, access keys, instancing, storage hooks'
version '1.0.0'

ui_page 'html/apartments_public.html'

files {
  'html/apartments_public.html',
  'html/apartments_public.js',
  'html/apartments_public.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/catalog.lua',
  'server/access.lua',
  'server/buy.lua',
  'server/rent.lua',
  'server/billing.lua',
  'server/storage.lua',
  'server/stats.lua',
  'server/exports.lua',
}

client_scripts {
  'client/enter_exit.lua',
  'client/interactions.lua',
  'client/exports.lua',
}

dependencies {
  -- recommended:
 'gtnx_accounts'
  'gtnx_ui_kit'
}

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_illegal_drugs'
author 'pity'
description 'drugs'
version '1.0.0'

ui_page 'html/drugs_ui.html'

files {
  'html/drugs_ui.html',
  'html/drugs_ui.js',
  'html/drugs_ui.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/items.lua',
  'server/crafting.lua',
  'server/effects_engine.lua',
  'server/use.lua',
  'server/dealers.lua',
  'server/routes.lua',
  'server/exports.lua',
}

client_scripts {
  'client/effects.lua',
  'client/exports.lua',
}

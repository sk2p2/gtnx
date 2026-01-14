fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_inventory'
author 'pity'
description 'inventario'
version '1.0.0'

ui_page 'html/inventory.html'

files {
  'html/inventory.html',
  'html/inventory.js',
  'html/inventory.css',
}

shared_scripts {
  'shared/config.lua',
  'shared/items.lua',
}

server_scripts {
  'server/db.lua',
  'server/inventory.lua',
  'server/containers.lua',
  'server/durability.lua',
  'server/crafting.lua',
  'server/exports.lua',
}

client_scripts {
  'client/open.lua',
  'client/exports.lua',
}

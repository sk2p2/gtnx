fx_version 'cerulean'
game 'gta5'

name 'gtnx_menu'
author 'Pity'
description 'Nui hub moderno'
version '1.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/style.css',
  'html/app.js',

  'html/pages/main.html',
  'html/pages/main.js',
  'html/pages/main.css',

  'html/pages/inventory_shortcut.html',
  'html/pages/inventory_shortcut.js',
  'html/pages/inventory_shortcut.css',

  'html/pages/documents.html',
  'html/pages/documents.js',
  'html/pages/documents.css',

  'html/pages/animations.html',
  'html/pages/animations.js',
  'html/pages/animations.css',

  'html/pages/settings.html',
  'html/pages/settings.js',
  'html/pages/settings.css',
}

client_scripts {
  'client/open.lua',
  'client/bridge.lua',
}

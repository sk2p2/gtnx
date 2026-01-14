fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_ui_kit'
author 'pity'
description 'Shared NUI UI Kit: notifications, confirm/prompt, progress, theme tokens'
version '1.0.0'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/ui.css',
  'html/ui.js',
}

client_scripts {
  'client/bridge.lua',
}

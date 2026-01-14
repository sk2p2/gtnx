fx_version 'cerulean'
game 'gta5'

name 'gtnx_hud'
author 'pity'
description 'hud (health/armor/needs/voice) con pma-voice'
version '1.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/style.css',
  'html/app.js',

  'html/pages/hud.html',
  'html/pages/hud.css',
  'html/pages/hud.js',

  'html/pages/notifications.html',
  'html/pages/notifications.css',
  'html/pages/notifications.js',
}

client_scripts {
  'client/bridge.lua',
  'client/status.lua',
  'client/voice.lua',
}

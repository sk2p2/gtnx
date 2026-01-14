fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_vip'
author 'pity'
description 'Sistema de vip'
version '1.0.0'

ui_page 'html/vip.html'

shared_scripts {
  'shared/config.lua',
  'shared/tiers.lua',
}

server_scripts {
  'server/db.lua',
  'server/vip.lua',
  'server/perks.lua',
  'server/exports.lua',
}

client_scripts {
  'client/vip_menu.lua',
  'client/exports.lua',
}

files {
  'html/vip.html',
  'html/vip.css',
  'html/vip.js',
}

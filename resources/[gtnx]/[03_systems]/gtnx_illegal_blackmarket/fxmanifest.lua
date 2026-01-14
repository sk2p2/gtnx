fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_illegal_blackmarket'
author 'pity'
description 'blackmarket'
version '1.0.0'

ui_page 'html/blackmarket.html'

files {
  'html/blackmarket.html',
  'html/blackmarket.js',
  'html/blackmarket.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/risk.lua',
  'server/market.lua',
  'server/laundering.lua',
  'server/exports.lua',
}

client_scripts {
  'client/market.lua',
  'client/exports.lua',
}

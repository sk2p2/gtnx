fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_economy'
author 'pity'
description 'economia con inflacion anti'
version '1.0.0'

ui_page 'html/shop.html'

files {
  'html/shop.html',
  'html/shop.js',
  'html/shop.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/pricing.lua',
  'server/shops.lua',
  'server/paychecks.lua',
  'server/sinks.lua',
  'server/anti_inflation.lua',
  'server/exports.lua',
}

client_scripts {
  'client/shops.lua',
  'client/heartbeat.lua',
  'client/exports.lua',
}

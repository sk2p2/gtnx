fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_phone'
author 'pity'
description 'Sistema de telefono'
version '1.0.0'

ui_page 'html/phone.html'

files {
  'html/phone.html',
  'html/phone.js',
  'html/phone.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/accounts.lua',
  'server/contacts.lua',
  'server/messages.lua',
  'server/twitter.lua',
  'server/ads.lua',
  'server/dispatch.lua',
  'server/exports.lua',
}

client_scripts {
  'client/open.lua',
  'client/bridge.lua',
  'client/exports.lua',
}

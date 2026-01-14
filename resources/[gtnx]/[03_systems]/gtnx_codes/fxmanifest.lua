fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_codes'
author 'pity'
description 'Redeem codes system'
version '1.0.0'

ui_page 'html/codes.html'

files {
  'html/codes.html',
  'html/codes.js',
  'html/codes.css',
}

shared_scripts {
  'shared/config.lua'
}

server_scripts {
  'server/db.lua',
  'server/redeem.lua',
  'server/admin.lua',
  'server/exports.lua',
}

client_scripts {
  'client/redeem_ui.lua',
  'client/exports.lua',
}

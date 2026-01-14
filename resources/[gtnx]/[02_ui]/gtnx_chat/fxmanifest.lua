fx_version 'cerulean'
game 'gta5'

name 'gtnx_chat'
author 'pity'
description 'chat'
version '1.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/chat.css',
  'html/chat.js',
  'html/assets/chat_sounds.ogg'
}

shared_scripts {
  'shared/config.lua',
  'shared/channels.lua',
}

server_scripts {
  'server/flood_protection.lua',
  'server/routing.lua',
  'server/ic_ooc.lua',
  'server/staff_chat.lua',
  'server/emotes_chat.lua',
  'server/exports.lua',
}

client_scripts {
  'client/ui.lua',
  'client/proximity.lua',
  'client/exports.lua',
}

dependencies {
  'gtnx_core'
}

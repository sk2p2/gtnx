fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_emotes'
author 'pity'
description 'emote sistema'
version '1.0.0'

ui_page 'html/emotes.html'

files {
  'html/emotes.html',
  'html/emotes.js',
  'html/emotes.css',
}

shared_scripts {
  'shared/config.lua'
}

client_scripts {
  'client/emotes.lua',
  'client/exports.lua',
}

server_scripts {
  'server/exports.lua',
}

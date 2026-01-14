fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_security'
author 'pity'
description 'seguridad'
version '1.0.0'

shared_scripts {
  'shared/config.lua'
}

server_scripts {
  'server/event_guard.lua',
  'server/anti_spam.lua',
  'server/integrity.lua',
  'server/exports.lua',
}

client_scripts {
  'client/integrity.lua'
}

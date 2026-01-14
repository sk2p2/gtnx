fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_staff'
author 'pity'
description 'staff sistema'
version '1.0.0'

shared_scripts {
  'shared/config.lua',
  'shared/ranks.lua',
  'shared/permissions.lua',
  'shared/action_codes.lua',
}

server_scripts {
  'server/db.lua',
  'server/ranks.lua',
  'server/activity.lua',
  'server/staff_notes.lua',
  'server/moderation.lua',
  'server/punishments.lua',
  'server/spectate.lua',
  'server/exports.lua',
}

client_scripts {
  'client/tools.lua',
  'client/noclip.lua',
  'client/spectate.lua',
  'client/exports.lua',
}

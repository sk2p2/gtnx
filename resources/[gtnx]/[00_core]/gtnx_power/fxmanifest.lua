fx_version 'cerulean'
game 'gta5'

name 'gtnx_power'
author 'Pity'
description 'Roles y permisos'
version '1.0.0'

lua54 'yes'

shared_scripts {
  'shared/roles.lua',
  'shared/permissions.lua',
}

server_scripts {
  'server/registry.lua',
  'server/grants.lua',
  'server/revokes.lua',
  'server/audit_hooks.lua',
  'server/exports.lua',
}

dependencies {
  'oxmysql'
}

fx_version 'cerulean'
game 'gta5'

name 'GTNX_AUDIT'
author 'pity'
description 'Central de audit logs'
version '1.0.0'

lua54 'yes'

shared_scripts {
  'shared/audit_levels.lua',
  'shared/audit_events.lua',
  'shared/audit_redact.lua',
}

server_scripts {
  'server/write.lua',
  'server/query.lua',
  'server/retention.lua',
  'server/exports.lua',
}

dependencies {
  'oxmysql'
}

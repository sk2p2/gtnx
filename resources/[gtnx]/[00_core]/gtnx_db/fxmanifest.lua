fx_version 'cerulean'
game 'gta5'

name 'GTNX_DB'
author 'pity'
description 'Database core'
version '1.0.0'

lua54 'yes'

server_scripts {
  'server/db.lua',
  'server/migrate.lua',
  'server/health.lua',
  'server/exports.lua',
}

dependencies {
  'oxmysql'
}

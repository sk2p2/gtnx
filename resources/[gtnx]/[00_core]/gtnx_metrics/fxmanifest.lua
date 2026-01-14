fx_version 'cerulean'
game 'gta5'

name 'GTNX_METRICS'
author 'pity'
description 'Sistema de metricas'
version '1.0.0'

lua54 'yes'

shared_scripts {
  'shared/metrics.lua',
}

server_scripts {
  'server/collector.lua',
  'server/exports.lua',
}

dependencies {
  'oxmysql'
}

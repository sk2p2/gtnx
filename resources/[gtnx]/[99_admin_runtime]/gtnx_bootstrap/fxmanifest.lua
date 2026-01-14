fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_bootstrap'
author 'pity'
description 'Bootstrap: dependency ensure order, startup health checks, DB ping, readiness signal'
version '1.0.0'

server_scripts {
  'server/ensure_order.lua',
  'server/startup_checks.lua',
  'server/exports.lua',
}

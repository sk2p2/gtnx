fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_support'
author 'pity'
description 'Sistema de soporte'
version '1.0.0'

shared_scripts {
  'shared/config.lua',
  'shared/templates.lua',
}

server_scripts {
  'server/db.lua',
  'server/sla.lua',
  'server/notes.lua',
  'server/tickets.lua',
  'server/reports.lua',
  'server/routing.lua',
  'server/exports.lua',
}

client_scripts {
  'client/ticket_ui.lua',
  'client/exports.lua',
}

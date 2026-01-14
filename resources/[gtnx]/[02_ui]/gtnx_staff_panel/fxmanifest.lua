fx_version 'cerulean'
game 'gta5'

name 'gtnx_staff_panel'
author 'pity'
description 'Staff Panel'
version '1.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/staff.css',
  'html/staff.js',

  'html/pages/dashboard.html',
  'html/pages/dashboard.css',
  'html/pages/dashboard.js',

  'html/pages/reports.html',
  'html/pages/reports.css',
  'html/pages/reports.js',

  'html/pages/punishments.html',
  'html/pages/punishments.css',
  'html/pages/punishments.js',

  'html/pages/players.html',
  'html/pages/players.css',
  'html/pages/players.js',

  'html/pages/properties.html',
  'html/pages/properties.css',
  'html/pages/properties.js',

  'html/pages/vehicles.html',
  'html/pages/vehicles.css',
  'html/pages/vehicles.js',

  'html/pages/economy.html',
  'html/pages/economy.css',
  'html/pages/economy.js',

  'html/pages/taxes.html',
  'html/pages/taxes.css',
  'html/pages/taxes.js',

  'html/pages/audit.html',
  'html/pages/audit.css',
  'html/pages/audit.js',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/api.lua',
  'server/stats.lua',
  'server/exports.lua',
}

client_scripts {
  'client/open.lua',
  'client/bridge.lua',
  'client/tools.lua',
}

dependencies {
  'gtnx_power'
}

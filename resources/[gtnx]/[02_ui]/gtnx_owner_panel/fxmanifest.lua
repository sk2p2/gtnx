fx_version 'cerulean'
game 'gta5'

name 'gtnx_owner_panel'
author 'pity'
description 'Panel de owner'
version '1.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
  'html/index.html',
  'html/owner.css',
  'html/owner.js',

  'html/pages/dashboard.html',
  'html/pages/dashboard.css',
  'html/pages/dashboard.js',

  'html/pages/powers.html',
  'html/pages/powers.css',
  'html/pages/powers.js',

  'html/pages/staff.html',
  'html/pages/staff.css',
  'html/pages/staff.js',

  'html/pages/economy.html',
  'html/pages/economy.css',
  'html/pages/economy.js',

  'html/pages/server.html',
  'html/pages/server.css',
  'html/pages/server.js',

  'html/pages/audits.html',
  'html/pages/audits.css',
  'html/pages/audits.js',
}

shared_scripts {
  'shared/config.lua',
  'shared/owner_actions.lua',
}

server_scripts {
  'server/api.lua',
  'server/power_overview.lua',
  'server/server_controls.lua',
  'server/economy_controls.lua',
  'server/staff_controls.lua',
  'server/exports.lua',
}

client_scripts {
  'client/open.lua',
  'client/bridge.lua',
}

dependencies {
  'gtnx_power'
}

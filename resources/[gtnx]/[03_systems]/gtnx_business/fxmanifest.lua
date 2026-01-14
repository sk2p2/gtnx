fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_business'
author 'pity'
description 'Negocio sistema'
version '1.0.0'

ui_page 'html/bossmenu.html'

files {
  'html/bossmenu.html',
  'html/bossmenu.js',
  'html/bossmenu.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/registry.lua',
  'server/employees.lua',
  'server/stock.lua',
  'server/payroll.lua',
  'server/invoices.lua',
  'server/taxes_hook.lua',
  'server/exports.lua',
}

client_scripts {
  'client/storefront.lua',
  'client/bossmenu.lua',
  'client/exports.lua',
}

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_jobs'
author 'pity'
description 'Sistema de trabajo'
version '1.0.0'

ui_page 'html/jobs_public.html'

files {
  'html/jobs_public.html',
  'html/jobs_public.js',
  'html/jobs_public.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/registry.lua',
  'server/stats.lua',
  'server/rewards.lua',
  'server/assign.lua',
  'server/clockin.lua',
  'server/tasks.lua',
  'server/exports.lua',
}

client_scripts {
  'client/menu.lua',
  'client/tasks.lua',
  'client/exports.lua',
}

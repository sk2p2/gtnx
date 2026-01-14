fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_documents'
author 'pity'
description 'documentos'
version '1.0.0'

ui_page 'html/documents.html'

files {
  'html/documents.html',
  'html/documents.js',
  'html/documents.css',
}

shared_scripts {
  'shared/config.lua',
}

server_scripts {
  'server/db.lua',
  'server/id.lua',
  'server/licenses.lua',
  'server/records.lua',
  'server/api.lua',
  'server/exports.lua',
}

client_scripts {
  'client/show.lua',
  'client/exports.lua',
}

fx_version 'cerulean'
game 'gta5'

name 'gtnx_utils'
author 'pity'
description 'Librerias: logger, json safe, cache, queue, debounce, validate, profiler'
version '1.0.0'

lua54 'yes'

shared_scripts {
  'shared/cache.lua',
  'shared/debounce.lua',
  'shared/validate.lua',
  'shared/time.lua',
  'shared/math.lua',
  'shared/strings.lua',
  'shared/net.lua',
  'shared/profiler.lua',
}

server_scripts {
  'server/logger.lua',
  'server/json.lua',
  'server/queue.lua',
}

client_scripts {
  'client/logger.lua',
  'client/json.lua',
}

fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'gtnx_accounts'
author 'pity'
description 'Accounts/Ledger/Billing (ultra real economy foundation)'
version '1.0.0'

shared_scripts {
  'shared/config.lua'
}

server_scripts {
  'server/db.lua',
  'server/ledger.lua',
  'server/transactions.lua',
  'server/billing.lua',
  'server/exports.lua'
}

client_scripts {
  'client/atm.lua',
  'client/receipts.lua',
  'client/exports.lua'
}

dependencies {
  -- prefer gtnx_db, fallback to oxmysql (optional)
}

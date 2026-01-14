GTNX_AUDIT_EVENTS = {
  -- CORE
  PLAYER_CONNECT      = 'player.connect',
  PLAYER_DISCONNECT   = 'player.disconnect',
  CHARACTER_CREATE    = 'character.create',
  CHARACTER_SELECT    = 'character.select',

  -- ECONOMY
  MONEY_ADD           = 'money.add',
  MONEY_REMOVE        = 'money.remove',
  MONEY_TRANSFER      = 'money.transfer',
  INVOICE_CREATE      = 'invoice.create',
  INVOICE_PAY         = 'invoice.pay',

  -- TAX
  TAX_CHARGE          = 'tax.charge',
  TAX_DELINQUENT      = 'tax.delinquent',

  -- PROPERTIES
  PROPERTY_CREATE     = 'property.create',
  PROPERTY_EDIT       = 'property.edit',
  PROPERTY_DELETE     = 'property.delete',
  PROPERTY_BUY        = 'property.buy',
  PROPERTY_SELL       = 'property.sell',
  PROPERTY_KEY_GIVE   = 'property.key.give',
  PROPERTY_KEY_REVOKE = 'property.key.revoke',

  -- STAFF / MODERATION
  STAFF_GRANT_POWER   = 'staff.power.grant',
  STAFF_REVOKE_POWER  = 'staff.power.revoke',
  STAFF_WARN          = 'staff.warn',
  STAFF_KICK          = 'staff.kick',
  STAFF_BAN           = 'staff.ban',
  STAFF_UNBAN         = 'staff.unban',
  STAFF_SPECTATE      = 'staff.spectate',
}

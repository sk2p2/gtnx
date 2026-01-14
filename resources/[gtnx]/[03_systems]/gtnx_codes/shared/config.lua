GTNX_CODES = GTNX_CODES or {}

GTNX_CODES.cfg = {
  debug = (GetConvar('gtnx:codesDebug', '0') == '1'),

  perms = {
    manage = 'gtnx.codes.manage', -- staff
  },

  -- Player command to open UI
  commandOpen = 'redeem',

  -- rate limit redeem attempts
  rateLimit = {
    windowSec = 12,
    maxAttempts = 4,
  },

  normalize = {
    upper = true,
    stripSpaces = true,
    allowedPattern = '^[A-Z0-9%-%_]+$',
    minLen = 4,
    maxLen = 32,
  },

  reward = {
    moneyWallet = 'bank', -- gtnx_accounts wallet
    defaultVipTier = 'bronze',
  },

  -- Optional: if true, a code with kind=bundle can contain multiple rewards in payload.rewards[]
  bundles = {
    enabled = true,
    maxRewards = 10,
  }
}

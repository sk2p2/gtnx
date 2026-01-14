GTNX_BM = GTNX_BM or {}

GTNX_BM.cfg = {
  debug = (GetConvar('gtnx:blackmarketDebug', '0') == '1'),

  commands = {
    open = 'bm',
    launder = 'launder',
  },

  ui = {
    title = 'Black Market',
  },

  rateLimit = {
    windowSec = 10,
    maxReq = 16,
  },

  payments = {
    dirtyWallet = 'dirty', -- wallet name in gtnx_accounts
    cleanWallet = 'bank',  -- where cleaned money goes
  },

  market = {
    maxCartItems = 18,
    maxQtyPerLine = 25,
    maxTotal = 250000000,  -- safety
    priceMultiplier = 1.00, -- local BM multiplier, can be tuned
  },

  laundering = {
    enabled = true,
    minAmount = 5000,
    maxAmount = 2500000,
    cooldownSec = 120,

    -- “processing time” in seconds (random between)
    timeMinSec = 35,
    timeMaxSec = 95,

    -- fee %
    feeMin = 0.08,
    feeMax = 0.18,

    -- extra risk per amount chunk
    riskPer100k = 0.018,

    -- if fail: confiscate dirty (true) or refund dirty (false)
    confiscateOnFail = true,
  },

  risk = {
    enabled = true,

    -- Base alert probability for BM purchase
    baseBuyChance = 0.02,     -- 2%
    -- Base alert probability for laundering
    baseLaunderChance = 0.04, -- 4%

    -- Heat increases probability
    heatChancePerPoint = 0.002, -- +0.2% per heat point
    heatGainOnBuy = 1,
    heatGainOnLaunder = 2,

    -- Heat decay (server thread)
    decayIntervalMin = 20,
    decayAmount = 1,

    -- Clamp
    heatMin = 0,
    heatMax = 120,

    -- If total is huge, add extra risk
    buyRiskPer100k = 0.006,

    -- If alert triggers, you can broadcast to police script(s)
    alert = {
      enableEvent = true, -- triggers server event 'gtnx:blackmarket:alert'
      enablePhoneDispatch = true, -- tries gtnx_phone dispatch if exists
      enableDocumentsRecord = false, -- if true, adds record via gtnx_documents if exists
    },
  },

  -- Catalog of BM items (fallback).
  -- If you have gtnx_data later, you can switch to exports-driven catalog.
  catalog = {
    categories = {
      { id='tools', label='Herramientas' },
      { id='contraband', label='Contrabando' },
      { id='electronics', label='Electrónica' },
    },

    items = {
      { item='lockpick',   label='Ganzúa',        category='tools',       basePrice=4500 },
      { item='advancedlockpick', label='Ganzúa Pro', category='tools', basePrice=12000 },

      { item='radio_jammer', label='Inhibidor',   category='electronics', basePrice=90000, restricted=true },
      { item='fake_id',     label='Documentos Falsos', category='contraband', basePrice=65000, restricted=true },

      { item='bandage',     label='Vendaje',      category='tools',       basePrice=900 },
    },
  },

  -- Optional: restricted items require capability/ace:
  perms = {
    restricted = 'gtnx.blackmarket.restricted', -- can buy restricted items
    manage = 'gtnx.blackmarket.manage',
  }
}

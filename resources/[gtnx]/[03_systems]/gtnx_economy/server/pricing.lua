GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local DB = GTNX_ECO_SRV.DB

GTNX_ECO_SRV.Pricing = GTNX_ECO_SRV.Pricing or {}
local Pricing = GTNX_ECO_SRV.Pricing

local state = {
  multiplier = GTNX_ECO.cfg.pricing.baseMultiplier or 1.0,
  itemOverride = {}, -- item -> price
  storeOverride = {},-- store -> mult
}

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function clamp(x, a, b)
  x = tonumber(x) or a
  if x < a then return a end
  if x > b then return b end
  return x
end

local function loadState()
  local rows = DB.Query('SELECT k, v_json FROM gtnx_economy_state WHERE k IN ("multiplier","itemOverride","storeOverride")', {})
  for _, r in ipairs(rows) do
    local v = DB.jsonDecode(r.v_json) or {}
    if r.k == 'multiplier' then state.multiplier = tonumber(v.value) or state.multiplier end
    if r.k == 'itemOverride' then state.itemOverride = v or {} end
    if r.k == 'storeOverride' then state.storeOverride = v or {} end
  end
end

local function saveKV(k, v)
  DB.Execute([[
    INSERT INTO gtnx_economy_state (k, v_json, updated_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE v_json=VALUES(v_json), updated_at=UNIX_TIMESTAMP()
  ]], { k, DB.jsonEncode(v) })
end

CreateThread(function()
  Wait(400)
  loadState()
  -- merge defaults (config) without overriding DB values
  for item, price in pairs(GTNX_ECO.cfg.pricing.itemBasePrice or {}) do
    if state.itemOverride[item] == nil then state.itemOverride[item] = price end
  end
  for store, mult in pairs(GTNX_ECO.cfg.pricing.storeMultipliers or {}) do
    if state.storeOverride[store] == nil then state.storeOverride[store] = mult end
  end
end)

function Pricing.GetMultiplier()
  return tonumber(state.multiplier) or 1.0
end

function Pricing.SetMultiplier(actorSrc, mult)
  local minM = GTNX_ECO.cfg.pricing.minMultiplier or 0.7
  local maxM = GTNX_ECO.cfg.pricing.maxMultiplier or 1.6
  state.multiplier = clamp(mult, minM, maxM)
  saveKV('multiplier', { value = state.multiplier })
  audit('economy.multiplier.set', { actor_src=actorSrc, multiplier=state.multiplier })
  return true, state.multiplier
end

function Pricing.SetItemPrice(actorSrc, item, price)
  item = tostring(item or ''):lower()
  price = math.floor(math.abs(tonumber(price) or 0))
  if item == '' then return false, 'bad_item' end
  if price < 0 or price > 100000000 then return false, 'bad_price' end
  state.itemOverride[item] = price
  saveKV('itemOverride', state.itemOverride)
  audit('economy.price.item', { actor_src=actorSrc, item=item, price=price })
  return true
end

function Pricing.SetStoreMult(actorSrc, store, mult)
  store = tostring(store or '')
  mult = tonumber(mult) or 1.0
  local minM = GTNX_ECO.cfg.pricing.minMultiplier or 0.7
  local maxM = GTNX_ECO.cfg.pricing.maxMultiplier or 1.6
  mult = clamp(mult, minM, maxM)
  state.storeOverride[store] = mult
  saveKV('storeOverride', state.storeOverride)
  audit('economy.price.store', { actor_src=actorSrc, store=store, mult=mult })
  return true
end

function Pricing.GetBasePrice(item)
  item = tostring(item or ''):lower()
  return tonumber(state.itemOverride[item]) or 0
end

function Pricing.GetFinalPrice(item, store)
  local base = Pricing.GetBasePrice(item)
  if base <= 0 then return 0 end

  local global = Pricing.GetMultiplier()
  local storeM = 1.0
  if store and state.storeOverride[store] ~= nil then
    storeM = tonumber(state.storeOverride[store]) or 1.0
  end

  return math.max(0, math.floor(base * global * storeM))
end

function Pricing.GetSnapshot()
  return {
    multiplier = Pricing.GetMultiplier(),
    itemOverride = state.itemOverride,
    storeOverride = state.storeOverride
  }
end

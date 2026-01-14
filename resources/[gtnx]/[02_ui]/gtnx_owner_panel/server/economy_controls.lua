GTNX_OWNER_SRV = GTNX_OWNER_SRV or {}

local function clamp(n, a, b)
  n = tonumber(n) or 1.0
  if n < a then n = a end
  if n > b then n = b end
  return n
end

local function setr(key, val)
  -- setr = replicated convar, ideal para “global multipliers”
  ExecuteCommand(('setr %s %s'):format(key, tostring(val)))
end

local function getDefault(key)
  local v = GetConvar(key, '1.0')
  return tonumber(v) or 1.0
end

function GTNX_OWNER_SRV.GetEconomyState()
  local c = GTNX_OWNER.cfg.economyConvars
  return {
    priceMultiplier  = getDefault(c.priceMultiplier),
    payoutMultiplier = getDefault(c.payoutMultiplier),
    taxMultiplier    = getDefault(c.taxMultiplier),
  }
end

function GTNX_OWNER_SRV.SetEconomy(src, payload, reply)
  local c = GTNX_OWNER.cfg.economyConvars

  local price  = clamp(payload.priceMultiplier, 0.50, 3.00)
  local payout = clamp(payload.payoutMultiplier, 0.50, 3.00)
  local tax    = clamp(payload.taxMultiplier, 0.50, 3.00)

  setr(c.priceMultiplier, price)
  setr(c.payoutMultiplier, payout)
  setr(c.taxMultiplier, tax)

  reply(src, GTNX_OWNER.actions.SET_ECON, true, {
    priceMultiplier = price,
    payoutMultiplier = payout,
    taxMultiplier = tax,
  })
end

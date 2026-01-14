GTNX_DEBOUNCE = GTNX_DEBOUNCE or {}

local state = {}

function GTNX_DEBOUNCE.allow(key, cooldownMs)
  cooldownMs = cooldownMs or 500
  local t = GetGameTimer()
  local last = state[key] or 0
  if (t - last) < cooldownMs then
    return false
  end
  state[key] = t
  return true
end

function GTNX_DEBOUNCE.throttle(key, perMs)
  perMs = perMs or 1000
  return GTNX_DEBOUNCE.allow(key, perMs)
end

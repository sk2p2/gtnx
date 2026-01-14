GTNX_SECURITY_SRV = GTNX_SECURITY_SRV or {}
GTNX_SECURITY_SRV.AntiSpam = GTNX_SECURITY_SRV.AntiSpam or {}

local C = GTNX_SECURITY.cfg
local A = GTNX_SECURITY_SRV.AntiSpam

-- token bucket por (src,key)
local buckets = {} -- buckets[src][key] = {t,last, tokens}

local function now()
  return GetGameTimer() / 1000.0
end

local function getBucket(src, key)
  local s = buckets[src]
  if not s then s = {}; buckets[src] = s end
  local b = s[key]
  if not b then
    b = { tokens = 0, last = now() }
    s[key] = b
  end
  return b
end

local function isBypass(src)
  return IsPlayerAceAllowed(src, C.permissions.aceBypass)
end

-- retorna true si permite, false si rate-limited
function A.Allow(src, key, rate, burst)
  if not C.antiSpam.enable then return true end
  if src <= 0 then return true end
  if isBypass(src) then return true end

  rate = tonumber(rate) or C.antiSpam.default.rate
  burst = tonumber(burst) or C.antiSpam.default.burst

  local b = getBucket(src, key)
  local t = now()
  local dt = t - (b.last or t)
  b.last = t

  -- recarga tokens
  b.tokens = math.min(burst, (b.tokens or 0) + dt * rate)

  if b.tokens >= 1.0 then
    b.tokens = b.tokens - 1.0
    return true
  end

  return false
end

function A.Clear(src)
  buckets[src] = nil
end

AddEventHandler('playerDropped', function()
  local src = source
  A.Clear(src)
end)

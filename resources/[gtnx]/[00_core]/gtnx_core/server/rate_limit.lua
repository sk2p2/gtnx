GTNX_RATELIMIT = {
  buckets = {}, -- buckets[src][key] = {tokens, lastMs}
}

local function nowMs()
  return GetGameTimer()
end

-- Token bucket simple
-- capacity = tokens máx, refillPerMs = tokens por ms
local function take(bucket, capacity, refillPerMs, cost)
  local t = nowMs()
  bucket.tokens = bucket.tokens or capacity
  bucket.lastMs = bucket.lastMs or t

  local dt = t - bucket.lastMs
  if dt > 0 then
    bucket.tokens = math.min(capacity, bucket.tokens + dt * refillPerMs)
    bucket.lastMs = t
  end

  if bucket.tokens < cost then
    return false
  end

  bucket.tokens = bucket.tokens - cost
  return true
end

function GTNX_RATELIMIT.Allow(src, key, per10s)
  if not src or src <= 0 then return true end
  key = tostring(key or 'default')

  GTNX_RATELIMIT.buckets[src] = GTNX_RATELIMIT.buckets[src] or {}
  local b = GTNX_RATELIMIT.buckets[src][key] or {}
  GTNX_RATELIMIT.buckets[src][key] = b

  local capacity = per10s
  local refillPerMs = per10s / 10000.0
  return take(b, capacity, refillPerMs, 1.0)
end

AddEventHandler('playerDropped', function()
  local src = source
  GTNX_RATELIMIT.buckets[src] = nil
end)

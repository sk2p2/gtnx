GTNX_CACHE = GTNX_CACHE or {}

-- TTL cache simple + mini LRU (por recency)
local Cache = {}
Cache.__index = Cache

function Cache:new(opts)
  opts = opts or {}
  return setmetatable({
    ttlMs = opts.ttlMs or 60000,
    max = opts.max or 500,
    store = {},   -- key -> {v, exp, touch}
    touches = 0,
  }, Cache)
end

function Cache:_touch(entry)
  self.touches = self.touches + 1
  entry.touch = self.touches
end

function Cache:get(key)
  local e = self.store[key]
  if not e then return nil end
  if e.exp and GetGameTimer() > e.exp then
    self.store[key] = nil
    return nil
  end
  self:_touch(e)
  return e.v
end

function Cache:set(key, value, ttlMs)
  local ttl = ttlMs or self.ttlMs
  local exp = GetGameTimer() + ttl
  self.store[key] = { v = value, exp = exp, touch = 0 }
  self:_touch(self.store[key])

  -- eviction si excede max
  local count = 0
  for _ in pairs(self.store) do count = count + 1 end
  if count <= self.max then return end

  -- buscar el menos tocado
  local minKey, minTouch = nil, nil
  for k, e in pairs(self.store) do
    if not minTouch or (e.touch or 0) < minTouch then
      minTouch = e.touch or 0
      minKey = k
    end
  end
  if minKey then self.store[minKey] = nil end
end

function Cache:delete(key)
  self.store[key] = nil
end

function Cache:clear()
  self.store = {}
  self.touches = 0
end

GTNX_CACHE.new = function(opts) return Cache:new(opts) end

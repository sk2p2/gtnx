GTNX_METRICS = GTNX_METRICS or {}

GTNX_METRICS.types = {
  COUNTER = 'counter',
  GAUGE = 'gauge',
  HIST = 'hist',
}

-- Util: canonical key for metric+tags (stable)
function GTNX_METRICS.key(name, tags)
  if type(tags) ~= 'table' then
    return name
  end

  local parts = {}
  for k, v in pairs(tags) do
    parts[#parts+1] = tostring(k) .. '=' .. tostring(v)
  end
  table.sort(parts)
  return name .. '|' .. table.concat(parts, ',')
end

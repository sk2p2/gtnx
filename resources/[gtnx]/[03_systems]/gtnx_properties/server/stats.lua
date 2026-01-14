GTNX_PROPERTIES_SRV = GTNX_PROPERTIES_SRV or {}
local DB = GTNX_PROPERTIES_SRV.DB

GTNX_PROPERTIES_SRV.Stats = GTNX_PROPERTIES_SRV.Stats or {}
local S = GTNX_PROPERTIES_SRV.Stats

function S.Inc(key)
  DB.Execute([[
    INSERT INTO gtnx_properties_stats (`key`, `value`)
    VALUES (?, 1)
    ON DUPLICATE KEY UPDATE `value` = `value` + 1
  ]], { tostring(key) })
end

function S.GetAll()
  local rows = DB.Query('SELECT `key`, `value` FROM gtnx_properties_stats', {})
  local out = {}
  for _, r in ipairs(rows) do out[r.key] = tonumber(r.value) or 0 end
  return out
end

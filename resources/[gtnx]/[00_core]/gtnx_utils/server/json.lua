GTNX_JSON = GTNX_JSON or {}

function GTNX_JSON.encode(t)
  local ok, s = pcall(json.encode, t)
  if not ok then return '{}' end
  return s
end

function GTNX_JSON.decode(s, fallback)
  if type(s) ~= 'string' or s == '' then return fallback end
  local ok, t = pcall(json.decode, s)
  if not ok then return fallback end
  return t
end

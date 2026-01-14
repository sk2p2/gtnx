local SENSITIVE_KEYS = {
  'password', 'pass', 'pwd',
  'token', 'access_token', 'refresh_token',
  'license', 'sv_licensekey', 'sv_licenseKey',
  'webhook', 'secret', 'api_key', 'apikey',
  'mysql_connection_string',
}

local function isSensitiveKey(k)
  if type(k) ~= 'string' then return false end
  k = k:lower()
  for _, s in ipairs(SENSITIVE_KEYS) do
    if k:find(s, 1, true) then
      return true
    end
  end
  return false
end

local function redactValue(v)
  if v == nil then return nil end
  if type(v) == 'string' then
    if #v <= 4 then return '***' end
    return v:sub(1, 2) .. string.rep('*', math.max(0, #v - 4)) .. v:sub(-2)
  end
  return '***'
end

local function deepRedact(obj, depth)
  depth = depth or 0
  if depth > 6 then return obj end -- anti loops

  if type(obj) ~= 'table' then
    return obj
  end

  local out = {}
  for k, v in pairs(obj) do
    if isSensitiveKey(k) then
      out[k] = redactValue(v)
    elseif type(v) == 'table' then
      out[k] = deepRedact(v, depth + 1)
    else
      out[k] = v
    end
  end
  return out
end

GTNX_AUDIT_REDACT = {
  deep = deepRedact
}

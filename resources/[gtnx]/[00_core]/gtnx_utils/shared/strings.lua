GTNX_STR = GTNX_STR or {}

function GTNX_STR.trim(s)
  if type(s) ~= 'string' then return '' end
  return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

function GTNX_STR.startsWith(s, prefix)
  if type(s) ~= 'string' or type(prefix) ~= 'string' then return false end
  return s:sub(1, #prefix) == prefix
end

function GTNX_STR.safe(s, fallback)
  if type(s) == 'string' and s ~= '' then return s end
  return fallback
end

function GTNX_STR.split(s, sep)
  if type(s) ~= 'string' then return {} end
  sep = sep or '%s'
  local out = {}
  for part in s:gmatch('([^'..sep..']+)') do
    out[#out+1] = part
  end
  return out
end

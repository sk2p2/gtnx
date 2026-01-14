GTNX_FLAGS = GTNX_FLAGS or {}

-- Flags por defecto (se pueden activar por convar gtnx:flag:<name>=1)
GTNX_FLAGS.defaults = {
  ['ui.newhud'] = true,
  ['tax.enabled'] = true,
  ['audit.enabled'] = true,
  ['security.strict'] = true,
}

local function readConvarFlag(name)
  local v = GetConvar(('gtnx:flag:%s'):format(name), '')
  if v == '' then return nil end
  return v == '1' or v == 'true'
end

function GTNX_FLAG(name)
  local cv = readConvarFlag(name)
  if cv ~= nil then return cv end
  local d = GTNX_FLAGS.defaults[name]
  return d == true
end

function GTNX_SET_FLAG_DEFAULT(name, value)
  GTNX_FLAGS.defaults[name] = value == true
end

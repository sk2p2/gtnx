GTNX_VALIDATE = GTNX_VALIDATE or {}

function GTNX_VALIDATE.isTable(x) return type(x) == 'table' end
function GTNX_VALIDATE.isString(x) return type(x) == 'string' end
function GTNX_VALIDATE.isNumber(x) return type(x) == 'number' end
function GTNX_VALIDATE.isBool(x) return type(x) == 'boolean' end

function GTNX_VALIDATE.nonEmptyString(x)
  return type(x) == 'string' and x ~= ''
end

function GTNX_VALIDATE.inRange(n, a, b)
  if type(n) ~= 'number' then return false end
  return n >= a and n <= b
end

function GTNX_VALIDATE.require(cond, msg)
  if cond then return true end
  return false, msg or 'invalid'
end

function GTNX_VALIDATE.pick(t, keys)
  local out = {}
  if type(t) ~= 'table' then return out end
  for _, k in ipairs(keys or {}) do
    out[k] = t[k]
  end
  return out
end

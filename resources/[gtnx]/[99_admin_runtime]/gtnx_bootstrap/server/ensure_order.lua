GTNX_BOOT = GTNX_BOOT or {}
GTNX_BOOT.order = GTNX_BOOT.order or {}
GTNX_BOOT.health = GTNX_BOOT.health or { ready=false, checks={}, lastRunAt=0 }

local function now() return os.time() end
local function resState(name) return GetResourceState(name) end
local function started(name) return resState(name) == 'started' end

local function log(level, msg, data)
  local p = ('[gtnx_bootstrap] [%s] %s'):format(level, msg)
  if GetResourceState('gtnx_utils') == 'started' and exports.gtnx_utils then
    pcall(function()
      exports.gtnx_utils:Log(level, msg, data or {})
    end)
  else
    print(p)
    if data then
      local ok, j = pcall(function() return json.encode(data) end)
      if ok then print('[gtnx_bootstrap] data='..j) end
    end
  end
end

local function audit(ev, payload)
  if GetResourceState('gtnx_audit') ~= 'started' or not exports.gtnx_audit then return end
  pcall(function() exports.gtnx_audit:Write(ev, payload) end)
end

local function parseCsv(s)
  s = tostring(s or '')
  local out = {}
  for part in s:gmatch('[^,]+') do
    part = part:gsub('^%s+',''):gsub('%s+$','')
    if part ~= '' then out[#out+1] = part end
  end
  return out
end

-- Lista recomendada (podés override con convar)
local DEFAULT_SOFT_ENSURE = {
  -- db + core first
  'oxmysql',
  'gtnx_utils',
  'gtnx_db',
  'gtnx_audit',
  'gtnx_metrics',
  'gtnx_power',
  'gtnx_core',

  -- data/ui next
  'gtnx_data',
  'gtnx_ui_kit',
}

-- convar: gtnx:bootstrapSoftEnsure = "res1,res2,res3"
local function getSoftEnsureList()
  local csv = GetConvar('gtnx:bootstrapSoftEnsure', '')
  if csv ~= '' then return parseCsv(csv) end
  return DEFAULT_SOFT_ENSURE
end

-- Evitar loops: intentamos ensure una sola vez por resource
local ensuredOnce = {}

local function softEnsure(name)
  if ensuredOnce[name] then return end
  ensuredOnce[name] = true

  if started(name) then return end
  local st = resState(name)
  log('WARN', ('Soft ensure "%s" (state=%s)'):format(name, st), { resource=name, state=st })
  audit('bootstrap.softEnsure', { resource=name, state=st })

  -- Esto funciona si txadmin/server permite comandos; si no, no rompe nada.
  ExecuteCommand(('ensure %s'):format(name))
end

-- Public: se llama una vez al principio
function GTNX_BOOT.SoftEnsureCore()
  for _, r in ipairs(getSoftEnsureList()) do
    softEnsure(r)
  end
end

-- Public: validar orden (solo warning)
function GTNX_BOOT.CheckOrder(expected)
  expected = expected or getSoftEnsureList()
  local issues = {}

  for _, r in ipairs(expected) do
    if not started(r) then
      issues[#issues+1] = { resource=r, problem='not_started', state=resState(r) }
    end
  end

  if #issues > 0 then
    log('WARN', 'Order/deps not fully started yet.', { issues=issues })
    audit('bootstrap.orderIssues', { issues=issues })
    return false, issues
  end

  return true, {}
end

-- Auto-run at startup
CreateThread(function()
  Wait(1500)
  GTNX_BOOT.SoftEnsureCore()
end)

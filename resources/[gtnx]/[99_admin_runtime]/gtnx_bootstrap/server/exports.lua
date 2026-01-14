GTNX_BOOT = GTNX_BOOT or {}
GTNX_BOOT.health = GTNX_BOOT.health or { ready=false, checks={}, lastRunAt=0 }

-- Exports para panel/discord/owner scripts
exports('IsReady', function()
  return GTNX_BOOT.health.ready == true
end)

exports('GetHealth', function()
  return GTNX_BOOT.health
end)

exports('RunChecks', function()
  if type(GTNX_BOOT.RunChecks) == 'function' then
    return GTNX_BOOT.RunChecks()
  end
  return false, { ready=false, checks={}, lastRunAt=os.time() }
end)

exports('RegisterCheck', function(key, fn)
  if type(GTNX_BOOT.RegisterCheck) == 'function' then
    return GTNX_BOOT.RegisterCheck(key, fn)
  end
  return false
end)

exports('SoftEnsureCore', function()
  if type(GTNX_BOOT.SoftEnsureCore) == 'function' then
    GTNX_BOOT.SoftEnsureCore()
    return true
  end
  return false
end)

exports('CheckOrder', function(expected)
  if type(GTNX_BOOT.CheckOrder) == 'function' then
    return GTNX_BOOT.CheckOrder(expected)
  end
  return false, {}
end)

-- Comandos (solo consola por seguridad)
RegisterCommand('gtnx:health', function(src)
  if src ~= 0 then return end
  local ok, h = exports.gtnx_bootstrap:RunChecks()
  print('[gtnx_bootstrap] ready='..tostring(ok))
  print(json.encode(h, { indent=true }))
end, true)

RegisterCommand('gtnx:ensurecore', function(src)
  if src ~= 0 then return end
  exports.gtnx_bootstrap:SoftEnsureCore()
  print('[gtnx_bootstrap] soft ensure fired.')
end, true)

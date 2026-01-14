local function ensureStarted(res)
  return GetResourceState(res) == 'started'
end

local function bootChecks()
  print(('[gtnx_core] %s %s (protocol %d)'):format(GTNX_VERSION.name, GTNX_VERSION.core, GTNX_VERSION.protocol))
  print('[gtnx_core] ' .. GTNX_LOCALE.server_booting)

  if not ensureStarted('oxmysql') then
    print('[gtnx_core] ERROR: oxmysql no está started.')
  end

  -- Opcional: si no está gtnx_audit no pasa nada.
  if GTNX_FLAG('audit.enabled') and not ensureStarted('gtnx_audit') then
    print('[gtnx_core] WARN: audit flag ON pero gtnx_audit no está started.')
  end
end

CreateThread(function()
  Wait(0)
  bootChecks()
end)

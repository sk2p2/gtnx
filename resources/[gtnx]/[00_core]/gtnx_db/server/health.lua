local function checkDb()
  local ok, res = pcall(function()
    local r = GTNX_DB.Query('SELECT 1 AS ok', {})
    return r and r[1] and r[1].ok == 1
  end)
  return ok and res == true
end

-- Exportable health (para owner panel / bot)
function GTNX_DB_Health()
  return {
    dbReady = GTNX_DB.IsReady(),
    dbPing = checkDb(),
    resource = GetCurrentResourceName(),
    ts = os.time()
  }
end

-- Comando consola
RegisterCommand('gtnx_db_health', function(src)
  if src ~= 0 then return end
  local h = GTNX_DB_Health()
  print(('[gtnx_db] ready=%s ping=%s ts=%d'):format(tostring(h.dbReady), tostring(h.dbPing), h.ts))
end, true)

-- Evento para que otros resources consulten (server-side)
RegisterNetEvent('gtnx:db:health', function(cbEvent)
  local src = source
  local h = GTNX_DB_Health()
  if cbEvent and type(cbEvent) == 'string' then
    TriggerClientEvent(cbEvent, src, h)
  else
    TriggerClientEvent('gtnx:db:health:result', src, h)
  end
end)

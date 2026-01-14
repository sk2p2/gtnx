local Retention = {
  days = 30,           -- default: 30 días
  runEveryHours = 6,   -- corre cada 6 horas
}

local function runRetention()
  local sql = [[
    DELETE FROM gtnx_audit_log
    WHERE ts < (NOW(3) - INTERVAL ? DAY)
  ]]
  exports.oxmysql:execute(sql, { Retention.days })
end

CreateThread(function()
  while true do

    Wait(120000)
    runRetention()

    
    Wait(Retention.runEveryHours * 60 * 60 * 1000)
  end
end)


RegisterCommand('gtnx_audit_retention', function(src, args)
  if src ~= 0 then return end -- solo consola
  local days = tonumber(args[1])
  if not days or days < 1 or days > 365 then
    print('[gtnx_audit] usage: gtnx_audit_retention <1..365>')
    return
  end
  Retention.days = days
  print(('[gtnx_audit] retention set to %d days'):format(days))
  runRetention()
end, true)

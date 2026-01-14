exports('Notify', function(msg, typ)
  TriggerEvent('gtnx:veh:notify', msg, typ or 'info')
end)

exports('Notify', function(msg, typ)
  TriggerEvent('gtnx:tax:notify', msg, typ or 'info')
end)

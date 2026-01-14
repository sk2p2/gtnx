exports('Notify', function(msg, typ)
  TriggerEvent('gtnx:support:notify', msg, typ or 'info')
end)

exports('OpenUI', function()
  ExecuteCommand(GTNX_DRUGS.cfg.commands.ui or 'drugs')
end)

exports('ApplyLocalFX', function(payload)
  TriggerEvent('gtnx:drugs:applyEffects', payload)
end)

exports('Play', function(name)
  TriggerEvent('gtnx:emotes:play', tostring(name or ''))
end)

exports('Stop', function()
  TriggerEvent('gtnx:emotes:stop')
end)

exports('IsPlaying', function()
  return true -- lightweight: we rely on UI/command usage, if needed we can track state export later
end)

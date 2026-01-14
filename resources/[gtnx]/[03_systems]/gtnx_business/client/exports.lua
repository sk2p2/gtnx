exports('OpenBoss', function(bizId)
  ExecuteCommand(('boss %s'):format(tostring(bizId)))
end)
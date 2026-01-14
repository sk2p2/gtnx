exports('GetPlayer', function(src)
  return GTNX_PLAYERS.Get(src)
end)

exports('GetIdentifiers', function(src)
  return GTNX_IDENT.GetAll(src)
end)

exports('GetPrimaryIdentifier', function(src)
  return GTNX_IDENT.Primary(src)
end)

exports('SetActiveCharacter', function(src, characterId)
  return GTNX_CHAR.SetActive(src, characterId)
end)

exports('GetActiveCharacter', function(src)
  return GTNX_CHAR.GetActive(src)
end)

exports('HasPermission', function(src, cap)
  return GTNX_PERMISSIONS.Has(src, cap)
end)

exports('RegisterRPC', function(name, fn, opts)
  return GTNX.RPC.Register(name, fn, opts)
end)

exports('CallClientRPC', function(src, name, payload, timeoutMs)
  return GTNX.RPC.CallClient(src, name, payload, timeoutMs)
end)

exports('RegisterCallback', function(name, fn)
  return GTNX_CB.Register(name, fn)
end)

exports('Flag', function(name)
  return GTNX_FLAG(name)
end)

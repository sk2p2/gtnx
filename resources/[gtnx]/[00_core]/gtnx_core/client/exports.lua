exports('RPC', function(name, payload, timeoutMs)
  return GTNX.RPC.Call(name, payload, timeoutMs)
end)

exports('Callback', function(name, payload, timeoutMs)
  return GTNX.CallCallback(name, payload, timeoutMs)
end)

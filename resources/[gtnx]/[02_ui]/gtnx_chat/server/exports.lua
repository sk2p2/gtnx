exports('Send', function(src, channel, msg, opts)
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return false end
  GTNX_CHAT_SRV.Route(src, tostring(channel or 'ic'), clean, opts)
  return true
end)

exports('System', function(srcOrAll, msg)
  GTNX_CHAT_SRV.PushSystem(srcOrAll, msg)
end)

exports('Broadcast', function(channel, msg, opts)
  -- src=0 para “Sistema/Server”
  GTNX_CHAT_SRV.Route(0, tostring(channel or 'system'), tostring(msg or ''), opts)
end)

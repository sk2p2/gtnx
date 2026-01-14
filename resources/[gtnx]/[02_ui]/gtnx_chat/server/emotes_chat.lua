GTNX_CHAT_SRV = GTNX_CHAT_SRV or {}

RegisterCommand('me', function(src, args)
  local msg = table.concat(args, ' ')
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return end
  GTNX_CHAT_SRV.Route(src, 'me', clean, { title = '/me' })
end, false)

RegisterCommand('do', function(src, args)
  local msg = table.concat(args, ' ')
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return end
  GTNX_CHAT_SRV.Route(src, 'do', clean, { title = '/do' })
end, false)

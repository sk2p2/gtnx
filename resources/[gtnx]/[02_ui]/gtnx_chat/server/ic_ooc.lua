GTNX_CHAT_SRV = GTNX_CHAT_SRV or {}

RegisterNetEvent('gtnx:chat:send', function(channel, msg)
  local src = source
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then
    if clean == 'rate' then
      GTNX_CHAT_SRV.PushSystem(src, 'Estás enviando mensajes muy rápido.')
    end
    return
  end

  channel = tostring(channel or 'ic')

  -- map aliases
  if channel == 'doo' then channel = 'do' end

  GTNX_CHAT_SRV.Route(src, channel, clean)
end)

-- Comandos IC / OOC
RegisterCommand('ooc', function(src, args)
  local msg = table.concat(args, ' ')
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return end
  GTNX_CHAT_SRV.Route(src, 'ooc', clean)
end, false)

RegisterCommand('low', function(src, args)
  local msg = table.concat(args, ' ')
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return end
  GTNX_CHAT_SRV.Route(src, 'low', clean)
end, false)

RegisterCommand('s', function(src, args)
  local msg = table.concat(args, ' ')
  local ok, clean = GTNX_CHAT_SRV.CanSend(src, msg)
  if not ok then return end
  GTNX_CHAT_SRV.Route(src, 'shout', clean)
end, false)

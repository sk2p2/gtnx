local function notify(text, typ)
  typ = typ or 'info'
  if GTNX_PHONE.cfg.preferUiKit and GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Phone', text=text, ms=2400 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3PHONE', text } })
  end
end

-- push realtime SMS
RegisterNetEvent('gtnx:phone:push:sms', function(msg)
  SendNUIMessage({ type='phone:pushSMS', data=msg })
  notify(('SMS de %s: %s'):format(msg.from or '???', msg.body or ''), 'info')
end)

-- push dispatch (global) - más adelante lo limitamos a staff
RegisterNetEvent('gtnx:phone:push:dispatch', function(call)
  -- no spamear a todos en producción; por ahora sirve de test
end)

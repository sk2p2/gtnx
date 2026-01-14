exports('Open', function()
  SetNuiFocus(true, true)
  SendNUIMessage({ type='chat:setOpen', open=true })
end)

exports('Close', function()
  SetNuiFocus(false, false)
  SendNUIMessage({ type='chat:setOpen', open=false })
end)

CreateThread(function()
  Wait(1000)
  while true do
    -- heartbeat cada 45s
    TriggerServerEvent('gtnx:economy:heartbeat')
    Wait(45000)
  end
end)

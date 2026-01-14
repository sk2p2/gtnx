local last = {}

RegisterNetEvent('gtnx:accounts:receiptDetails', function(entry)
  last = entry or {}
end)

RegisterCommand('receipt', function()
  if not last or not last.kind then
    TriggerEvent('chat:addMessage', { args = { '^3Receipt', 'No hay recibos recientes.' } })
    return
  end

  local msg = ('%s | amount=%s | wallet=%s | reason=%s'):format(
    tostring(last.kind),
    tostring(last.amount or '?'),
    tostring(last.wallet or '?'),
    tostring(last.reason or '?')
  )
  TriggerEvent('chat:addMessage', { args = { '^3Receipt', msg } })
end, false)

exports('GetLastReceipt', function()
  return last
end)

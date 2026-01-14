local function notify(msg, typ)
  typ = typ or 'info'
  if GTNX_TAX.cfg.notify.useUiKitIfPresent and GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Impuestos', text=msg, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3TAX', msg } })
  end
end

RegisterNetEvent('gtnx:tax:notify', notify)

RegisterCommand('tax', function()
  if GetResourceState('gtnx_tax') ~= 'started' or not exports.gtnx_tax then
    notify('Sistema de impuestos no disponible.', 'error')
    return
  end

  local rows = exports.gtnx_tax:ListMyOpenInvoices(PlayerId()) -- ojo: PlayerId no es src server
  -- No podemos llamar exports server-side desde client así.
  notify('Usá el panel o comando server (/taxpay).', 'info')
end, false)

-- Este recurso está pensado para UI/panel: se muestra por eventos desde server.
RegisterNetEvent('gtnx:tax:pushDue', function(payload)
  payload = payload or {}
  local total = tonumber(payload.total) or 0
  if total <= 0 then return end
  if GTNX_TAX.cfg.notify.showDetailedBreakdown and payload.lines then
    notify(('Tenés impuestos pendientes: $%d'):format(total), 'error')
    for _, l in ipairs(payload.lines) do
      notify(('%s: $%d (vence %s)'):format(l.kind, l.amount, l.due), 'info')
    end
  else
    notify(('Tenés impuestos pendientes: $%d'):format(total), 'error')
  end
end)

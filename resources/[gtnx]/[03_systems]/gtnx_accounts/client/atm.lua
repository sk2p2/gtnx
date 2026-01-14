local function notify(t, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='ATM', text=t, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3ATM', t } })
  end
end

local function promptNumber(title, text)
  if GetResourceState('gtnx_ui_kit') ~= 'started' then return nil end
  local v = exports.gtnx_ui_kit:Prompt({
    title = title,
    text = text,
    placeholder = '1000',
    default = '',
    maxLen = 9,
    pattern = '^[0-9]+$',
    ok = 'Aceptar',
    cancel = 'Cancelar'
  })
  if not v then return nil end
  local n = tonumber(v)
  if not n then return nil end
  n = math.floor(math.abs(n))
  if n < 1 then return nil end
  return n
end

local function promptOwnerId()
  if GetResourceState('gtnx_ui_kit') ~= 'started' then return nil end
  local v = exports.gtnx_ui_kit:Prompt({
    title='Transferir',
    text='Pegá el ownerId del destinatario (license:/fivem:/etc).',
    placeholder='license:xxxxxxxx',
    default='',
    maxLen=128,
    pattern='^[%w%:%._%-]+$',
    ok='Continuar',
    cancel='Cancelar'
  })
  return v
end

RegisterCommand('atm', function()
  if GetResourceState('gtnx_ui_kit') ~= 'started' then
    notify('Falta gtnx_ui_kit para el menu ATM.', 'error')
    return
  end

  local ok = exports.gtnx_ui_kit:Confirm({
    title='ATM',
    text='¿Qué querés hacer?\n\nTIP: Usá /atmdeposit, /atmwithdraw, /atmtransfer para directo.',
    yes='Ok',
    no='Cerrar'
  })
  if ok then
    notify('Comandos: /atmdeposit /atmwithdraw /atmtransfer', 'info')
  end
end, false)

RegisterCommand('atmdeposit', function()
  local amt = promptNumber('Depósito', 'Monto a depositar (cash -> bank)')
  if not amt then return notify('Monto inválido.', 'error') end

  TriggerServerEvent('gtnx:accounts:atmDeposit', amt)
end, false)

RegisterCommand('atmwithdraw', function()
  local amt = promptNumber('Extracción', 'Monto a extraer (bank -> cash)')
  if not amt then return notify('Monto inválido.', 'error') end

  TriggerServerEvent('gtnx:accounts:atmWithdraw', amt)
end, false)

RegisterCommand('atmtransfer', function()
  local toOwner = promptOwnerId()
  if not toOwner then return end

  local amt = promptNumber('Transferencia', 'Monto a transferir (bank -> bank)')
  if not amt then return notify('Monto inválido.', 'error') end

  TriggerServerEvent('gtnx:accounts:atmTransfer', toOwner, amt)
end, false)

-- Server replies receipts
RegisterNetEvent('gtnx:accounts:receipt', function(r)
  r = r or {}
  if r.kind == 'deposit' then
    notify(('Depósito OK: $%d a banco.'):format(r.amount or 0), 'success')
  elseif r.kind == 'withdraw' then
    notify(('Extracción OK: $%d a efectivo.'):format(r.amount or 0), 'success')
  elseif r.kind == 'transfer_out' then
    notify(('Transferencia OK: $%d enviado.'):format(r.amount or 0), 'success')
  else
    notify('Operación OK.', 'success')
  end
end)

-- Server error feedback
RegisterNetEvent('gtnx:accounts:error', function(code)
  code = tostring(code or 'error')
  notify(('Error: %s'):format(code), 'error')
end)

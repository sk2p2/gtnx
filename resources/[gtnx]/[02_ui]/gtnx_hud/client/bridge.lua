GTNX_HUD = GTNX_HUD or {}

local lastPayload = nil

local function shallowEqual(a, b)
  if a == b then return true end
  if type(a) ~= 'table' or type(b) ~= 'table' then return false end
  for k, v in pairs(a) do
    if b[k] ~= v then return false end
  end
  for k, _ in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end

local function send(typeName, data)
  SendNUIMessage({ type = typeName, data = data })
end

function GTNX_HUD.Push(payload)
  if type(payload) ~= 'table' then return end
  if lastPayload and shallowEqual(lastPayload, payload) then return end
  lastPayload = payload
  send('hud:update', payload)
end

function GTNX_HUD.Notify(opts)
  if type(opts) ~= 'table' then
    opts = { text = tostring(opts or '') }
  end
  send('notify:push', opts)
end

-- Events (para otros resources)
RegisterNetEvent('gtnx:hud:set', function(payload)
  GTNX_HUD.Push(payload)
end)

RegisterNetEvent('gtnx:hud:notify', function(opts)
  GTNX_HUD.Notify(opts)
end)

-- Exports
exports('Set', function(payload)
  GTNX_HUD.Push(payload)
end)

exports('Notify', function(opts)
  GTNX_HUD.Notify(opts)
end)

-- Debug command
RegisterCommand('gtnx_hud_test', function()
  GTNX_HUD.Notify({ type='info', title='GTNX', text='HUD cargado OK', ms=2500 })
end, false)

local function nuiOk(cb, data) cb({ ok=true, data=data }) end
local function nuiErr(cb, err, data) cb({ ok=false, err=err, data=data }) end

RegisterNUICallback('owner:close', function(_, cb)
  TriggerEvent('gtnx:owner:close')
  nuiOk(cb, true)
end)

RegisterNUICallback('owner:call', function(body, cb)
  -- body: { action, payload }
  TriggerServerEvent('gtnx:owner:call', body or {})
  nuiOk(cb, true)
end)

RegisterNetEvent('gtnx:owner:reply', function(reply)
  SendNUIMessage({ type='owner:reply', data=reply })
end)

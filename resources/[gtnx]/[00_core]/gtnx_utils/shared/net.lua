GTNX_NET = GTNX_NET or {}

-- Wrapper para TriggerServerEvent/TriggerEvent con payload safe
function GTNX_NET.safeTrigger(name, payload)
  if type(payload) ~= 'table' then payload = {} end
  TriggerServerEvent(name, payload)
end

function GTNX_NET.safeLocal(name, payload)
  if type(payload) ~= 'table' then payload = {} end
  TriggerEvent(name, payload)
end

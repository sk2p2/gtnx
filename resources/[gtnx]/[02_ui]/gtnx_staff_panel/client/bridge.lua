local pending = {}
local reqSeq = 0

local function newReqId()
  reqSeq = reqSeq + 1
  return ('%d:%d'):format(GetGameTimer(), reqSeq)
end

RegisterNetEvent('gtnx:staffpanel:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

local function requestServer(action, payload)
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:staffpanel:req', reqId, action, payload or {})
  local r = Citizen.Await(p)
  return r
end

RegisterNUICallback('staff:close', function(_, cb)
  TriggerEvent('gtnx:staffpanel:close')
  cb({ ok=true })
end)

RegisterNUICallback('staff:req', function(body, cb)
  body = body or {}
  local action = tostring(body.action or '')
  local payload = body.payload or {}
  if action == '' then
    cb({ ok=false, err='bad_action' })
    return
  end
  local r = requestServer(action, payload)
  cb(r)
end)

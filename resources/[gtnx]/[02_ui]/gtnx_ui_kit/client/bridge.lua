local pending = {}
local seq = 0

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function setFocus(state)
  SetNuiFocus(state, state)
  SetNuiFocusKeepInput(not state)
end

-- NUI -> Lua response (confirm/prompt)
RegisterNUICallback('uikit:respond', function(body, cb)
  body = body or {}
  local reqId = tostring(body.reqId or '')
  local ok = body.ok == true
  local data = body.data

  local p = pending[reqId]
  if p then
    pending[reqId] = nil
    p:resolve({ ok = ok, data = data })
  end

  -- si fue modal, cerramos focus
  setFocus(false)

  cb({ ok = true })
end)

-- Export: Notify
exports('Notify', function(opts)
  -- opts: {type,title,text,ms}
  SendNUIMessage({ type='uikit:notify', data=opts or {} })
end)

-- Export: Progress
exports('Progress', function(opts)
  -- opts: {id,label,percent,show} | percent nil => spinner
  SendNUIMessage({ type='uikit:progress', data=opts or {} })
end)

-- Export: Confirm (promise)
exports('Confirm', function(opts)
  -- opts: {title,text,yes,no,danger}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p

  setFocus(true)
  SendNUIMessage({ type='uikit:confirm', data=(opts or {}), reqId=reqId })

  local r = Citizen.Await(p)
  return r.ok == true
end)

-- Export: Prompt (promise)
exports('Prompt', function(opts)
  -- opts: {title,text,placeholder,default,maxLen,pattern,ok,cancel}
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p

  setFocus(true)
  SendNUIMessage({ type='uikit:prompt', data=(opts or {}), reqId=reqId })

  local r = Citizen.Await(p)
  if r.ok ~= true then return nil end
  return r.data and r.data.value or nil
end)

-- Helpers global events (por si querés disparar desde otros resources sin exports)
RegisterNetEvent('gtnx:uikit:notify', function(opts)
  SendNUIMessage({ type='uikit:notify', data=opts or {} })
end)

RegisterNetEvent('gtnx:uikit:progress', function(opts)
  SendNUIMessage({ type='uikit:progress', data=opts or {} })
end)

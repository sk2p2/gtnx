GTNX_OWNER_SRV = GTNX_OWNER_SRV or {}

local function validRes(name)
  if type(name) ~= 'string' then return false end
  name = name:gsub('%s+', '')
  if name == '' then return false end
  -- allow letters numbers _ - [ ] .
  return name:match('^[%w%[%]_%-%./]+$') ~= nil
end

function GTNX_OWNER_SRV.EnsureResource(src, payload, reply)
  local res = tostring(payload.resource or '')
  if not validRes(res) then return reply(src, GTNX_OWNER.actions.ENSURE_RESOURCE, false, nil, 'bad_resource') end
  ExecuteCommand(('ensure %s'):format(res))
  reply(src, GTNX_OWNER.actions.ENSURE_RESOURCE, true, { resource=res })
end

function GTNX_OWNER_SRV.StopResource(src, payload, reply)
  local res = tostring(payload.resource or '')
  if not validRes(res) then return reply(src, GTNX_OWNER.actions.STOP_RESOURCE, false, nil, 'bad_resource') end
  ExecuteCommand(('stop %s'):format(res))
  reply(src, GTNX_OWNER.actions.STOP_RESOURCE, true, { resource=res })
end

function GTNX_OWNER_SRV.RestartResource(src, payload, reply)
  local res = tostring(payload.resource or '')
  if not validRes(res) then return reply(src, GTNX_OWNER.actions.RESTART_RESOURCE, false, nil, 'bad_resource') end
  ExecuteCommand(('restart %s'):format(res))
  reply(src, GTNX_OWNER.actions.RESTART_RESOURCE, true, { resource=res })
end

function GTNX_OWNER_SRV.RefreshResources(src, _, reply)
  ExecuteCommand('refresh')
  reply(src, GTNX_OWNER.actions.REFRESH, true, { ok=true })
end

function GTNX_OWNER_SRV.RestartServer(src, payload, reply)
  -- payload.confirm debe ser true
  if payload.confirm ~= true then
    return reply(src, GTNX_OWNER.actions.RESTART_SERVER, false, nil, 'confirm_required')
  end
  ExecuteCommand('restart')
  reply(src, GTNX_OWNER.actions.RESTART_SERVER, true, { ok=true })
end

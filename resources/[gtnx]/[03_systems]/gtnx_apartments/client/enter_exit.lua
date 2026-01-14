local currentNear = nil
local inside = false
local insideUnit = nil
local saved = nil

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Apartments', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Apartments', text } })
  end
end

local function getInterior(interiorId)
  for _, it in ipairs(GTNX_APTS.cfg.interiors) do
    if it.id == interiorId then return it end
  end
  return GTNX_APTS.cfg.interiors[1]
end

-- simple proximity markers based on DB catalog (pulled by NUI usually).
-- Here we fetch periodically a lightweight list from server (catalog) for markers.
local unitsCache = {}
local lastFetch = 0

local pending = {}
local seq = 0
local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

RegisterNetEvent('gtnx:apts:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

local function fetchCatalog()
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:apts:req', reqId, 'catalog', {})
  local r = Citizen.Await(p)
  if r.ok and r.data and r.data.units then
    unitsCache = r.data.units
  end
end

-- Enter/Exit - request enter handled by server? (we do local teleport + server bucket on enter via event)
RegisterNetEvent('gtnx:apts:enterClient', function(unit)
  if inside then return end
  if not unit then return end

  local ped = PlayerPedId()
  saved = { pos = GetEntityCoords(ped), h = GetEntityHeading(ped) }
  inside = true
  insideUnit = unit

  -- routing bucket
  TriggerServerEvent('gtnx:apts:setBucket', tonumber(unit.id))

  local it = getInterior(unit.interiorId or unit.interior_id)
  SetEntityCoords(ped, it.inside.x, it.inside.y, it.inside.z, false, false, false, false)
  SetEntityHeading(ped, it.heading or 0.0)

  notify(('Entraste a %s - %s'):format(unit.building or 'Apt', unit.unitLabel or ('#'..tostring(unit.id))), 'success')
end)

RegisterNetEvent('gtnx:apts:exitClient', function()
  if not inside then return end
  local ped = PlayerPedId()

  inside = false
  insideUnit = nil

  TriggerServerEvent('gtnx:apts:clearBucket')

  if saved and saved.pos then
    SetEntityCoords(ped, saved.pos.x, saved.pos.y, saved.pos.z, false, false, false, false)
    SetEntityHeading(ped, saved.h or 0.0)
  end
  saved = nil

  notify('Saliste del departamento.', 'info')
end)

-- Main loop markers
CreateThread(function()
  while true do
    Wait(0)

    local now = GetGameTimer()
    if now - lastFetch > 15000 then
      lastFetch = now
      fetchCatalog()
    end

    local ped = PlayerPedId()
    local p = GetEntityCoords(ped)

    currentNear = nil

    -- inside: show exit hint
    if inside and insideUnit then
      DrawMarker(1, p.x, p.y, p.z - 1.0, 0.0,0.0,0.0, 0.0,0.0,0.0, 0.6,0.6,0.25, 255,255,255,90, false,true,2,false,nil,nil,false)
      BeginTextCommandDisplayHelp('STRING')
      AddTextComponentSubstringPlayerName('~INPUT_CONTEXT~ Salir del depto')
      EndTextCommandDisplayHelp(0, false, true, 1)

      if IsControlJustPressed(0, GTNX_APTS.cfg.interactKey) then
        TriggerEvent('gtnx:apts:tryExit')
      end
      goto cont
    end

    -- outside markers
    for _, u in ipairs(unitsCache) do
      local e = u.entry
      if e and e.x and e.y and e.z then
        local dist = #(p - vector3(e.x, e.y, e.z))
        if dist < (GTNX_APTS.cfg.markers.drawDist or 18.0) then
          DrawMarker(1, e.x, e.y, e.z - 1.0, 0.0,0.0,0.0, 0.0,0.0,0.0, 0.8,0.8,0.28, 255,255,255,85, false,true,2,false,nil,nil,false)
        end
        if dist < (GTNX_APTS.cfg.markers.interactDist or 1.6) then
          currentNear = u
        end
      end
    end

    if currentNear then
      BeginTextCommandDisplayHelp('STRING')
      AddTextComponentSubstringPlayerName(('~INPUT_CONTEXT~ %s (%s)'):format(currentNear.building or 'Apartments', currentNear.unitLabel or ('#'..currentNear.id)))
      EndTextCommandDisplayHelp(0, false, true, 1)

      if IsControlJustPressed(0, GTNX_APTS.cfg.interactKey) then
        TriggerEvent('gtnx:apts:tryEnter', currentNear.id)
      end
    end

    ::cont::
  end
end)

-- Request enter/exit to server (checks access)
RegisterNetEvent('gtnx:apts:tryEnter', function(unitId)
  unitId = tonumber(unitId)
  if not unitId then return end
  TriggerServerEvent('gtnx:apts:enter', unitId)
end)

RegisterNetEvent('gtnx:apts:tryExit', function()
  TriggerEvent('gtnx:apts:exitClient')
end)

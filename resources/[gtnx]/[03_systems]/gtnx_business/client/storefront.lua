local pending = {}
local seq = 0
local locations = {}
local lastFetch = 0

local function newReqId()
  seq = seq + 1
  return ('%d:%d'):format(GetGameTimer(), seq)
end

local function notify(text, typ)
  typ = typ or 'info'
  if GetResourceState('gtnx_ui_kit') == 'started' and exports.gtnx_ui_kit then
    exports.gtnx_ui_kit:Notify({ type=typ, title='Business', text=text, ms=2600 })
  else
    TriggerEvent('chat:addMessage', { args = { '^3Business', text } })
  end
end

RegisterNetEvent('gtnx:biz:resp', function(reqId, ok, data, err)
  local p = pending[reqId]
  if not p then return end
  pending[reqId] = nil
  p:resolve({ ok=ok==true, data=data, err=err })
end)

local function request(action, payload)
  local reqId = newReqId()
  local p = promise.new()
  pending[reqId] = p
  TriggerServerEvent('gtnx:biz:req', reqId, action, payload or {})
  return Citizen.Await(p)
end

RegisterNetEvent('gtnx:biz:toast', function(msg, typ)
  notify(msg, typ or 'info')
end)

-- Buy endpoint (server) kept simple via dedicated event
RegisterNetEvent('gtnx:biz:buyResult', function(ok, err)
  if ok then
    notify('Compra realizada.', 'success')
  else
    notify('Error: '..tostring(err or 'failed'), 'error')
  end
end)

-- Periodic fetch locations
CreateThread(function()
  while true do
    Wait(0)
    local now = GetGameTimer()
    if now - lastFetch > 15000 then
      lastFetch = now
      local r = request('locations', {})
      if r.ok and r.data and r.data.locations then
        locations = r.data.locations
      end
    end

    local ped = PlayerPedId()
    local p = GetEntityCoords(ped)

    local near = nil
    local best = 9999.0

    for _, l in ipairs(locations) do
      local dist = #(p - vector3(l.x, l.y, l.z))
      if dist < (GTNX_BIZ.cfg.storefront.drawDist or 20.0) then
        DrawMarker(1, l.x, l.y, l.z - 1.0, 0.0,0.0,0.0, 0.0,0.0,0.0, 0.85,0.85,0.28, 255,255,255,85, false,true,2,false,nil,nil,false)
      end
      if dist < best and dist < (GTNX_BIZ.cfg.storefront.interactDist or 1.6) then
        best = dist
        near = l
      end
    end

    if near then
      BeginTextCommandDisplayHelp('STRING')
      AddTextComponentSubstringPlayerName(('~INPUT_CONTEXT~ Comprar (%s)'):format(near.biz.label or 'Negocio'))
      EndTextCommandDisplayHelp(0, false, true, 1)

      if IsControlJustPressed(0, GTNX_BIZ.cfg.interactKey) then
        OpenStorefront(near.bizId)
      end
    end
  end
end)

function OpenStorefront(bizId)
  CreateThread(function()
    local r = request('bossData', { bizId=bizId }) -- reuse to get stock; role might be nil -> server blocks normally
    -- For storefront public, we do a public request: call bossData only if you have role. So here: ask stock via exports? We'll just prompt "sin rol" fallback:
    if not r.ok then
      -- request stock by opening a minimal server endpoint using direct event:
      TriggerServerEvent('gtnx:biz:storefrontOpen', bizId)
      return
    end
  end)
end

-- Storefront open from server sends stock list
RegisterNetEvent('gtnx:biz:storefrontData', function(bizId, bizLabel, stock)
  stock = stock or {}
  if #stock == 0 then
    notify('No hay stock.', 'warn')
    return
  end

  -- Pick item
  local options = {}
  for _, it in ipairs(stock) do
    if (it.priceBuy or 0) > 0 and (it.stock or 0) > 0 then
      options[#options+1] = it
    end
  end

  if #options == 0 then
    notify('No hay items a la venta.', 'warn')
    return
  end

  -- Simple: prompt item name (you can replace with your gtnx_menu later)
  local item = exports.gtnx_ui_kit and exports.gtnx_ui_kit:Prompt({
    title = bizLabel or 'Negocio',
    text = 'Escribí el ITEM (ej: water) de la lista disponible.\n\nTip: luego hacemos menú visual pro.',
    placeholder = options[1].item,
    default = options[1].item,
    maxLen = 48,
    pattern = '^[%w%:%._%-]+$',
    ok = 'Elegir',
    cancel = 'Cancelar'
  }) or nil

  if not item then return end

  local qty = exports.gtnx_ui_kit and exports.gtnx_ui_kit:Prompt({
    title = 'Cantidad',
    text = 'Cantidad a comprar:',
    placeholder = '1',
    default = '1',
    maxLen = 3,
    pattern = '^[0-9]+$',
    ok = 'Comprar',
    cancel = 'Cancelar'
  }) or nil

  if not qty then return end
  local qn = tonumber(qty)
  if not qn or qn < 1 then return end

  RegisterNetEvent('gtnx:biz:storefrontOpen', function(bizId)
  local src = source
  bizId = tonumber(bizId)
  if not bizId then
    TriggerClientEvent('gtnx:biz:storefrontData', src, 0, 'Negocio', {})
    return
  end

  local biz = GTNX_BIZ_SRV.Registry.GetBusiness(bizId)
  if not biz or not biz.enabled then
    TriggerClientEvent('gtnx:biz:storefrontData', src, bizId, 'Negocio', {})
    return
  end

  local stock = GTNX_BIZ_SRV.Stock.ListPublic(bizId)
  TriggerClientEvent('gtnx:biz:storefrontData', src, bizId, biz.label, stock)
end)

RegisterNetEvent('gtnx:biz:buy', function(bizId, item, qty)
  local src = source
  bizId = tonumber(bizId)
  item = tostring(item or ''):lower()
  qty = tonumber(qty) or 0
  if not bizId or item == '' then
    TriggerClientEvent('gtnx:biz:buyResult', src, false, 'bad_args')
    return
  end

  local ok, err = GTNX_BIZ_SRV.Stock.Buy(src, bizId, item, qty)
  TriggerClientEvent('gtnx:biz:buyResult', src, ok==true, err)
end)


  TriggerServerEvent('gtnx:biz:buy', bizId, item, math.floor(qn))
end)

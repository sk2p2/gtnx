GTNX_BM_SRV = GTNX_BM_SRV or {}
local DB = GTNX_BM_SRV.DB

GTNX_BM_SRV.Risk = GTNX_BM_SRV.Risk or {}
local Risk = GTNX_BM_SRV.Risk

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function clamp(x, a, b)
  x = tonumber(x) or a
  if x < a then return a end
  if x > b then return b end
  return x
end

function Risk.GetHeat(ownerId)
  local v = DB.Scalar('SELECT heat FROM gtnx_bm_heat WHERE owner_id=?', { ownerId })
  return tonumber(v) or 0
end

function Risk.SetHeat(ownerId, heat)
  heat = clamp(heat, GTNX_BM.cfg.risk.heatMin or 0, GTNX_BM.cfg.risk.heatMax or 120)
  DB.Execute([[
    INSERT INTO gtnx_bm_heat (owner_id, heat, updated_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE heat=VALUES(heat), updated_at=UNIX_TIMESTAMP()
  ]], { ownerId, heat })
  return heat
end

function Risk.AddHeat(ownerId, delta)
  delta = math.floor(tonumber(delta) or 0)
  if delta == 0 then return Risk.GetHeat(ownerId) end
  local cur = Risk.GetHeat(ownerId)
  return Risk.SetHeat(ownerId, cur + delta)
end

local function tryPhoneDispatch(src, title, details)
  if not GTNX_BM.cfg.risk.alert.enablePhoneDispatch then return false end
  if GetResourceState('gtnx_phone') ~= 'started' then return false end
  if not exports.gtnx_phone then return false end

  -- Optional: if your phone has dispatch export, call it.
  if exports.gtnx_phone.Dispatch then
    local ok = pcall(function()
      exports.gtnx_phone:Dispatch({
        code = 'BM',
        title = title,
        message = details,
        src = src
      })
    end)
    return ok
  end
  return false
end

local function tryDocumentsRecord(src, ownerId, title, details)
  if not GTNX_BM.cfg.risk.alert.enableDocumentsRecord then return false end
  if GetResourceState('gtnx_documents') ~= 'started' then return false end
  if not exports.gtnx_documents or not exports.gtnx_documents.AddRecord then return false end

  local ok = pcall(function()
    exports.gtnx_documents:AddRecord(src, ownerId, 'police', title, details, { source='blackmarket' })
  end)
  return ok
end

local function emitAlert(src, ownerId, kind, chance, meta)
  local ped = GetPlayerPed(src)
  local coords = ped ~= 0 and GetEntityCoords(ped) or vector3(0,0,0)

  local payload = {
    kind = kind,
    chance = chance,
    owner_id = ownerId,
    src = src,
    coords = { x=coords.x, y=coords.y, z=coords.z },
    meta = meta or {}
  }

  if GTNX_BM.cfg.risk.alert.enableEvent then
    TriggerEvent('gtnx:blackmarket:alert', payload)
  end

  tryPhoneDispatch(src, 'Actividad sospechosa (BM)', ('Tipo: %s | Prob: %.1f%%'):format(kind, chance*100.0))
  tryDocumentsRecord(src, ownerId, 'Alerta BM (RP)', ('Se detectó una alerta IN-GAME. Tipo=%s'):format(kind))

  audit('blackmarket.alert', payload)
end

-- kind: 'buy' or 'launder'
function Risk.Roll(src, kind, amount, meta)
  if not GTNX_BM.cfg.risk.enabled then return false, 0.0 end
  local ownerId = getOwnerIdFromSrc(src)
  local heat = Risk.GetHeat(ownerId)

  local chance = 0.0
  if kind == 'buy' then
    chance = GTNX_BM.cfg.risk.baseBuyChance or 0.02
    chance = chance + (heat * (GTNX_BM.cfg.risk.heatChancePerPoint or 0.002))
    chance = chance + ((tonumber(amount) or 0) / 100000.0) * (GTNX_BM.cfg.risk.buyRiskPer100k or 0.006)
    Risk.AddHeat(ownerId, GTNX_BM.cfg.risk.heatGainOnBuy or 1)
  else
    chance = GTNX_BM.cfg.risk.baseLaunderChance or 0.04
    chance = chance + (heat * (GTNX_BM.cfg.risk.heatChancePerPoint or 0.002))
    chance = chance + ((tonumber(amount) or 0) / 100000.0) * (GTNX_BM.cfg.laundering.riskPer100k or 0.018)
    Risk.AddHeat(ownerId, GTNX_BM.cfg.risk.heatGainOnLaunder or 2)
  end

  -- clamp probability
  if chance < 0.0 then chance = 0.0 end
  if chance > 0.90 then chance = 0.90 end

  local roll = math.random()
  local triggered = roll < chance
  if triggered then
    emitAlert(src, ownerId, kind, chance, meta)
  end

  return triggered, chance
end

-- Heat decay thread
CreateThread(function()
  Wait(1500)
  while true do
    Wait((GTNX_BM.cfg.risk.decayIntervalMin or 20) * 60 * 1000)
    local rows = DB.Query('SELECT owner_id, heat FROM gtnx_bm_heat WHERE heat > 0', {})
    for _, r in ipairs(rows) do
      local h = tonumber(r.heat) or 0
      if h > 0 then
        Risk.SetHeat(r.owner_id, h - (GTNX_BM.cfg.risk.decayAmount or 1))
      end
    end
  end
end)

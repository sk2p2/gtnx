GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB

GTNX_DRUGS_SRV.Effects = GTNX_DRUGS_SRV.Effects or {}
local Effects = GTNX_DRUGS_SRV.Effects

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

local function clamp(x,a,b)
  x = tonumber(x) or a
  if x < a then return a end
  if x > b then return b end
  return x
end

local activeCount = {} -- ownerId -> int

function Effects.CanApply(ownerId)
  local maxC = GTNX_DRUGS.cfg.effects.maxConcurrent or 6
  activeCount[ownerId] = activeCount[ownerId] or 0
  return activeCount[ownerId] < maxC
end

function Effects.MarkApplied(ownerId)
  activeCount[ownerId] = (activeCount[ownerId] or 0) + 1
end

function Effects.MarkExpired(ownerId)
  activeCount[ownerId] = math.max(0, (activeCount[ownerId] or 0) - 1)
end

function Effects.SendToClient(src, payload)
  TriggerClientEvent('gtnx:drugs:applyEffects', src, payload)
end

function Effects.RecordTx(ownerId, kind, amount, meta)
  DB.Execute([[
    INSERT INTO gtnx_drugs_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, tostring(kind), tonumber(amount) or 0, DB.jsonEncode(meta or {}) })
end

function Effects.ApplyUse(src, drugKey, itemUsed, effectsList)
  local ownerId = getOwnerIdFromSrc(src)
  if not Effects.CanApply(ownerId) then return false, 'too_many_effects' end

  -- sanitize effects payload
  local safe = {}
  local maxInt = GTNX_DRUGS.cfg.effects.maxIntensity or 2.0

  for _, e in ipairs(effectsList or {}) do
    local id = tostring(e.id or '')
    if id ~= '' then
      local duration = math.floor(math.max(5, math.min(1800, tonumber(e.durationSec) or 60)))
      local policy = tostring(e.policy or GTNX_DRUGS.cfg.effects.defaultPolicy or 'refresh')

      local m = e.modifiers or {}
      local mods = {}

      if m.speed then mods.speed = clamp(m.speed, 0.75, maxInt) end
      if m.stamina then mods.stamina = clamp(m.stamina, 0.75, maxInt) end
      if m.melee then mods.melee = clamp(m.melee, 0.75, maxInt) end
      if m.recoil then mods.recoil = clamp(m.recoil, 0.50, 1.25) end
      if m.damageTaken then mods.damageTaken = clamp(m.damageTaken, 0.70, 1.15) end
      if m.armor then mods.armor = math.floor(clamp(m.armor, 0, 100)) end
      if m.stress then mods.stress = clamp(m.stress, -1.0, 1.0) end
      if m.screenfx then mods.screenfx = tostring(m.screenfx) end

      safe[#safe+1] = {
        id=id,
        label = tostring(e.label or id),
        durationSec=duration,
        policy=policy,
        modifiers=mods
      }
    end
  end

  if #safe == 0 then return false, 'no_effects' end

  Effects.MarkApplied(ownerId)
  Effects.SendToClient(src, {
    drugKey = drugKey,
    item = itemUsed,
    effects = safe,
  })

  Effects.RecordTx(ownerId, 'use', 0, { drugKey=drugKey, item=itemUsed, effects=safe })
  audit('drugs.use', { src=src, owner_id=ownerId, drugKey=drugKey, item=itemUsed })

  return true
end

RegisterNetEvent('gtnx:drugs:effectExpired', function()
  local src = source
  local ownerId = getOwnerIdFromSrc(src)
  Effects.MarkExpired(ownerId)
end)

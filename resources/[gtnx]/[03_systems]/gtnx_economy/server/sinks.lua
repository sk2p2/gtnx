GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local DB = GTNX_ECO_SRV.DB

GTNX_ECO_SRV.Sinks = GTNX_ECO_SRV.Sinks or {}
local Sinks = GTNX_ECO_SRV.Sinks

local dynamic = {} -- key -> sink def

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

function Sinks.Register(def)
  if type(def) ~= 'table' then return false end
  if not def.key or not def.amount then return false end
  dynamic[def.key] = def
  return true
end

local function listAll()
  local out = {}
  for _, s in ipairs(GTNX_ECO.cfg.sinks.global or {}) do out[#out+1] = s end
  for _, s in pairs(dynamic) do out[#out+1] = s end
  return out
end

local function chargeOwner(ownerId, sink)
  if not hasAccounts() then return false end
  local amt = math.floor(math.abs(tonumber(sink.amount) or 0))
  if amt <= 0 then return true end
  local wallet = sink.wallet or GTNX_ECO.cfg.wallets.defaultCharge

  exports.gtnx_accounts:EnsureDefaults(ownerId)
  local ok = exports.gtnx_accounts:RemoveMoney(ownerId, wallet, amt, 'sink_charge', {
    key=sink.key, label=sink.label, amount=amt
  })

  DB.Execute([[
    INSERT INTO gtnx_economy_tx (owner_id, tx_type, amount, meta_json, created_at)
    VALUES (?, 'sink', ?, ?, UNIX_TIMESTAMP())
  ]], { ownerId, amt, DB.jsonEncode({ key=sink.key, label=sink.label, wallet=wallet }) })

  return ok == true
end

CreateThread(function()
  Wait(1200)
  while true do
    Wait((GTNX_ECO.cfg.sinks.intervalMin or 60) * 60 * 1000)

    if not (GTNX_ECO.cfg.sinks.enabled and hasAccounts()) then goto cont end

    local sinks = listAll()
    if #sinks == 0 then goto cont end

    for _, src in ipairs(GetPlayers()) do
      src = tonumber(src)
      if src then
        local ownerId = getOwnerIdFromSrc(src)
        for _, s in ipairs(sinks) do
          if s.enabled == false then goto nextSink end
          local ok = chargeOwner(ownerId, s)
          if ok then
            TriggerClientEvent('gtnx:economy:notify', src, ('Pago: %s - $%d'):format(s.label or s.key, tonumber(s.amount) or 0), 'info')
            audit('economy.sink.charge', { src=src, owner_id=ownerId, key=s.key, amount=s.amount })
          end
          ::nextSink::
        end
      end
    end

    ::cont::
  end
end)

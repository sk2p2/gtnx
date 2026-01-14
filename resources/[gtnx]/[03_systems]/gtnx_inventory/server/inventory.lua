GTNX_INV_SRV = GTNX_INV_SRV or {}
local DB = GTNX_INV_SRV.DB
local D = GTNX_INV_SRV.Durability

GTNX_INV_SRV.Inv = GTNX_INV_SRV.Inv or {}
local Inv = GTNX_INV_SRV.Inv

local usable = {} -- itemName -> function(src, itemSlotObj)

local rl = {} -- src -> {tsStart,count}
local function rateLimit(src)
  local now = DB.NowUnix()
  local cfg = GTNX_INV.cfg.antiSpam
  local w = tonumber(cfg.windowSec) or 10
  local m = tonumber(cfg.maxReq) or 30
  rl[src] = rl[src] or {tsStart=now,count=0}
  local a = rl[src]
  if (now - a.tsStart) > w then a.tsStart=now a.count=0 end
  a.count = a.count + 1
  return a.count <= m
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function getOwnerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function itemDef(name) return GTNX_INV.GetItemDef(name) end
local function itemWeight(name)
  local d = itemDef(name)
  return tonumber(d and d.weight) or 0.0
end

local function emptySlots(n)
  local slots = {}
  for i=1,n do slots[i] = nil end
  return slots
end

local function calcWeight(inv)
  local w = 0.0
  for _, s in pairs(inv.slots or {}) do
    if s and s.item and s.qty then
      w = w + (itemWeight(s.item) * (tonumber(s.qty) or 0))
    end
  end
  return w
end

local function normalizeSlot(slot)
  if not slot then return nil end
  local item = tostring(slot.item or ''):lower()
  local qty = math.floor(tonumber(slot.qty) or 0)
  if item == '' or qty < 1 then return nil end
  slot.item = item
  slot.qty = math.max(1, math.min(GTNX_INV.cfg.limits.maxStack or 9999, qty))
  slot.meta = slot.meta or {}
  return slot
end

function Inv.New(ownerId, size, maxWeight)
  size = size or (GTNX_INV.cfg.limits.slots or 40)
  maxWeight = maxWeight or (GTNX_INV.cfg.limits.maxWeight or 30.0)
  return { ownerId=ownerId, size=size, maxWeight=maxWeight, slots=emptySlots(size) }
end

function Inv.Load(ownerId)
  local row = DB.Query('SELECT inv_json FROM gtnx_inv_state WHERE owner_id=?', { ownerId })[1]
  if not row or not row.inv_json then
    local inv = Inv.New(ownerId)
    DB.Execute('INSERT INTO gtnx_inv_state (owner_id, inv_json, updated_at) VALUES (?, ?, UNIX_TIMESTAMP())',
      { ownerId, DB.jsonEncode(inv) })
    return inv
  end

  local inv = DB.jsonDecode(row.inv_json) or Inv.New(ownerId)
  inv.ownerId = ownerId
  inv.size = tonumber(inv.size) or (GTNX_INV.cfg.limits.slots or 40)
  inv.maxWeight = tonumber(inv.maxWeight) or (GTNX_INV.cfg.limits.maxWeight or 30.0)
  inv.slots = inv.slots or emptySlots(inv.size)
  return inv
end

function Inv.Save(ownerId, inv)
  DB.Execute('UPDATE gtnx_inv_state SET inv_json=?, updated_at=UNIX_TIMESTAMP() WHERE owner_id=?',
    { DB.jsonEncode(inv), ownerId })
end

function Inv.Get(src)
  local ownerId = getOwnerId(src)
  return ownerId, Inv.Load(ownerId)
end

local function canFit(inv, addWeight)
  return (calcWeight(inv) + addWeight) <= (inv.maxWeight or 30.0) + 1e-9
end

local function findStackSlot(inv, item, meta)
  local def = itemDef(item)
  if not def then return nil end
  if def.stack ~= true then return nil end

  -- stacks only if meta is “same enough”
  for i=1,inv.size do
    local s = inv.slots[i]
    if s and s.item == item then
      local sm = s.meta or {}
      meta = meta or {}
      -- only stack if both have no unique identifiers
      if (sm.uid == nil and meta.uid == nil) then
        return i
      end
    end
  end
  return nil
end

local function findEmpty(inv)
  for i=1,inv.size do
    if inv.slots[i] == nil then return i end
  end
  return nil
end

function Inv.Give(src, item, qty, meta)
  item = tostring(item or ''):lower()
  qty = math.floor(math.abs(tonumber(qty) or 0))
  if item == '' or qty < 1 then return false, 'bad_params' end

  local def = itemDef(item)
  if not def then return false, 'unknown_item' end

  local ownerId, inv = Inv.Get(src)
  local w = itemWeight(item) * qty
  if not canFit(inv, w) then return false, 'too_heavy' end

  meta = meta or {}
  if def.unique == true then
    -- unique items: one per slot, enforce qty=1 per slot
    for n=1,qty do
      local slot = findEmpty(inv)
      if not slot then Inv.Save(ownerId, inv) return false, 'no_slots' end
      local m = table.clone(meta)
      m.uid = m.uid or ('uid_%d_%d'):format(DB.NowUnix(), math.random(1000,9999))
      if D.CanHave(def) then m = D.EnsureMeta(m) end
      inv.slots[slot] = { item=item, qty=1, meta=m }
    end
    Inv.Save(ownerId, inv)
    return true
  end

  local stackSlot = findStackSlot(inv, item, meta)
  if stackSlot then
    inv.slots[stackSlot].qty = math.min((GTNX_INV.cfg.limits.maxStack or 9999), (inv.slots[stackSlot].qty + qty))
    Inv.Save(ownerId, inv)
    return true
  end

  local slot = findEmpty(inv)
  if not slot then return false, 'no_slots' end
  if D.CanHave(def) then meta = D.EnsureMeta(meta) end
  inv.slots[slot] = { item=item, qty=qty, meta=meta }
  Inv.Save(ownerId, inv)
  return true
end

function Inv.Has(src, item, qty)
  item = tostring(item or ''):lower()
  qty = math.floor(math.abs(tonumber(qty) or 0))
  if item == '' or qty < 1 then return false end
  local _, inv = Inv.Get(src)
  local c = 0
  for _, s in pairs(inv.slots or {}) do
    if s and s.item == item then
      c = c + (tonumber(s.qty) or 0)
      if c >= qty then return true end
    end
  end
  return false
end

function Inv.Remove(src, item, qty, metaReason)
  item = tostring(item or ''):lower()
  qty = math.floor(math.abs(tonumber(qty) or 0))
  if item == '' or qty < 1 then return false, 'bad_params' end
  local ownerId, inv = Inv.Get(src)

  local need = qty
  for i=1,inv.size do
    local s = inv.slots[i]
    if s and s.item == item then
      local take = math.min(need, tonumber(s.qty) or 0)
      s.qty = (tonumber(s.qty) or 0) - take
      need = need - take
      if s.qty <= 0 then inv.slots[i] = nil end
      if need <= 0 then break end
    end
  end

  if need > 0 then
    -- rollback? for simplicity we accept partial? NO: restore by reloading
    inv = Inv.Load(ownerId)
    return false, 'not_enough'
  end

  Inv.Save(ownerId, inv)
  return true
end

function Inv.GetPublicState(ownerId, inv)
  inv = inv or Inv.Load(ownerId)
  local out = {
    ownerId = ownerId,
    size = inv.size,
    maxWeight = inv.maxWeight,
    weight = calcWeight(inv),
    slots = inv.slots,
    title = GTNX_INV.cfg.ui.title or 'Inventario',
  }
  return out
end

function Inv.UseSlot(src, slotIndex)
  local ownerId, inv = Inv.Get(src)
  slotIndex = tonumber(slotIndex)
  if not slotIndex or slotIndex < 1 or slotIndex > inv.size then return false, 'bad_slot' end
  local s = inv.slots[slotIndex]
  if not s then return false, 'empty' end

  local def = itemDef(s.item)
  if not def then return false, 'unknown_item' end

  -- durability loss on use
  if D.CanHave(def) then
    s.meta = s.meta or {}
    s.meta = D.EnsureMeta(s.meta)
    local loss = tonumber(def.durabilityLossOnUse) or 0
    if loss > 0 then
      s.meta = D.ApplyLoss(s.meta, loss)
      if (tonumber(s.meta.durability) or 0) <= 0 then
        inv.slots[slotIndex] = nil
      end
      Inv.Save(ownerId, inv)
    end
  end

  -- Usable registry
  local cb = usable[s.item]
  if cb then
    local ok, err = pcall(function() cb(src, { slot=slotIndex, item=s.item, qty=s.qty, meta=s.meta }) end)
    if not ok then return false, 'use_error' end
    return true
  end

  -- default behavior: if item marked usable but no handler, just notify client
  if def.usable then
    TriggerClientEvent('gtnx:inv:notify', src, ('Usaste %s (sin handler).'):format(def.label or s.item), 'info')
    return true
  end

  return false, 'not_usable'
end

function Inv.RegisterUsable(item, fn)
  item = tostring(item or ''):lower()
  if item == '' then return false end
  usable[item] = fn
  return true
end

-- NUI RPC (player inventory)
RegisterNetEvent('gtnx:inv:open', function()
  local src = source
  local ownerId, inv = Inv.Get(src)
  local state = Inv.GetPublicState(ownerId, inv)
  TriggerClientEvent('gtnx:inv:state', src, state)
end)

RegisterNetEvent('gtnx:inv:action', function(action, body, reqId)
  local src = source
  if not rateLimit(src) then
    TriggerClientEvent('gtnx:inv:actionResp', src, reqId, false, nil, 'rate_limited')
    return
  end

  action = tostring(action or '')
  body = body or {}

  local ownerId, inv = Inv.Get(src)

  local function resp(ok, data, err)
    TriggerClientEvent('gtnx:inv:actionResp', src, reqId, ok==true, data, err)
  end

  if action == 'use' then
    local ok, err = Inv.UseSlot(src, body.slot)
    resp(ok, ok and true or nil, ok and nil or err)

  elseif action == 'move' then
    -- Move/swap within inventory (server-side)
    local from = tonumber(body.from)
    local to = tonumber(body.to)
    if not from or not to or from < 1 or to < 1 or from > inv.size or to > inv.size then
      resp(false, nil, 'bad_slot'); return
    end
    if from == to then resp(true, true); return end

    local a = inv.slots[from]
    local b = inv.slots[to]
    inv.slots[to] = a
    inv.slots[from] = b
    Inv.Save(ownerId, inv)
    resp(true, true)

  elseif action == 'split' then
    local slot = tonumber(body.slot)
    local qty = math.floor(tonumber(body.qty) or 0)
    if not slot or slot < 1 or slot > inv.size then resp(false,nil,'bad_slot'); return end
    local s = inv.slots[slot]
    if not s then resp(false,nil,'empty'); return end
    if qty < 1 or qty >= (tonumber(s.qty) or 0) then resp(false,nil,'bad_qty'); return end

    local def = itemDef(s.item)
    if def and def.stack ~= true then resp(false,nil,'not_stack'); return end

    local empty = findEmpty(inv)
    if not empty then resp(false,nil,'no_slots'); return end

    s.qty = s.qty - qty
    inv.slots[empty] = { item=s.item, qty=qty, meta=s.meta } -- same meta
    if s.qty <= 0 then inv.slots[slot]=nil end

    Inv.Save(ownerId, inv)
    resp(true, true)

  elseif action == 'drop' then
    if not GTNX_INV.cfg.drop.enabled then resp(false,nil,'drop_disabled'); return end
    local slot = tonumber(body.slot)
    local qty = math.floor(tonumber(body.qty) or 0)
    if not slot or slot < 1 or slot > inv.size then resp(false,nil,'bad_slot'); return end
    local s = inv.slots[slot]
    if not s then resp(false,nil,'empty'); return end
    if qty < 1 or qty > (tonumber(s.qty) or 0) then resp(false,nil,'bad_qty'); return end

    -- remove from inv
    s.qty = s.qty - qty
    local dropMeta = table.clone(s.meta or {})
    if s.qty <= 0 then inv.slots[slot]=nil end
    Inv.Save(ownerId, inv)

    -- spawn drop as server state (simple)
    TriggerClientEvent('gtnx:inv:spawnDrop', src, {
      item=s.item, qty=qty, meta=dropMeta,
      despawnMin = GTNX_INV.cfg.drop.despawnMin or 25
    })
    audit('inventory.drop', { owner_id=ownerId, item=s.item, qty=qty })
    resp(true, true)

  else
    resp(false, nil, 'unknown_action')
  end
end)

AddEventHandler('playerDropped', function()
  rl[source] = nil
end)

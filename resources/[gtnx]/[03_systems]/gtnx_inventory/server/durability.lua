GTNX_INV_SRV = GTNX_INV_SRV or {}
GTNX_INV_SRV.Durability = GTNX_INV_SRV.Durability or {}
local D = GTNX_INV_SRV.Durability

local function clamp(x,a,b)
  x = tonumber(x) or a
  if x < a then return a end
  if x > b then return b end
  return x
end

function D.EnsureMeta(meta)
  meta = meta or {}
  if meta.durability == nil then meta.durability = GTNX_INV.cfg.durability.defaultMax or 100 end
  return meta
end

function D.CanHave(itemDef)
  if not GTNX_INV.cfg.durability.enabled then return false end
  if not itemDef then return false end
  return itemDef.durability == true
end

function D.ApplyLoss(meta, loss)
  meta = meta or {}
  meta.durability = clamp((tonumber(meta.durability) or (GTNX_INV.cfg.durability.defaultMax or 100)) - (tonumber(loss) or 0), 0, (GTNX_INV.cfg.durability.defaultMax or 100))
  return meta
end

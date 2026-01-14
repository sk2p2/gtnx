GTNX_DRUGS_SRV = GTNX_DRUGS_SRV or {}
local DB = GTNX_DRUGS_SRV.DB

GTNX_DRUGS_SRV.Items = GTNX_DRUGS_SRV.Items or {}
local Items = GTNX_DRUGS_SRV.Items

local function buildItemList()
  local out = {}
  for _, d in pairs(GTNX_DRUGS.cfg.drugs or {}) do
    if d.rawItem then out[d.rawItem] = true end
    if d.processedItem then out[d.processedItem] = true end
    if d.packagedItem then out[d.packagedItem] = true end
  end
  out['baggy'] = true
  out['capsule'] = true
  return out
end

Items.Known = buildItemList()

function Items.IsKnown(item)
  item = tostring(item or ''):lower()
  return Items.Known[item] == true
end

function Items.GetAll()
  return Items.Known
end

GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local C = GTNX_VEH.cfg

GTNX_VEH_SRV.Catalog = GTNX_VEH_SRV.Catalog or {}
local Cat = GTNX_VEH_SRV.Catalog

local fallback = {
  { model='adder', label='Adder', class='super', price=650000 },
  { model='sultan', label='Sultan', class='sports', price=180000 },
  { model='blista', label='Blista', class='sedan', price=65000 },
}

function Cat.GetAll()
  if GetResourceState('gtnx_data') == 'started' and exports.gtnx_data then
    local ok, list = pcall(function() return exports.gtnx_data:GetVehicles() end)
    if ok and type(list) == 'table' and #list > 0 then return list end
  end
  return fallback
end

function Cat.Get(model)
  model = tostring(model or ''):lower()
  for _, v in ipairs(Cat.GetAll()) do
    if tostring(v.model):lower() == model then return v end
  end
  return nil
end

function Cat.Price(model)
  local v = Cat.Get(model)
  if v and v.price then return tonumber(v.price) end
  return C.economy.defaultPrice
end

function Cat.Class(model)
  local v = Cat.Get(model)
  if v and v.class then return tostring(v.class) end
  return 'sedan'
end

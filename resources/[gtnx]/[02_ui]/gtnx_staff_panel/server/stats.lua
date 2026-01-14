GTNX_STAFFP_SRV = GTNX_STAFFP_SRV or {}

function GTNX_STAFFP_SRV.CountOnline()
  local n = 0
  for _ in ipairs(GetPlayers()) do n = n + 1 end
  return n
end

function GTNX_STAFFP_SRV.PlayerRow(src)
  src = tonumber(src)
  local name = GetPlayerName(src) or ('ID %d'):format(src)

  local ids = {}
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    ids[#ids+1] = id
  end

  local role = 'user'
  if exports.gtnx_power and exports.gtnx_power.GetRole then
    local ok, r = pcall(function() return exports.gtnx_power:GetRole(src) end)
    if ok and r then role = r end
  end

  local caps = {}
  if exports.gtnx_power and exports.gtnx_power.GetCaps then
    local ok, c = pcall(function() return exports.gtnx_power:GetCaps(src) end)
    if ok and type(c) == 'table' then caps = c end
  end

  return {
    src = src,
    name = name,
    role = role,
    caps = caps,
    identifiers = ids,
  }
end

function GTNX_STAFFP_SRV.ListOnline()
  local out = {}
  for _, pid in ipairs(GetPlayers()) do
    out[#out+1] = GTNX_STAFFP_SRV.PlayerRow(pid)
  end
  table.sort(out, function(a,b) return a.src < b.src end)
  return out
end

GTNX_STAFF_SRV = GTNX_STAFF_SRV or {}
local DB = GTNX_STAFF_SRV.DB

GTNX_STAFF_SRV.Ranks = GTNX_STAFF_SRV.Ranks or {}
local R = GTNX_STAFF_SRV.Ranks

local function ownerId(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  return GetPlayerIdentifiers(src)[1]
end

local function levelFor(rankKey)
  local d = GTNX_STAFF.GetRankDef(rankKey)
  return d and d.level or 0
end

-- Si existe gtnx_power, lo usamos como fuente principal (sin DB local)
local function usePower()
  return GetResourceState('gtnx_power') == 'started' and exports.gtnx_power ~= nil
end

function R.GetRank(src)
  if usePower() then
    local ok, rk = pcall(function() return exports.gtnx_power:GetRole(src) end)
    if ok and rk then return rk end
  end

  local oid = ownerId(src)
  local row = DB.Query('SELECT rank_key FROM gtnx_staff_ranks WHERE owner_id=? LIMIT 1', { oid })[1]
  return row and row.rank_key or nil
end

function R.GetLevel(src)
  local rk = R.GetRank(src)
  return levelFor(rk)
end

function R.HasMinRank(src, minRankKey)
  return R.GetLevel(src) >= levelFor(minRankKey)
end

function R.SetRankByOwnerId(actorSrc, targetOwnerId, newRankKey)
  if usePower() then
    -- si power existe, delegamos (si tenés ese método en gtnx_power más adelante)
    local ok = pcall(function()
      return exports.gtnx_power:SetRoleByOwnerId(targetOwnerId, newRankKey, actorSrc)
    end)
    return ok
  end

  DB.Execute([[
    INSERT INTO gtnx_staff_ranks (owner_id, rank_key, updated_at)
    VALUES (?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE rank_key=VALUES(rank_key), updated_at=UNIX_TIMESTAMP()
  ]], { targetOwnerId, newRankKey })
  return true
end

function R.OwnerId(src) return ownerId(src) end

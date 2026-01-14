GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB

GTNX_BIZ_SRV.Employees = GTNX_BIZ_SRV.Employees or {}
local Employees = GTNX_BIZ_SRV.Employees

local function getOwnerIdFromSrc(src)
  for _, id in ipairs(GetPlayerIdentifiers(src)) do
    if id:find('license:') == 1 then return id end
  end
  local ids = GetPlayerIdentifiers(src)
  return ids[1]
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function roleRank(role)
  if role == 'owner' then return 3 end
  if role == 'manager' then return 2 end
  if role == 'employee' then return 1 end
  return 0
end

function Employees.GetRole(bizId, ownerId)
  local r = DB.Scalar('SELECT role FROM gtnx_biz_employees WHERE biz_id=? AND owner_id=? LIMIT 1', { bizId, ownerId })
  return r
end

function Employees.CanManage(bizId, ownerId)
  local role = Employees.GetRole(bizId, ownerId)
  return roleRank(role) >= 2
end

function Employees.IsOwner(bizId, ownerId)
  local role = Employees.GetRole(bizId, ownerId)
  return role == 'owner'
end

function Employees.List(bizId)
  local rows = DB.Query([[
    SELECT owner_id, role, wage, hired_at, updated_at
    FROM gtnx_biz_employees
    WHERE biz_id=?
    ORDER BY FIELD(role,'owner','manager','employee') ASC, updated_at DESC
  ]], { bizId })

  for _, r in ipairs(rows) do
    r.wage = tonumber(r.wage) or 0
    r.hired_at = tonumber(r.hired_at) or 0
    r.updated_at = tonumber(r.updated_at) or 0
  end
  return rows
end

function Employees.Hire(actorSrc, bizId, targetOwnerId, role, wage)
  local actorOwner = getOwnerIdFromSrc(actorSrc)
  role = tostring(role or 'employee')
  wage = math.floor(math.abs(tonumber(wage) or 0))
  if wage > 10_000_000 then wage = 10_000_000 end

  if not Employees.CanManage(bizId, actorOwner) then
    return false, 'no_perms'
  end

  if role ~= 'employee' and role ~= 'manager' then
    role = 'employee'
  end

  DB.Execute([[
    INSERT INTO gtnx_biz_employees (biz_id, owner_id, role, wage, hired_at, updated_at)
    VALUES (?, ?, ?, ?, UNIX_TIMESTAMP(), UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE role=VALUES(role), wage=VALUES(wage), updated_at=UNIX_TIMESTAMP()
  ]], { bizId, targetOwnerId, role, wage })

  audit('biz.employee.hire', { biz_id=bizId, actor_src=actorSrc, actor_owner=actorOwner, target_owner=targetOwnerId, role=role, wage=wage })
  return true
end

function Employees.Fire(actorSrc, bizId, targetOwnerId)
  local actorOwner = getOwnerIdFromSrc(actorSrc)
  if not Employees.CanManage(bizId, actorOwner) then
    return false, 'no_perms'
  end
  if Employees.IsOwner(bizId, targetOwnerId) then
    return false, 'cant_fire_owner'
  end

  DB.Execute('DELETE FROM gtnx_biz_employees WHERE biz_id=? AND owner_id=?', { bizId, targetOwnerId })
  audit('biz.employee.fire', { biz_id=bizId, actor_src=actorSrc, actor_owner=actorOwner, target_owner=targetOwnerId })
  return true
end

function Employees.SetWage(actorSrc, bizId, targetOwnerId, wage)
  local actorOwner = getOwnerIdFromSrc(actorSrc)
  wage = math.floor(math.abs(tonumber(wage) or 0))
  if wage > 10_000_000 then wage = 10_000_000 end

  if not Employees.CanManage(bizId, actorOwner) then
    return false, 'no_perms'
  end

  DB.Execute('UPDATE gtnx_biz_employees SET wage=?, updated_at=UNIX_TIMESTAMP() WHERE biz_id=? AND owner_id=?', { wage, bizId, targetOwnerId })
  audit('biz.employee.wage', { biz_id=bizId, actor_src=actorSrc, actor_owner=actorOwner, target_owner=targetOwnerId, wage=wage })
  return true
end

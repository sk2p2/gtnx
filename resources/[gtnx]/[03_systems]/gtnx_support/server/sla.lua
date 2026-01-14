GTNX_SUPPORT_SRV = GTNX_SUPPORT_SRV or {}
local DB = GTNX_SUPPORT_SRV.DB

GTNX_SUPPORT_SRV.SLA = GTNX_SUPPORT_SRV.SLA or {}
local SLA = GTNX_SUPPORT_SRV.SLA

function SLA.TouchFirstResponse(tableName, id, actorIsStaff)
  if not actorIsStaff then return end
  DB.Execute(([[
    UPDATE %s
    SET first_staff_reply_at = CASE
      WHEN first_staff_reply_at IS NULL THEN UNIX_TIMESTAMP()
      ELSE first_staff_reply_at
    END
    WHERE id=?
  ]]):format(tableName), { id })
end

function SLA.TouchResolved(tableName, id)
  DB.Execute(([[
    UPDATE %s SET resolved_at = UNIX_TIMESTAMP() WHERE id=? AND resolved_at IS NULL
  ]]):format(tableName), { id })
end

GTNX_APTS_SRV = GTNX_APTS_SRV or {}
local DB = GTNX_APTS_SRV.DB

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

-- Optional: convert overdue -> evict after long time (placeholder policy)
CreateThread(function()
  while true do
    Wait(5 * 60 * 1000) -- 5 min
    if not GTNX_APTS.cfg.rent.enabled then goto cont end

    local now = DB.NowUnix()
    -- Example eviction after 48h overdue
    local evictAfter = 48 * 3600

    local rows = DB.Query([[
      SELECT unit_id, owner_id, updated_at
      FROM gtnx_apts_ownership
      WHERE status='overdue'
    ]], {})

    for _, r in ipairs(rows) do
      local unitId = tonumber(r.unit_id)
      local ownerId = r.owner_id
      local updatedAt = tonumber(r.updated_at) or now
      if (now - updatedAt) >= evictAfter then
        DB.Execute('DELETE FROM gtnx_apts_ownership WHERE unit_id=?', { unitId })
        DB.Execute('UPDATE gtnx_apts_storage SET stash_json=NULL, updated_at=UNIX_TIMESTAMP() WHERE unit_id=?', { unitId })
        DB.Execute('UPDATE gtnx_apts_access SET revoked_at=UNIX_TIMESTAMP() WHERE unit_id=? AND revoked_at IS NULL', { unitId })
        audit('apts.evict', { unit_id=unitId, owner_id=ownerId, reason='overdue_timeout' })
      end
    end

    ::cont::
  end
end)

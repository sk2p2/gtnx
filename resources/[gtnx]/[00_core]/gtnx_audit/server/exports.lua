-- Export principal: log
exports('Log', function(level, event, src, target, meta)
  GTNX_AUDIT_LOG(level, event, src, target, meta, GetInvokingResource() or 'unknown')
end)

-- Export: query (para staff/owner panel)
exports('Query', function(filters, page, pageSize)
  return GTNX_AUDIT_QUERY(filters, page, pageSize)
end)

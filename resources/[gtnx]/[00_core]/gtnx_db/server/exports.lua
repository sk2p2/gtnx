exports('IsReady', function()
  return GTNX_DB.IsReady()
end)

exports('WhenReady', function(fn)
  return GTNX_DB.WhenReady(fn)
end)

exports('Query', function(sql, params)
  return GTNX_DB.Query(sql, params)
end)

exports('QueryOne', function(sql, params)
  return GTNX_DB.QueryOne(sql, params)
end)

exports('Execute', function(sql, params)
  return GTNX_DB.Execute(sql, params)
end)

exports('Health', function()
  return GTNX_DB_Health()
end)

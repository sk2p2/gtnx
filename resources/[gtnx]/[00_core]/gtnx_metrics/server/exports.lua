exports('Inc', function(name, by, tags, src)
  return GTNX_METRICS_INC(name, by, tags, src)
end)

exports('Gauge', function(name, value, tags, src)
  return GTNX_METRICS_GAUGE(name, value, tags, src)
end)

exports('Observe', function(name, value, tags, src)
  return GTNX_METRICS_OBSERVE(name, value, tags, src)
end)

exports('Snapshot', function()
  return GTNX_METRICS_SNAPSHOT()
end)

exports('QueryLast', function(name, minutes, limit)
  return GTNX_METRICS_QUERY_LAST(name, minutes, limit)
end)

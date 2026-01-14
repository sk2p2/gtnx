GTNX_VEH_SRV = GTNX_VEH_SRV or {}
local DB = GTNX_VEH_SRV.DB

GTNX_VEH_SRV.Stats = GTNX_VEH_SRV.Stats or {}
local S = GTNX_VEH_SRV.Stats

function S.AddUsage(plate, engineMinutes, km)
  DB.Execute([[
    INSERT INTO gtnx_vehicles_stats (plate, engine_minutes, km, updated_at)
    VALUES (?, ?, ?, UNIX_TIMESTAMP())
    ON DUPLICATE KEY UPDATE
      engine_minutes = engine_minutes + VALUES(engine_minutes),
      km = km + VALUES(km),
      updated_at=UNIX_TIMESTAMP()
  ]], { tostring(plate), tonumber(engineMinutes) or 0, tonumber(km) or 0 })
end

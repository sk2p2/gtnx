GTNX_ECO_SRV = GTNX_ECO_SRV or {}
local DB = GTNX_ECO_SRV.DB
local Pricing = GTNX_ECO_SRV.Pricing

GTNX_ECO_SRV.AntiInflation = GTNX_ECO_SRV.AntiInflation or {}
local AI = GTNX_ECO_SRV.AntiInflation

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function sumTx(kind, sinceUnix)
  local rows = DB.Query([[
    SELECT COALESCE(SUM(amount),0) AS s
    FROM gtnx_economy_tx
    WHERE tx_type=? AND created_at>=?
  ]], { kind, sinceUnix })
  return tonumber(rows[1] and rows[1].s) or 0
end

CreateThread(function()
  Wait(1500)
  while true do
    Wait((GTNX_ECO.cfg.antiInflation.intervalMin or 45) * 60 * 1000)
    if not GTNX_ECO.cfg.antiInflation.enabled then goto cont end

    local now = DB.NowUnix()
    local window = (GTNX_ECO.cfg.antiInflation.windowMin or 90) * 60
    local since = now - window

    local outflow = sumTx('shop', since) + sumTx('sink', since)
    local inflow  = sumTx('paycheck', since)

    -- netOutflow positive => more spent than earned
    local netOutflow = outflow - inflow

    local raiseIf = tonumber(GTNX_ECO.cfg.antiInflation.raiseIfNetOutflowBelow) or -500000
    local lowerIf = tonumber(GTNX_ECO.cfg.antiInflation.lowerIfNetOutflowAbove) or  500000
    local step = tonumber(GTNX_ECO.cfg.antiInflation.step) or 0.02

    local cur = Pricing.GetMultiplier()
    local nextM = cur

    if netOutflow < raiseIf then
      nextM = cur + step
    elseif netOutflow > lowerIf then
      nextM = cur - step
    end

    if math.abs(nextM - cur) >= 0.0001 then
      Pricing.SetMultiplier(0, nextM)
      audit('economy.antiInflation.adjust', {
        multiplier_before=cur, multiplier_after=Pricing.GetMultiplier(),
        outflow=outflow, inflow=inflow, netOutflow=netOutflow
      })
    end

    ::cont::
  end
end)

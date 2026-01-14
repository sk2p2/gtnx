GTNX_BIZ_SRV = GTNX_BIZ_SRV or {}
local DB = GTNX_BIZ_SRV.DB
local Registry = GTNX_BIZ_SRV.Registry

local function hasAccounts()
  return GetResourceState('gtnx_accounts') == 'started' and exports.gtnx_accounts ~= nil
end

local function audit(event, payload)
  if GetResourceState('gtnx_audit') ~= 'started' then return end
  if not exports.gtnx_audit or not exports.gtnx_audit.Write then return end
  pcall(function() exports.gtnx_audit:Write(event, payload) end)
end

local function bizWallet(bizId)
  return (GTNX_BIZ.cfg.economy.businessWalletPrefix or 'society:biz:') .. tostring(bizId)
end

local function payEmployee(bizId, ownerId, wage)
  exports.gtnx_accounts:EnsureDefaults(ownerId)

  local ok, err = exports.gtnx_accounts:Transfer(
    ownerId,
    bizWallet(bizId),
    ownerId,
    'bank',
    wage,
    'biz_payroll',
    { biz_id=bizId }
  )
  return ok == true, err
end

CreateThread(function()
  while true do
    local mins = tonumber(GTNX_BIZ.cfg.payroll.periodMinutes) or 60
    if mins < 5 then mins = 5 end
    Wait(mins * 60 * 1000)

    if not GTNX_BIZ.cfg.payroll.enabled then goto cont end
    if not hasAccounts() then goto cont end

    local bizList = Registry.ListBusinesses()
    local paid = 0

    for _, b in ipairs(bizList) do
      if b.enabled then
        local rows = DB.Query([[
          SELECT owner_id, role, wage
          FROM gtnx_biz_employees
          WHERE biz_id=? AND wage > 0
        ]], { b.id })

        for _, e in ipairs(rows) do
          local wage = math.floor(math.abs(tonumber(e.wage) or 0))
          if wage > 0 then
            local ok = payEmployee(b.id, e.owner_id, wage)
            if ok then
              paid = paid + 1
              DB.Execute([[
                INSERT INTO gtnx_biz_payroll_log (biz_id, owner_id, amount, created_at)
                VALUES (?, ?, ?, UNIX_TIMESTAMP())
              ]], { b.id, e.owner_id, wage })

              audit('biz.payroll.paid', { biz_id=b.id, owner_id=e.owner_id, amount=wage })
              if paid >= (GTNX_BIZ.cfg.payroll.maxPaysPerCycle or 250) then
                goto cont
              end
            else
              DB.Execute([[
                INSERT INTO gtnx_biz_payroll_log (biz_id, owner_id, amount, created_at, failed)
                VALUES (?, ?, ?, UNIX_TIMESTAMP(), 1)
              ]], { b.id, e.owner_id, wage })
              audit('biz.payroll.failed', { biz_id=b.id, owner_id=e.owner_id, amount=wage })
            end
          end
        end
      end
    end

    ::cont::
  end
end)

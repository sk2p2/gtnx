GTNX_VIP = GTNX_VIP or {}

-- tiers pensados para “serio”: QoL + estética + leves ventajas NO pay-to-win
GTNX_VIP.TIERS = {
  none = {
    label = 'Sin VIP',
    weight = 0,
    perks = {}
  },

  silver = {
    label = 'VIP Silver',
    weight = 10,
    perks = {
      queuePriority = 1,
      bankFeeDiscountPct = 10,
      garageSlotsBonus = 1,
      phoneTheme = 'silver',
      emotePack = 'vip_basic',
    }
  },

  gold = {
    label = 'VIP Gold',
    weight = 20,
    perks = {
      queuePriority = 2,
      bankFeeDiscountPct = 18,
      garageSlotsBonus = 2,
      phoneTheme = 'gold',
      emotePack = 'vip_gold',
      jobBonusPct = 3,          -- leve bonus (opcional)
    }
  },

  diamond = {
    label = 'VIP Diamond',
    weight = 30,
    perks = {
      queuePriority = 3,
      bankFeeDiscountPct = 25,
      garageSlotsBonus = 3,
      phoneTheme = 'diamond',
      emotePack = 'vip_diamond',
      jobBonusPct = 5,
      supportSlaBoost = true,   -- soporte prioritario (tickets)
    }
  },
}

function GTNX_VIP.GetTierDef(key)
  return GTNX_VIP.TIERS[tostring(key or 'none')] or GTNX_VIP.TIERS.none
end

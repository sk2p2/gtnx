GTNX_STAFF = GTNX_STAFF or {}

-- orden importa (más alto = más poder)
GTNX_STAFF.RANKS = {
  { key='owner',  label='Owner',  level=100 },
  { key='ceo',    label='CEO',    level=95  },
  { key='dg',     label='DG',     level=90  },
  { key='subdg',  label='SubDG',  level=80  },
  { key='admin',  label='Admin',  level=70  },
  { key='mod',    label='Mod',    level=55  },
  { key='helper', label='Helper', level=40  },
  { key='support',label='Soporte',level=30  },
}

function GTNX_STAFF.GetRankDef(key)
  for _, r in ipairs(GTNX_STAFF.RANKS) do
    if r.key == key then return r end
  end
  return nil
end

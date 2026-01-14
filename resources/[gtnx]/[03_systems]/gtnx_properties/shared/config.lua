GTNX_PROPERTIES = GTNX_PROPERTIES or {}

GTNX_PROPERTIES.cfg = {
  debug = (GetConvar('gtnx:propertiesDebug','0') == '1'),

  commands = {
    staffPanel = 'propstaff',
    myProps = 'myprops',
  },

  permissions = {
    aceStaff = 'gtnx.properties.staff', -- fallback si no hay gtnx_power
  },

  marker = {
    enable = true,
    drawDist = 35.0,
    interactDist = 1.6,
  },

  routingBuckets = {
    enable = true,
    base = 7500,  -- bucket = base + propertyId
  },

  economy = {
    -- placeholder; después lo conectamos a gtnx_accounts / gtnx_economy
    enable = false,
  },

  types = {
    house = { label='Casa' },
    apartment = { label='Departamento' },
    business = { label='Negocio' },
  },

  interiors = {
    -- catálogo de interiores (entrada interior + salida)
    -- coords relativas al interior
    ['apt_small'] = {
      label = 'Apto chico',
      entry = { x=-269.96, y=-955.32, z=31.22, h=206.0 },
      exit  = { x=-271.11, y=-957.02, z=31.22, h=26.0 },
      stash = { x=-265.90, y=-961.10, z=31.22 },
      wardrobe = { x=-263.90, y=-960.60, z=31.22 },
    },
    ['house_mid'] = {
      label = 'Casa mediana',
      entry = { x=346.56, y=-1012.72, z=-99.20, h=0.0 },
      exit  = { x=346.56, y=-1012.72, z=-99.20, h=180.0 },
      stash = { x=351.30, y=-998.70, z=-99.20 },
      wardrobe = { x=350.90, y=-993.90, z=-99.20 },
    }
  },

  staffPanel = {
    defaultType = 'house',
    defaultInterior = 'apt_small',
    defaultPrice = 250000,
    defaultRent = 12000,
  },

  storage = {
    maxJsonBytes = 60_000, -- para no explotar DB
  },

  billing = {
    lateFeePct = 0.05,
  }
}

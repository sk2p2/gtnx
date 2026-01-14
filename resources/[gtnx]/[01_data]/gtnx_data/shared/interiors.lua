GTNX_DATA = GTNX_DATA or {}

-- Interiores (ids/coords se completan cuando definamos mapeos)
GTNX_DATA.interiors = {
  house_low = { label='Interior Casa Baja', shell='shell_v16low', entryOffset={x=0.0,y=0.0,z=0.0} },
  house_mid = { label='Interior Casa Media', shell='shell_v16mid', entryOffset={x=0.0,y=0.0,z=0.0} },
  apt_low   = { label='Interior Depto Económico', shell='shell_apartment_low', entryOffset={x=0.0,y=0.0,z=0.0} },
}

return GTNX_DATA.interiors

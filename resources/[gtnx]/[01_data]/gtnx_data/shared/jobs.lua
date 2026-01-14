GTNX_DATA = GTNX_DATA or {}

-- Jobs con progresión y pagos realistas
GTNX_DATA.jobs = {
  unemployed = { label='Desempleado', legal=true, salary=0 },

  police = {
    label='Policía',
    legal=true,
    salary=1200,
    grades = {
      [0] = { label='Cadete', salary=900 },
      [1] = { label='Oficial', salary=1200 },
      [2] = { label='Sargento', salary=1500 },
      [3] = { label='Comisario', salary=1900 },
    }
  },

  ambulance = {
    label='Médico',
    legal=true,
    salary=1100,
    grades = {
      [0] = { label='Residente', salary=850 },
      [1] = { label='Paramédico', salary=1100 },
      [2] = { label='Médico', salary=1500 },
      [3] = { label='Jefe de Guardia', salary=1850 },
    }
  },

  mechanic = {
    label='Mecánico',
    legal=true,
    salary=900,
    grades = {
      [0] = { label='Aprendiz', salary=700 },
      [1] = { label='Mecánico', salary=900 },
      [2] = { label='Senior', salary=1200 },
      [3] = { label='Jefe', salary=1500 },
    }
  },

  delivery = {
    label='Repartidor',
    legal=true,
    salary=0,
    gig = {
      basePay = 120,
      distanceBonus = 3, -- $ por km
      latePenalty = 20,
    }
  },
}

return GTNX_DATA.jobs

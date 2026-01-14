GTNX_SUPPORT = GTNX_SUPPORT or {}

GTNX_SUPPORT.TEMPLATES = {
  ticket = {
    ooc = {
      title = 'Consulta OOC',
      hints = { 'Explicá bien el problema', 'Si es bug, agregá pasos para reproducir' }
    },
    bug = {
      title = 'Reporte de Bug',
      hints = { '¿Qué estabas haciendo?', '¿Cómo se reproduce?', '¿Qué debería pasar?' }
    }
  },
  report = {
    rdm = { title='RDM', hints={ 'Dónde', 'Quién', 'Qué pasó', 'Pruebas (clip) si tenés' } },
    cheats = { title='Cheats', hints={ 'No acuses sin pruebas', 'Describí conducta y hora' } }
  }
}

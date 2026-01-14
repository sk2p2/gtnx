const btnLoad = document.getElementById('btnLoad');
const out = document.getElementById('out');
const log = document.getElementById('log');

btnLoad?.addEventListener('click', async () => {
  out.textContent = 'No disponible todavía (hay que exponer query en gtnx_audit).';
  log.textContent = 'Tip: cuando implementemos exports.gtnx_audit:Query(), acá mostramos últimos eventos (staff/power/economy/server).';
});

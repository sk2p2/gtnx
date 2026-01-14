const res = document.getElementById('res');
const out = document.getElementById('out');

const btnEnsure = document.getElementById('btnEnsure');
const btnStop = document.getElementById('btnStop');
const btnRestart = document.getElementById('btnRestart');
const btnRefresh = document.getElementById('btnRefresh');
const btnRestartAll = document.getElementById('btnRestartAll');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const r = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!r) return { ok:false };
  return await r.json().catch(()=>({ ok:false }));
}
async function call(action, payload){ await nui('owner:call', { action, payload }); }

function rr(){ return (res.value || '').trim(); }

btnEnsure?.addEventListener('click', async () => {
  if(!rr()) return;
  out.textContent = 'ensure…';
  await call('server.ensure', { resource: rr() });
});
btnStop?.addEventListener('click', async () => {
  if(!rr()) return;
  const ok = confirm('¿Seguro que querés detener este resource?');
  if(!ok) return;
  out.textContent = 'stop…';
  await call('server.stop', { resource: rr() });
});
btnRestart?.addEventListener('click', async () => {
  if(!rr()) return;
  out.textContent = 'restart…';
  await call('server.restart', { resource: rr() });
});
btnRefresh?.addEventListener('click', async () => {
  out.textContent = 'refresh…';
  await call('server.refresh', {});
});
btnRestartAll?.addEventListener('click', async () => {
  const ok = confirm('¿Seguro? Reinicia el servidor completo.');
  if(!ok) return;
  out.textContent = 'restart server…';
  await call('server.restart_all', { confirm:true });
});

window.addEventListener('gtnxOwnerReply', (e) => {
  const r = e.detail || {};
  if(!r.action) return;
  if(r.ok) out.textContent = `${r.action} OK`;
  else out.textContent = `${r.action} ERROR: ${r.err || 'failed'}`;
});

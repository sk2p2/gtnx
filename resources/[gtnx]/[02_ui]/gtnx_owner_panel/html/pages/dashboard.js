const out = document.getElementById('out');
const econKV = document.getElementById('econKV');
const powersKV = document.getElementById('powersKV');
const onlineCount = document.getElementById('onlineCount');

const btnRefresh = document.getElementById('btnRefresh');
const btnRestartCore = document.getElementById('btnRestartCore');
const btnRestartServer = document.getElementById('btnRestartServer');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}
async function call(action, payload){ await nui('owner:call', { action, payload }); }

function kv(node, rows){
  node.innerHTML = '';
  for(const r of rows){
    const el = document.createElement('div');
    el.className = 'kvRow';
    el.innerHTML = `<div>${r.k}</div><div><b>${r.v}</b></div>`;
    node.appendChild(el);
  }
}

btnRefresh?.addEventListener('click', async () => {
  out.textContent = 'Ejecutando refresh…';
  await call('server.refresh', {});
});

btnRestartCore?.addEventListener('click', async () => {
  out.textContent = 'Reiniciando gtnx_core…';
  await call('server.restart', { resource:'gtnx_core' });
});

btnRestartServer?.addEventListener('click', async () => {
  const ok = confirm('¿Seguro? Esto reinicia el servidor completo.');
  if(!ok) return;
  out.textContent = 'Reiniciando servidor…';
  await call('server.restart_all', { confirm:true });
});

window.addEventListener('gtnxOwnerReply', (e) => {
  const r = e.detail || {};
  if(!r.action) return;

  if(r.ok){
    out.textContent = `${r.action} OK`;
  }else{
    out.textContent = `${r.action} ERROR: ${r.err || 'failed'}`;
  }
});

(async function bootstrap(){
  // no tenemos “get overview” como NUI call (para mantenerlo simple), así que mostramos placeholders.
  kv(econKV, [
    { k:'priceMultiplier', v:'(ver tab Economy)' },
    { k:'payoutMultiplier', v:'(ver tab Economy)' },
    { k:'taxMultiplier', v:'(ver tab Economy)' },
  ]);
  kv(powersKV, [
    { k:'Roles', v:'(ver tab Powers)' },
    { k:'Caps', v:'(ver tab Powers)' },
  ]);
  onlineCount.textContent = '—';
})();

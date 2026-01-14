const btnOverview = document.getElementById('btnOverview');
const kv = document.getElementById('kv');
const out = document.getElementById('out');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}

function renderKV(rows){
  kv.innerHTML = '';
  for(const r of rows){
    const el = document.createElement('div');
    el.className = 'kvRow';
    el.innerHTML = `<div>${r.k}</div><div><b>${r.v}</b></div>`;
    kv.appendChild(el);
  }
}

async function load(){
  out.textContent = 'Cargando…';
  const r = await nui('staff:req', { action:'overview', payload:{} });
  if(!r.ok){
    out.textContent = `Error: ${r.err || 'failed'}`;
    return;
  }
  const d = r.data || {};
  renderKV([
    { k:'Online', v: String(d.online ?? '—') },
    { k:'ServerTime', v: String(d.serverTime ?? '—') },
  ]);
  out.textContent = 'Listo';
}

btnOverview?.addEventListener('click', load);
load();

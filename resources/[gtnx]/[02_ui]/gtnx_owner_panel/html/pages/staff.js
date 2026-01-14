const btnLoad = document.getElementById('btnLoad');
const out = document.getElementById('out');
const list = document.getElementById('list');

const target = document.getElementById('target');
const roleId = document.getElementById('roleId');
const cap = document.getElementById('cap');
const exp = document.getElementById('exp');

const btnSetRole = document.getElementById('btnSetRole');
const btnGrant = document.getElementById('btnGrant');
const btnRevoke = document.getElementById('btnRevoke');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}
async function call(action, payload){ await nui('owner:call', { action, payload }); }

function render(players){
  list.innerHTML = '';
  for(const p of (players||[])){
    const el = document.createElement('div');
    el.className = 'p';
    el.innerHTML = `
      <div class="left">
        <div class="name">#${p.src} ${p.name}</div>
        <div class="meta2">role: <b>${p.role}</b></div>
      </div>
      <div class="caps">${(p.caps||[]).slice(0,6).join(' • ')}</div>
    `;
    list.appendChild(el);
  }
}

btnLoad?.addEventListener('click', async () => {
  out.textContent = 'Cargando online…';
  // No hay action de list en server (para mantenerlo simple). Lo agregamos cuando quieras.
  out.textContent = 'Endpoint de lectura online no implementado aún (lo agrego rápido si lo querés live).';
});

btnSetRole?.addEventListener('click', async () => {
  if(!target.value.trim() || !roleId.value.trim()) return;
  out.textContent = 'Set role…';
  await call('power.setRole', { target: target.value.trim(), roleId: roleId.value.trim() });
});

btnGrant?.addEventListener('click', async () => {
  if(!target.value.trim() || !cap.value.trim()) return;
  out.textContent = 'Grant cap…';
  const ex = Number(exp.value || 0) || 0;
  await call('power.grant', { target: target.value.trim(), cap: cap.value.trim(), expiresSeconds: ex });
});

btnRevoke?.addEventListener('click', async () => {
  if(!target.value.trim() || !cap.value.trim()) return;
  out.textContent = 'Revoke cap…';
  await call('power.revoke', { target: target.value.trim(), cap: cap.value.trim() });
});

window.addEventListener('gtnxOwnerReply', (e) => {
  const r = e.detail || {};
  if(!r.action) return;
  if(r.ok) out.textContent = `${r.action} OK`;
  else out.textContent = `${r.action} ERROR: ${r.err || 'failed'}`;
});

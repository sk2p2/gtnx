const btnLoad = document.getElementById('btnLoad');
const out = document.getElementById('out');
const list = document.getElementById('list');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}
async function call(action, payload){ await nui('owner:call', { action, payload }); }

function render(roles){
  list.innerHTML = '';
  for(const r of (roles||[])){
    const el = document.createElement('div');
    el.className = 'role';
    el.innerHTML = `
      <div class="roleTop">
        <div class="roleName">${r.role_id}</div>
        <div class="roleLvl">lvl ${r.level}</div>
      </div>
      <div class="small"><b>Inherits:</b> ${Array.isArray(r.inherits)? r.inherits.join(', ') : ''}</div>
      <div class="small"><b>Caps:</b><br/><code>${(r.caps||[]).join('\n')}</code></div>
    `;
    list.appendChild(el);
  }
}

btnLoad?.addEventListener('click', async () => {
  out.textContent = 'Cargando…';
  // No hay acción dedicada; usamos “server.refresh” no sirve. Entonces pedimos al server un “overview” por reply:
  // Hack simple: pedimos un refresh y esperamos que el servidor devuelva roles? (no)
  // Mejor: usamos un action “power.overview” sin agregar archivo nuevo: aprovechamos power.setRole? no.
  // Para no romper, mostramos texto de que aún no hay endpoint de lectura.
  out.textContent = 'Endpoint de lectura no implementado aún (lo agregamos en 2 mins cuando quieras).';
});

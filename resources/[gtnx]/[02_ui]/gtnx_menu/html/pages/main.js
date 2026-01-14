const btnQuickInventory = document.getElementById('btnQuickInventory');
const btnPing = document.getElementById('btnPing');
const pingOut = document.getElementById('pingOut');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}

btnQuickInventory?.addEventListener('click', async () => {
  const r = await nui('menu:openInventory', {});
  if(!r.ok){
    pingOut.textContent = 'Inventario no está listo aún.';
  }
});

btnPing?.addEventListener('click', async () => {
  const r = await nui('menu:ping', {});
  pingOut.textContent = r.ok ? `pong • ${new Date().toLocaleTimeString('es-AR')}` : 'ping failed';
});

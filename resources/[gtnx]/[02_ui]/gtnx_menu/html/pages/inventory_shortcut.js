const btnOpenInv = document.getElementById('btnOpenInv');
const invOut = document.getElementById('invOut');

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

btnOpenInv?.addEventListener('click', async () => {
  const r = await nui('menu:openInventory', {});
  invOut.textContent = r.ok ? 'Abriendo inventario…' : 'Inventario no está listo aún.';
});

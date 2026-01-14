const wTarget = document.getElementById('wTarget');
const wMsg = document.getElementById('wMsg');
const wBtn = document.getElementById('wBtn');
const wOut = document.getElementById('wOut');

const kTarget = document.getElementById('kTarget');
const kReason = document.getElementById('kReason');
const kBtn = document.getElementById('kBtn');
const kOut = document.getElementById('kOut');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}

wBtn?.addEventListener('click', async () => {
  wOut.textContent = 'Enviando…';
  const r = await nui('staff:req', { action:'warn', payload:{ target:Number(wTarget.value||0), message:(wMsg.value||'Advertencia') } });
  wOut.textContent = r.ok ? 'OK' : `ERROR: ${r.err||'failed'}`;
});

kBtn?.addEventListener('click', async () => {
  const ok = confirm('¿Seguro? Kick inmediato.');
  if(!ok) return;
  kOut.textContent = 'Kick…';
  const r = await nui('staff:req', { action:'kick', payload:{ target:Number(kTarget.value||0), reason:(kReason.value||'Kick') } });
  kOut.textContent = r.ok ? 'OK' : `ERROR: ${r.err||'failed'}`;
});

const app = document.getElementById('app');
const code = document.getElementById('code');
const out = document.getElementById('out');
const btnClose = document.getElementById('close');
const btnRedeem = document.getElementById('redeem');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>null);
  if(!res) return { ok:false, err:'fetch_failed' };
  return await res.json().catch(()=>({ ok:false, err:'json_failed' }));
}

function setOut(t){ out.textContent = t || ''; }

btnClose.addEventListener('click', async () => {
  await nui('codes:close', {});
});

btnRedeem.addEventListener('click', async () => {
  const c = (code.value || '').trim();
  if(!c){ setOut('Ingresá un código.'); return; }
  setOut('Canjeando…');
  const r = await nui('codes:redeem', { code: c });
  setOut(r.ok ? 'Listo.' : ('Error: ' + (r.err || 'failed')));
  if(r.ok) code.value = '';
});

code.addEventListener('keydown', (e) => {
  if(e.key === 'Enter') btnRedeem.click();
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'codes:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'codes:boot'){
    setOut('');
    setTimeout(()=>code.focus(), 50);
  }
});

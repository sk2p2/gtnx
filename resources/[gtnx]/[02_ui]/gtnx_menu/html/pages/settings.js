const hud = document.getElementById('hud');
const sound = document.getElementById('sound');
const save = document.getElementById('save');
const out = document.getElementById('out');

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

function loadLocal(){
  hud.value = localStorage.getItem('gtnx:set:hud') || 'on';
  sound.value = localStorage.getItem('gtnx:set:sound') || 'on';
}

save?.addEventListener('click', async () => {
  localStorage.setItem('gtnx:set:hud', hud.value);
  localStorage.setItem('gtnx:set:sound', sound.value);

  await nui('menu:saveSettings', { hud:hud.value, sound:sound.value });

  out.textContent = 'Guardado.';
  setTimeout(() => out.textContent = '', 1500);
});

loadLocal();

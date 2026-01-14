const price = document.getElementById('price');
const payout = document.getElementById('payout');
const tax = document.getElementById('tax');
const out = document.getElementById('out');
const btnApply = document.getElementById('btnApply');

async function nui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  const res = await fetch(url, { method:'POST', headers:{'Content-Type':'application/json'}, body: JSON.stringify(payload||{}) }).catch(()=>null);
  if(!res) return { ok:false };
  return await res.json().catch(()=>({ ok:false }));
}
async function call(action, payload){ await nui('owner:call', { action, payload }); }

btnApply?.addEventListener('click', async () => {
  out.textContent = 'Aplicando…';
  await call('economy.set', {
    priceMultiplier: Number(price.value || 1.0),
    payoutMultiplier: Number(payout.value || 1.0),
    taxMultiplier: Number(tax.value || 1.0),
  });
});

window.addEventListener('gtnxOwnerReply', (e) => {
  const r = e.detail || {};
  if(r.action !== 'economy.set') return;
  if(r.ok){
    out.textContent = `OK: price=${r.data.priceMultiplier} payout=${r.data.payoutMultiplier} tax=${r.data.taxMultiplier}`;
  }else{
    out.textContent = `ERROR: ${r.err || 'failed'}`;
  }
});

const app = document.getElementById('app');
const storeLabel = document.getElementById('storeLabel');
const itemsEl = document.getElementById('items');
const cartEl = document.getElementById('cart');
const totalEl = document.getElementById('total');
const outEl = document.getElementById('out');
const multEl = document.getElementById('mult');

const btnClose = document.getElementById('close');
const btnBuy = document.getElementById('buy');

let payload = null;
let cart = []; // {item,label,price,qty}

function setOut(t){ outEl.textContent = t || ''; }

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

function money(n){
  n = Number(n||0);
  return '$' + n.toLocaleString('es-AR');
}

function recalc(){
  const total = cart.reduce((a,b)=>a + (Number(b.price||0)*Number(b.qty||0)), 0);
  totalEl.textContent = money(total);
}

function renderItems(){
  itemsEl.innerHTML = '';
  const items = (payload && payload.items) || [];
  if(items.length === 0){
    itemsEl.innerHTML = `<div class="row"><div class="k"><b>Sin items</b><div class="small">—</div></div></div>`;
    return;
  }

  for(const it of items){
    const row = document.createElement('div');
    row.className = 'row';

    const left = document.createElement('div');
    left.className = 'k';
    left.innerHTML = `<b>${it.label || it.item}</b><div class="small">${it.item} · ${money(it.price)}</div>`;

    const right = document.createElement('div');
    right.className = 'qty';

    const inp = document.createElement('input');
    inp.type = 'number';
    inp.min = '1';
    inp.max = '250';
    inp.value = '1';

    const add = document.createElement('button');
    add.className = 'btn';
    add.textContent = 'Agregar';

    add.onclick = () => {
      const qty = Math.max(1, Math.min(250, Number(inp.value||1)));
      const existing = cart.find(x => x.item === it.item);
      if(existing) existing.qty += qty;
      else cart.push({ item: it.item, label: it.label || it.item, price: it.price, qty });
      renderCart();
      recalc();
      setOut('');
    };

    right.appendChild(inp);
    right.appendChild(add);

    row.appendChild(left);
    row.appendChild(right);
    itemsEl.appendChild(row);
  }
}

function renderCart(){
  cartEl.innerHTML = '';
  if(cart.length === 0){
    cartEl.innerHTML = `<div class="row"><div class="k"><b>Vacío</b><div class="small">Agregá productos</div></div></div>`;
    return;
  }

  for(const c of cart){
    const row = document.createElement('div');
    row.className = 'row';

    const left = document.createElement('div');
    left.className = 'k';
    left.innerHTML = `<b>${c.label}</b><div class="small">${c.item} · ${money(c.price)} c/u</div>`;

    const right = document.createElement('div');
    right.className = 'qty';

    const inp = document.createElement('input');
    inp.type = 'number';
    inp.min = '1';
    inp.max = '250';
    inp.value = String(c.qty);

    inp.onchange = () => {
      c.qty = Math.max(1, Math.min(250, Number(inp.value||1)));
      recalc();
    };

    const del = document.createElement('button');
    del.className = 'btn ghost';
    del.textContent = 'Quitar';
    del.onclick = () => {
      cart = cart.filter(x => x.item !== c.item);
      renderCart();
      recalc();
    };

    right.appendChild(inp);
    right.appendChild(del);

    row.appendChild(left);
    row.appendChild(right);
    cartEl.appendChild(row);
  }
}

btnClose.addEventListener('click', async () => {
  await nui('shop:close', {});
});

btnBuy.addEventListener('click', async () => {
  if(!payload) return;
  if(cart.length === 0){ setOut('Carrito vacío.'); return; }
  setOut('Procesando…');

  const cartSend = cart.map(c => ({ item:c.item, qty:c.qty }));
  const r = await nui('shop:buy', { cart: cartSend });

  if(r.ok){
    setOut('Compra exitosa.');
    cart = [];
    renderCart();
    recalc();
  } else {
    setOut('Error: ' + (r.err || 'failed'));
  }
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'shop:setOpen'){
    const open = !!(m.data && m.data.open);
    app.classList.toggle('hidden', !open);
    if(open) setOut('');
  }
  if(m.type === 'shop:load'){
    payload = m.data || null;
    cart = [];
    storeLabel.textContent = payload?.label || 'Tienda';
    multEl.textContent = 'x' + Number(payload?.pricing?.multiplier || 1).toFixed(2);
    renderItems();
    renderCart();
    recalc();
    setOut('');
  }
});

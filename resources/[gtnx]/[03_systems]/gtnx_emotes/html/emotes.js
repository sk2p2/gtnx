const app = document.getElementById('app');
const title = document.getElementById('title');
const q = document.getElementById('q');
const list = document.getElementById('list');
const btnClose = document.getElementById('close');
const btnStop = document.getElementById('stop');
const btnFav = document.getElementById('favToggle');

let data = { title:'Emotes', list:[], canRestricted:false };
let showFav = false;

const keyFav = 'gtnx_emotes_favs_v1';
function loadFavs(){
  try{ return JSON.parse(localStorage.getItem(keyFav) || '[]'); }catch(e){ return []; }
}
function saveFavs(f){
  try{ localStorage.setItem(keyFav, JSON.stringify(f)); }catch(e){}
}
function isFav(name){
  const f = loadFavs();
  return f.includes(name);
}
function toggleFav(name){
  const f = loadFavs();
  const i = f.indexOf(name);
  if(i >= 0) f.splice(i,1);
  else f.push(name);
  saveFavs(f);
}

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

function render(){
  list.innerHTML = '';
  const query = (q.value || '').trim().toLowerCase();
  const favs = loadFavs();

  const filtered = data.list.filter(e => {
    if(e.restricted && !data.canRestricted) return false;
    if(showFav && !favs.includes(e.name)) return false;
    if(!query) return true;
    return (e.label || '').toLowerCase().includes(query) || (e.name || '').toLowerCase().includes(query);
  });

  if(filtered.length === 0){
    list.innerHTML = `<div class="row"><div class="k"><b>Sin resultados</b><div class="small">Probá otro filtro</div></div></div>`;
    return;
  }

  for(const e of filtered){
    const row = document.createElement('div');
    row.className = 'row';

    const left = document.createElement('div');
    left.className = 'k';
    left.innerHTML = `<b>${e.label || e.name}</b><div class="small">/${e.name} · type: ${e.type}</div>`;

    const right = document.createElement('div');
    right.className = 'badges';

    const fav = document.createElement('button');
    fav.className = 'btn ghost';
    fav.textContent = isFav(e.name) ? '★' : '☆';
    fav.onclick = (ev) => {
      ev.stopPropagation();
      toggleFav(e.name);
      render();
    };

    const badge = document.createElement('div');
    badge.className = 'badge';
    badge.textContent = e.restricted ? 'RESTRINGIDO' : 'OK';

    right.appendChild(fav);
    right.appendChild(badge);

    row.appendChild(left);
    row.appendChild(right);

    row.onclick = async () => {
      await nui('emotes:play', { name: e.name });
    };

    list.appendChild(row);
  }
}

btnClose.addEventListener('click', async () => {
  await nui('emotes:close', {});
});

btnStop.addEventListener('click', async () => {
  await nui('emotes:stop', {});
});

btnFav.addEventListener('click', () => {
  showFav = !showFav;
  btnFav.textContent = showFav ? '★ Solo favoritos' : '★ Favoritos';
  render();
});

q.addEventListener('input', render);
q.addEventListener('keydown', (e) => {
  if(e.key === 'Escape') btnClose.click();
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'emotes:open'){
    data = m.data || data;
    title.textContent = data.title || 'Emotes';
    app.classList.remove('hidden');
    showFav = false;
    btnFav.textContent = '★ Favoritos';
    q.value = '';
    setTimeout(()=>q.focus(), 60);
    render();
  }
});

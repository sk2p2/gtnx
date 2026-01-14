const phone = document.getElementById('phone');
const outEl = document.getElementById('out');
const titleEl = document.getElementById('title');
const myNumberEl = document.getElementById('myNumber');
const sbTimeEl = document.getElementById('sbTime');

const closeBtn = document.getElementById('close');

const dockBtns = Array.from(document.querySelectorAll('.dockbtn'));
const scrSms = document.getElementById('scrSms');
const scrContacts = document.getElementById('scrContacts');
const scrTw = document.getElementById('scrTw');
const scrAds = document.getElementById('scrAds');
const scrDispatch = document.getElementById('scrDispatch');

const threadsEl = document.getElementById('threads');
const messagesEl = document.getElementById('messages');
const threadTitleEl = document.getElementById('threadTitle');
const refreshThreadsBtn = document.getElementById('refreshThreads');
const markReadBtn = document.getElementById('markRead');

const smsToEl = document.getElementById('smsTo');
const smsBodyEl = document.getElementById('smsBody');
const sendSmsBtn = document.getElementById('sendSms');

const cNameEl = document.getElementById('cName');
const cNumberEl = document.getElementById('cNumber');
const cNoteEl = document.getElementById('cNote');
const addContactBtn = document.getElementById('addContact');
const refreshContactsBtn = document.getElementById('refreshContacts');
const contactsEl = document.getElementById('contacts');

const handleEl = document.getElementById('handle');
const setHandleBtn = document.getElementById('setHandle');
const twBodyEl = document.getElementById('twBody');
const postTwBtn = document.getElementById('postTw');
const refreshTwBtn = document.getElementById('refreshTw');
const twFeedEl = document.getElementById('twFeed');

const adBodyEl = document.getElementById('adBody');
const postAdBtn = document.getElementById('postAd');
const refreshAdsBtn = document.getElementById('refreshAds');
const adsEl = document.getElementById('ads');

const dChannelEl = document.getElementById('dChannel');
const dBodyEl = document.getElementById('dBody');
const callDispatchBtn = document.getElementById('callDispatch');
const refreshDispatchBtn = document.getElementById('refreshDispatch');
const dispatchEl = document.getElementById('dispatch');

let state = {
  me: { number:'', handle:'' },
  threads: [],
  activeThread: null,
  messages: [],
  contacts: [],
  tw: [],
  ads: [],
  dispatch: []
};

function toast(msg){
  outEl.textContent = msg || '';
  outEl.classList.add('show');
  clearTimeout(toast._t);
  toast._t = setTimeout(()=> outEl.classList.remove('show'), 1600);
}

function show(open){
  phone.classList.toggle('hidden', !open);
  phone.setAttribute('aria-hidden', open ? 'false' : 'true');
  if(open) toast('');
}

function fmtTs(ts){
  if(!ts) return '';
  const d = new Date(ts * 1000);
  return d.toLocaleString();
}

function row(html){
  const d = document.createElement('div');
  d.className = 'row';
  d.innerHTML = html;
  return d;
}

async function req(ev, data){
  const res = await fetch(`https://${GetParentResourceName()}/phone:req`, {
    method:'POST',
    headers:{'Content-Type':'application/json'},
    body: JSON.stringify({ ev, data })
  }).catch(()=>null);
  if(!res) return { ok:false, err:'fetch_failed' };
  return await res.json().catch(()=>({ ok:false, err:'json_failed' }));
}

function setTab(tab){
  dockBtns.forEach(b => b.classList.toggle('active', b.dataset.tab === tab));
  scrSms.classList.toggle('hidden', tab !== 'sms');
  scrContacts.classList.toggle('hidden', tab !== 'contacts');
  scrTw.classList.toggle('hidden', tab !== 'tw');
  scrAds.classList.toggle('hidden', tab !== 'ads');
  scrDispatch.classList.toggle('hidden', tab !== 'dispatch');
}

dockBtns.forEach(b => b.addEventListener('click', ()=> setTab(b.dataset.tab)));

closeBtn.addEventListener('click', async ()=>{
  await fetch(`https://${GetParentResourceName()}/phone:close`, { method:'POST', body:'{}' }).catch(()=>null);
});

/* ---------- SMS ---------- */

function renderThreads(){
  threadsEl.innerHTML = '';
  if(!state.threads || state.threads.length === 0){
    threadsEl.appendChild(row(`<div class="k"><b>Sin chats</b><div class="small">Mandá un SMS</div></div>`));
    return;
  }
  for(const t of state.threads){
    const unread = (t.unread||0) > 0 ? ` · 🔴 ${t.unread}` : '';
    const r = row(`<div class="k"><b>${t.peer_number}${unread}</b><div class="small">${(t.last_message||'').slice(0,60)} · ${fmtTs(t.last_at)}</div></div><div class="small">Abrir</div>`);
    r.onclick = async ()=>{
      state.activeThread = t.thread_id;
      threadTitleEl.textContent = `Mensajes (${t.peer_number})`;
      const rr = await req('gtnx:phone:sms:messages', { thread_id: t.thread_id });
      if(rr.ok){ state.messages = rr.data || []; renderMessages(); toast(''); }
      else toast('Error: '+(rr.err||'fail'));
    };
    threadsEl.appendChild(r);
  }
}

function renderMessages(){
  messagesEl.innerHTML = '';
  if(!state.messages || state.messages.length === 0){
    messagesEl.appendChild(row(`<div class="k"><b>Sin mensajes</b><div class="small">Escribí abajo</div></div>`));
    return;
  }
  const msgs = [...state.messages].reverse();
  for(const m of msgs){
    const mine = (m.sender_number === state.me.number);
    const who = mine ? 'Yo' : (m.sender_number || '???');
    messagesEl.appendChild(row(`<div class="k"><b>${who}</b><div class="small">${m.body}</div><div class="small">${fmtTs(m.created_at)}</div></div>`));
  }
}

async function refreshThreads(){
  const rr = await req('gtnx:phone:sms:threads', {});
  if(rr.ok){ state.threads = rr.data || []; renderThreads(); }
  else toast('Error: '+(rr.err||'fail'));
}
refreshThreadsBtn.onclick = refreshThreads;

markReadBtn.onclick = async ()=>{
  if(!state.activeThread){ toast('Abrí un chat.'); return; }
  const rr = await req('gtnx:phone:sms:read', { thread_id: state.activeThread });
  toast(rr.ok ? 'Marcado leído.' : ('Error: '+(rr.err||'fail')));
  await refreshThreads();
};

sendSmsBtn.onclick = async ()=>{
  const to = (smsToEl.value||'').trim();
  const body = (smsBodyEl.value||'').trim();
  if(!to || !body){ toast('Falta número o texto.'); return; }
  const rr = await req('gtnx:phone:sms:send', { to, body });
  if(rr.ok){
    smsBodyEl.value = '';
    toast('Enviado.');
    await refreshThreads();
  }else toast('Error: '+(rr.err||'fail'));
};

/* ---------- CONTACTS ---------- */

function renderContacts(){
  contactsEl.innerHTML = '';
  if(!state.contacts || state.contacts.length === 0){
    contactsEl.appendChild(row(`<div class="k"><b>Sin contactos</b><div class="small">Agregá arriba</div></div>`));
    return;
  }
  for(const c of state.contacts){
    const fav = (c.is_favorite==1) ? '⭐ ' : '';
    const r = row(`<div class="k"><b>${fav}${c.name}</b><div class="small">${c.number} · ${c.note||''}</div></div><div class="small">SMS</div>`);
    r.onclick = ()=>{
      smsToEl.value = c.number;
      setTab('sms');
      toast('Número listo para SMS.');
    };
    contactsEl.appendChild(r);
  }
}

async function refreshContacts(){
  const rr = await req('gtnx:phone:contacts:list', {});
  if(rr.ok){ state.contacts = rr.data || []; renderContacts(); }
  else toast('Error: '+(rr.err||'fail'));
}
refreshContactsBtn.onclick = refreshContacts;

addContactBtn.onclick = async ()=>{
  const name = (cNameEl.value||'').trim();
  const number = (cNumberEl.value||'').trim();
  const note = (cNoteEl.value||'').trim();
  const rr = await req('gtnx:phone:contacts:add', { name, number, note, is_favorite:false });
  if(rr.ok){
    cNameEl.value=''; cNumberEl.value=''; cNoteEl.value='';
    toast('Contacto agregado.');
    await refreshContacts();
  }else toast('Error: '+(rr.err||'fail'));
};

/* ---------- TWATTER ---------- */

function renderTw(){
  twFeedEl.innerHTML = '';
  if(!state.tw || state.tw.length === 0){
    twFeedEl.appendChild(row(`<div class="k"><b>Sin posts</b><div class="small">Posteá algo IC</div></div>`));
    return;
  }
  for(const p of state.tw){
    twFeedEl.appendChild(row(`<div class="k"><b>@${p.handle}</b><div class="small">${p.body}</div><div class="small">${fmtTs(p.created_at)}</div></div><div class="small">${p.phone_number||''}</div>`));
  }
}

async function refreshTw(){
  const rr = await req('gtnx:phone:tw:feed', {});
  if(rr.ok){ state.tw = rr.data || []; renderTw(); }
  else toast('Error: '+(rr.err||'fail'));
}
refreshTwBtn.onclick = refreshTw;

setHandleBtn.onclick = async ()=>{
  const handle = (handleEl.value||'').trim();
  const rr = await req('gtnx:phone:tw:handle', { handle });
  toast(rr.ok ? 'Handle actualizado.' : ('Error: '+(rr.err||'fail')));
};

postTwBtn.onclick = async ()=>{
  const body = (twBodyEl.value||'').trim();
  const rr = await req('gtnx:phone:tw:post', { body });
  if(rr.ok){ twBodyEl.value=''; toast('Post OK.'); await refreshTw(); }
  else toast('Error: '+(rr.err||'fail'));
};

/* ---------- ADS ---------- */

function renderAds(){
  adsEl.innerHTML = '';
  if(!state.ads || state.ads.length === 0){
    adsEl.appendChild(row(`<div class="k"><b>Sin clasificados</b><div class="small">Publicá uno</div></div>`));
    return;
  }
  for(const a of state.ads){
    const r = row(`<div class="k"><b>${a.phone_number}</b><div class="small">${a.body}</div><div class="small">${fmtTs(a.created_at)}</div></div><div class="small">SMS</div>`);
    r.onclick = ()=>{
      smsToEl.value = a.phone_number;
      setTab('sms');
      toast('Número listo para SMS.');
    };
    adsEl.appendChild(r);
  }
}

async function refreshAds(){
  const rr = await req('gtnx:phone:ads:list', {});
  if(rr.ok){ state.ads = rr.data || []; renderAds(); }
  else toast('Error: '+(rr.err||'fail'));
}
refreshAdsBtn.onclick = refreshAds;

postAdBtn.onclick = async ()=>{
  const body = (adBodyEl.value||'').trim();
  const rr = await req('gtnx:phone:ads:post', { body });
  if(rr.ok){ adBodyEl.value=''; toast('Publicado.'); await refreshAds(); }
  else toast('Error: '+(rr.err||'fail'));
};

/* ---------- DISPATCH ---------- */

function renderDispatch(){
  dispatchEl.innerHTML = '';
  if(!state.dispatch || state.dispatch.length === 0){
    dispatchEl.appendChild(row(`<div class="k"><b>Sin historial</b><div class="small">Llamá al 911/311</div></div>`));
    return;
  }
  for(const c of state.dispatch){
    dispatchEl.appendChild(row(`<div class="k"><b>${c.channel} · ${c.phone_number}</b><div class="small">${c.body}</div><div class="small">${fmtTs(c.created_at)}</div></div><div class="small">OK</div>`));
  }
}

async function refreshDispatch(){
  const rr = await req('gtnx:phone:dispatch:list', {});
  if(rr.ok){ state.dispatch = rr.data || []; renderDispatch(); }
  else toast('Error: '+(rr.err||'fail'));
}
refreshDispatchBtn.onclick = refreshDispatch;

callDispatchBtn.onclick = async ()=>{
  const channel = dChannelEl.value;
  const body = (dBodyEl.value||'').trim();
  if(!body){ toast('Escribí un motivo.'); return; }
  const rr = await req('gtnx:phone:dispatch:call', { channel, body, coords: { x:0,y:0,z:0 } });
  if(rr.ok){ dBodyEl.value=''; toast('Enviado.'); await refreshDispatch(); }
  else toast('Error: '+(rr.err||'fail'));
};

/* ---------- Time ---------- */
function updateTime(){
  const d = new Date();
  const hh = String(d.getHours()).padStart(2,'0');
  const mm = String(d.getMinutes()).padStart(2,'0');
  sbTimeEl.textContent = `${hh}:${mm}`;
}
setInterval(updateTime, 1000);
updateTime();

/* ---------- NUI messages ---------- */
window.addEventListener('message', (event)=>{
  const m = event.data || {};
  if(m.type === 'phone:setOpen'){
    show(!!m.data?.open);
  }
  if(m.type === 'phone:load'){
    const p = m.data || {};
    titleEl.textContent = p.title || 'Phone';
    state.me = p.me || state.me;
    state.threads = p.threads || [];
    state.contacts = p.contacts || [];
    state.tw = p.tw || [];
    state.ads = p.ads || [];
    state.dispatch = p.dispatch || [];
    myNumberEl.textContent = state.me.number ? ('+'+state.me.number) : '+—';
    handleEl.value = state.me.handle || '';

    renderThreads();
    renderContacts();
    renderTw();
    renderAds();
    renderDispatch();

    setTab('sms');
  }
  if(m.type === 'phone:pushSMS'){
    refreshThreads();
    if(state.activeThread){
      req('gtnx:phone:sms:messages', { thread_id: state.activeThread }).then(rr=>{
        if(rr.ok){ state.messages = rr.data || []; renderMessages(); }
      });
    }
    toast('Nuevo SMS');
  }
});

// fallback
window.GetParentResourceName = window.GetParentResourceName || (()=>'gtnx_phone');

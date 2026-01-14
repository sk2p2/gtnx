const wrap = document.getElementById('wrap');
const messages = document.getElementById('messages');
const input = document.getElementById('input');
const channel = document.getElementById('channel');
const snd = document.getElementById('snd');

let isOpen = false;
let maxLines = 140;
let fadeMs = 9000;
let soundEnabled = true;

function esc(str) {
  return String(str ?? '').replace(/[&<>"']/g, s => ({
    '&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'
  }[s]));
}

function fmtTime(ts){
  try{
    const d = new Date((ts||0)*1000);
    const hh = String(d.getHours()).padStart(2,'0');
    const mm = String(d.getMinutes()).padStart(2,'0');
    return `${hh}:${mm}`;
  }catch(e){ return ''; }
}

function playSound(){
  if(!soundEnabled) return;
  if(!snd) return;
  try{
    snd.currentTime = 0;
    snd.volume = 0.25;
    snd.play().catch(()=>{});
  }catch(e){}
}

function pushLine(data){
  const ch = data.channel || 'ic';
  const badge = (ch || 'ic').toUpperCase();
  const name = data.name || '';
  const msg = data.msg || '';
  const ts = data.ts || 0;

  const el = document.createElement('div');
  el.className = 'msg';
  el.innerHTML = `
    <div class="badge">${esc(badge)}</div>
    <div class="content">
      <div class="header">
        <div class="name">${esc(name)}</div>
        <div class="time">${esc(fmtTime(ts))}</div>
      </div>
      <div class="text">${esc(msg)}</div>
    </div>
  `;

  messages.appendChild(el);

  // trim
  while(messages.children.length > maxLines){
    messages.removeChild(messages.firstChild);
  }

  messages.scrollTop = messages.scrollHeight;

  // auto-hide if not open
  if(!isOpen){
    wrap.classList.remove('hidden');
    setTimeout(() => {
      if(!isOpen) wrap.classList.add('hidden');
    }, fadeMs);
  }

  playSound();
}

function setOpen(open){
  isOpen = !!open;
  if(isOpen){
    wrap.classList.remove('hidden');
    setTimeout(() => input.focus(), 0);
  }else{
    input.blur();
    wrap.classList.add('hidden');
  }
}

async function postNui(endpoint, payload){
  const url = `https://${GetParentResourceName()}/${endpoint}`;
  await fetch(url, {
    method:'POST',
    headers:{ 'Content-Type':'application/json' },
    body: JSON.stringify(payload || {})
  }).catch(()=>{});
}

input.addEventListener('keydown', async (e) => {
  if(e.key === 'Escape'){
    await postNui('chat:close', {});
  }
  if(e.key !== 'Enter') return;

  const msg = (input.value || '').trim();
  if(!msg){
    await postNui('chat:close', {});
    return;
  }

  const ch = channel.value || 'ic';
  input.value = '';

  await postNui('chat:send', { channel: ch, msg });
  await postNui('chat:close', {});
});

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'chat:setOpen'){
    setOpen(m.open);
  }
  if(m.type === 'chat:push'){
    pushLine(m.data || {});
  }
});

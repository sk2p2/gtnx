const el = (id) => document.getElementById(id);

const hp = el('hp');
const arm = el('arm');
const stm = el('stm');

const hungerV = el('hungerV');
const thirstV = el('thirstV');
const stressV = el('stressV');

const vTalk = el('vTalk');
const vRange = el('vRange');
const vRadio = el('vRadio');

const cashV = el('cashV');
const bankV = el('bankV');
const moneyRow = el('moneyRow');

function setBar(node, val){
  val = Math.max(0, Math.min(100, Number(val || 0)));
  node.style.width = `${val}%`;
}

function fmtMoney(n){
  if(n === null || n === undefined) return '—';
  const x = Number(n);
  if(Number.isNaN(x)) return '—';
  return x.toLocaleString('es-AR');
}

function updateHUD(d){
  setBar(hp, d.health);
  setBar(arm, d.armor);
  setBar(stm, d.stamina);

  hungerV.textContent = Math.max(0, Math.min(100, Number(d.hunger ?? 100)));
  thirstV.textContent = Math.max(0, Math.min(100, Number(d.thirst ?? 100)));
  stressV.textContent = Math.max(0, Math.min(100, Number(d.stress ?? 0)));

  const voice = d.voice || {};
  const talking = !!voice.talking;
  const radio = !!voice.radio;
  const range = (voice.range || 'normal');

  vRange.textContent = range;
  vRadio.textContent = radio ? '• radio' : '';

  if(talking){
    vTalk.style.background = 'rgba(255,255,255,.92)';
    vTalk.style.boxShadow = '0 0 16px rgba(255,255,255,.35)';
  }else{
    vTalk.style.background = 'rgba(255,255,255,.35)';
    vTalk.style.boxShadow = '0 0 0 rgba(255,255,255,0)';
  }

  // Money opcional
  const hasMoney = (d.cash !== null && d.cash !== undefined) || (d.bank !== null && d.bank !== undefined);
  moneyRow.style.display = hasMoney ? 'flex' : 'none';
  if(hasMoney){
    cashV.textContent = fmtMoney(d.cash);
    bankV.textContent = fmtMoney(d.bank);
  }
}

window.addEventListener('message', (event) => {
  const m = event.data || {};
  if(m.type === 'hud:update'){
    updateHUD(m.data || {});
  }
});

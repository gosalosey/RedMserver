// The stable window. It only shows and asks: the server decides every price.
'use strict';
const $ = id => document.getElementById(id);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const cash = v => '$' + Number(v).toFixed(2).replace(/\.00$/, '');
const post = (name, data) => fetch(`https://${typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'sb_stables'}/${name}`,
  { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) }).then(r => r.json()).catch(() => ({}));
const TABS = [['mine', 'My Horses'], ['buy', 'Buy a Horse'], ['tack', 'Tack'], ['supplies', 'Supplies'], ['wagons', 'Wagons'], ['offers', 'Offers']];

const SORTS = { price: 'Cheapest first', high: 'Finest first', name: 'By name' };
let C = null, S = null, tab = 'mine', busy = false, dlg = null;
let sel = null, breed = null, coat = null, wagon = null, tackHorse = null, cat = 'Saddles', styleAt = {}, tried = null;
let find = '', kind = '', sort = 'price', showLevels = false, lastShown = '';

const rides = k => S.rides.filter(r => r.kind === k);
const ride = id => S.rides.find(r => r.id === id);
const list = v => Array.isArray(v) ? v : Object.values(v || {});
const gearOf = r => Array.isArray(r.gear) ? {} : { ...r.gear };
const first = k => rides(k).find(r => r.active) || rides(k)[0];

function toast(html, cls, ms) {
  const t = document.createElement('div');
  t.className = 'toast ' + (cls || ''); t.innerHTML = html;
  $('toasts').append(t);
  while ($('toasts').children.length > 4) $('toasts').firstChild.remove();
  setTimeout(() => t.remove(), ms || 3800);
}
async function ask(what, data, name) {            // one request at a time
  if (busy) return {};
  busy = true;
  const r = await post(name || 'do', name ? data : { what, data });
  busy = false;
  if (r.state) take(r.state);
  if (r.msg) toast(esc(r.msg), r.ok ? '' : 'bad');
  return r;
}
function take(s) {
  for (const k of ['rides', 'tack', 'offers', 'sent', 'near']) s[k] = list(s[k]);
  S = s;
}

// ---- what stands in the stable ------------------------------------------------
function show(d) {                                // d: {kind, model, gender, gear, level}; only when it changed
  const key = JSON.stringify(d);
  if (key === lastShown) return;
  lastShown = key;
  post('preview', d);
}
function showRide(r) { show(r.kind === 'wagon' ? { kind: 'wagon', model: r.model } : { kind: 'horse', model: r.model, gender: r.gender, gear: gearOf(r), level: r.level }); }
let statsFor = null;
function info(title, sub) {
  $('info').classList.toggle('hide', !title);
  if (!title) return;
  const st = statsFor && lastShown.includes(JSON.stringify(statsFor.model)) ? statsFor.stats : null;
  $('info').innerHTML = `<h2>${esc(title)}</h2><div class="sub">${esc(sub)}</div>` + (st ? st.map(([n, v, x]) =>
    `<div class="stat"><span>${n}</span><div class="pips">${Array.from({ length: 10 }, (_, i) => `<i class="${i < v ? 'f' : i < v + x ? 'x' : ''}"></i>`).join('')}</div></div>`).join('') : '');
}

// ---- pages --------------------------------------------------------------------
function bond(r) {
  const l = C.levels[r.level - 1];
  return `<div class="bond"><div class="top"><b>Bond ${r.level}: ${esc(l.name)}</b><span>${r.need ? `${r.into} / ${r.need}` : 'As close as can be'}</span></div>
    <div class="bar"><i style="width:${r.need ? Math.round(100 * r.into / r.need) : 100}%"></i></div></div>`;
}
const sexOf = r => r.gender === 'mare' ? 'Mare' : 'Stallion';
function chips(r) {
  return (r.active ? '<span class="chip on">Chosen</span>' : '') + (r.out ? '<span class="chip good">Out with you</span>' : '') +
    (r.rest > 0 ? '<span class="chip bad">Hurt, resting</span>' : '') + (S.sent.some(o => o.id === r.id) ? '<span class="chip">Offered</span>' : '');
}
function rideCard(r) {
  const on = sel === r.id, horse = r.kind === 'horse', sent = S.sent.find(o => o.id === r.id);
  return `<div class="item pick ${on ? 'on' : ''}" data-do="pick" data-id="${r.id}">
    <div class="row"><h2 class="grow">${esc(r.name)}</h2>${chips(r)}</div>
    <div class="sub">${esc(r.breed)}${horse ? `${r.coat ? ', ' + esc(r.coat) : ''} &middot; ${sexOf(r)}` : ''} &middot; carries ${r.cargo} items</div>
    ${horse ? bond(r) : ''}
    ${on ? `<div class="more">
      ${horse ? `<div class="row" style="margin-bottom:.8rem"><button class="btn" data-do="levels">${showLevels ? 'Hide' : 'What does the bond bring?'}</button></div>` : ''}
      ${horse && showLevels ? `<div class="levels">${C.levels.map((l, i) => `<div class="${i < r.level ? 'got' : ''}"><b>${i + 1}</b><span>${esc(l.perk)}</span></div>`).join('')}</div>` : ''}
      <div class="row">
        <button class="btn main" data-do="bring" data-id="${r.id}" ${r.rest > 0 ? 'disabled' : ''}>Bring it out</button>
        ${r.rest > 0 ? `<button class="btn" data-do="vet" data-id="${r.id}">Vet, ${cash(C.vet)}</button>` : ''}
        ${r.active ? '' : `<button class="btn" data-do="active" data-id="${r.id}">Choose</button>`}
        ${horse ? `<button class="btn" data-do="gotack" data-id="${r.id}">Tack</button>` : ''}
        <button class="btn" data-do="rename" data-id="${r.id}">Rename</button>
        <button class="btn" data-do="tradein" data-id="${r.id}">Trade in</button>
        ${sent ? `<button class="btn" data-do="withdraw" data-id="${r.id}">Take back offer</button>` : `<button class="btn" data-do="offer" data-id="${r.id}">Offer to a player</button>`}
        <button class="btn bad" data-do="sell" data-id="${r.id}">Sell, ${cash(r.cash)}</button>
      </div></div>` : ''}
  </div>`;
}
function ridesPage(k) {
  const mine = rides(k);
  if (!ride(sel) || ride(sel).kind !== k) sel = (first(k) || {}).id ?? null;
  return mine.map(rideCard).join('');
}
const page = {
  mine() {
    const n = rides('horse').length;
    if (!n) return `<p class="lead">You do not own a horse yet. Your first one comes with a brush and some feed.</p><button class="btn main" data-tab="buy">Look at the horses</button>`;
    return `<p class="lead">${n} of ${C.maxHorses} stalls used. The chosen horse comes when you whistle with H. Ride, brush and feed it to grow your bond.</p>${ridesPage('horse')}`;
  },
  buy() {
    const kinds = [...new Set(C.horses.map(h => h.kind))].sort();
    return `<div class="tools"><input id="find" class="grow" placeholder="Search breed or coat" value="${esc(find)}" maxlength="30">
      <button class="btn" data-do="sort" title="Click to change the order">${SORTS[sort]}</button></div>
      <div class="cats" style="margin-top:0">${['', ...kinds].map(k => `<button class="${k === kind ? 'on' : ''}" data-do="kind" data-k="${esc(k)}">${esc(k || 'All')}</button>`).join('')}</div>
      <div id="breeds">${breeds()}</div>`;
  },
  tack() {
    const horses = rides('horse');
    if (!horses.length) return '<p class="lead">Tack goes on a horse, and you do not own one yet.</p><button class="btn main" data-tab="buy">Look at the horses</button>';
    const r = ride(tackHorse) || first('horse'); tackHorse = r.id;
    const gear = gearOf(r), own = new Set(S.tack), t = C.tack.find(x => x.key === cat);
    return `${horses.length > 1 ? `<div class="cats" style="margin-top:0"><span class="lead" style="margin:.45rem .4rem 0 0">For</span>${horses.map(h => `<button class="${h.id === r.id ? 'on' : ''}" data-do="tackhorse" data-id="${h.id}">${esc(h.name)}</button>`).join('')}</div>` : ''}
      <div class="cats">${C.tack.map(x => `<button class="${x.key === cat ? 'on ' : ''}${gear[x.key] ? 'worn' : ''}" data-do="cat" data-cat="${esc(x.key)}">${esc(x.label)}</button>`).join('')}</div>
      <p class="lead">Click anything to see it on ${esc(r.name)}. You pay once, then you can use it on all your horses.</p>
      ${gear[cat] ? `<div class="row" style="margin-bottom:.8rem"><button class="btn" data-do="strip">Take off ${esc(t.label.toLowerCase())}</button></div>` : ''}
      ${list(t.items).map(([name, price, hashes], i) => {
        hashes = list(hashes);
        const worn = hashes.indexOf(gear[cat]), n = styleAt[cat + i] ?? Math.max(0, worn), h = hashes[n], on = tried === h, has = own.has(h);
        return `<div class="item pick ${on ? 'on' : ''}" data-do="try" data-i="${i}" data-n="${n}"><div class="row"><h2 class="grow" style="font-size:1.35rem">${esc(name)}</h2>
          ${gear[cat] === h ? '<span class="chip good">On the horse</span>' : has ? '<span class="chip on">Yours</span>' : `<span class="price">${cash(price)}</span>`}</div>
          <div class="styles">${hashes.length > 1 ? `<button class="arrow" data-do="style" data-i="${i}" data-n="${(n + hashes.length - 1) % hashes.length}" aria-label="Previous style">&#8249;</button><span>Style ${n + 1} of ${hashes.length}</span><button class="arrow" data-do="style" data-i="${i}" data-n="${(n + 1) % hashes.length}" aria-label="Next style">&#8250;</button>` : ''}
          <div class="grow"></div>${gear[cat] === h ? '' : `<button class="btn ${on ? 'main' : ''}" data-do="fit" data-h="${h}" ${!has && S.money < price ? 'disabled' : ''}>${has ? 'Put on' : 'Buy and put on'}</button>`}</div></div>`;
      }).join('')}`;
  },
  supplies() {
    return `<p class="lead">Press B to brush your horse or R to feed it: while looking at it, or from the saddle when you stand still.</p>` + list(C.supplies).map(s => `<div class="item"><div class="row"><div class="grow"><h2 style="font-size:1.35rem">${esc(s.label)}</h2><div class="sub">${esc(s.note)}</div></div>
      <span class="price">${cash(s.price)}</span>${(s.item === 'horsebrush' ? [1] : [1, 5]).map(n => `<button class="btn ${n === 1 ? 'main' : ''}" data-do="supply" data-item="${esc(s.item)}" data-n="${n}" ${S.money < s.price * n ? 'disabled' : ''}>Buy ${n}</button>`).join('')}</div></div>`).join('');
  },
  wagons() {
    const n = rides('wagon').length;
    return `<p class="lead">${n} of ${C.maxWagons} places used. Send for your wagon with J, open it with U.</p>${ridesPage('wagon')}
      <h2 style="margin:1.4rem 0 .8rem">For sale</h2>${C.wagons.map(w => `<div class="item pick ${wagon === w.model ? 'on' : ''}" data-do="wagon" data-m="${esc(w.model)}"><div class="row"><div class="grow"><h2 style="font-size:1.35rem">${esc(w.name)}</h2><div class="sub">Carries ${w.cargo} items</div></div>
      <span class="price">${cash(w.price)}</span>${wagon === w.model ? `<button class="btn main" data-do="buywagon">Buy</button>` : ''}</div></div>`).join('')}`;
  },
  offers() {
    return (S.offers.length ? '<p class="lead">Click an offer to have a look.</p>' : '<p class="lead">Nobody is offering you anything right now. To sell to a player, both of you stand at the stable: pick your horse or wagon and choose "Offer to a player".</p>') +
      S.offers.map(r => `<div class="item pick" data-do="seeoffer" data-id="${r.id}"><div class="row"><h2 class="grow">${esc(r.name)}</h2><span class="price">${r.price ? cash(r.price) : 'Free'}</span></div>
        <div class="sub">${esc(r.breed)}${r.coat ? ', ' + esc(r.coat) : ''} &middot; from ${esc(r.from)}</div>${r.kind === 'horse' ? bond(r) : ''}
        <div class="row" style="margin-top:1rem"><button class="btn main" data-do="accept" data-id="${r.id}" data-p="${r.price}" ${S.money < r.price ? 'disabled' : ''}>Accept</button><button class="btn" data-do="decline" data-id="${r.id}">Turn down</button></div></div>`).join('') +
      (S.sent.length ? `<h2 style="margin:1.4rem 0 .8rem">Your offers</h2>` + S.sent.map(o => `<div class="item"><div class="row"><div class="grow"><b>${esc((ride(o.id) || {}).name)}</b> to ${esc(o.to)} for ${cash(o.price)}</div><button class="btn" data-do="withdraw" data-id="${o.id}">Take back</button></div></div>`).join('') : '');
  },
};
function breeds() {
  const by = new Map(), q = find.trim().toLowerCase();
  for (const h of C.horses) {
    if (kind && h.kind !== kind) continue;
    if (q && !(h.breed + ' ' + h.coat).toLowerCase().includes(q)) continue;
    if (!by.has(h.breed)) by.set(h.breed, []);
    by.get(h.breed).push(h);
  }
  const low = l => Math.min(...l.map(h => h.price));
  const all = [...by.entries()].sort((a, b) => sort === 'name' ? a[0].localeCompare(b[0]) : (low(a[1]) - low(b[1])) * (sort === 'high' ? -1 : 1) || a[0].localeCompare(b[0]));
  if (!all.length) return '<p class="lead">No horse here matches that. Other stables sell other breeds.</p>';
  return all.map(([name, l]) => {
    const on = breed === name, c = on && l.find(h => h.model === coat);
    return `<div class="item pick ${on ? 'on' : ''}" data-do="breed" data-b="${esc(name)}"><div class="row"><h2 class="grow">${esc(name)}</h2><span class="chip">${esc(l[0].kind)}</span><span class="price">${on && c ? cash(c.price) : 'from ' + cash(low(l))}</span></div>
      <div class="sub">${esc(l[0].note)}</div>
      ${on ? `<div class="coats">${l.map(h => `<button class="coat ${h.model === coat ? 'on' : ''}" data-do="coat" data-m="${esc(h.model)}">${esc(h.coat)}${h.rare ? '<em>rare</em>' : ''}</button>`).join('')}</div>
      ${c ? `<div class="row" style="margin-top:1rem"><div class="grow"></div><button class="btn main" data-do="buyhorse">Buy this horse</button></div>` : ''}` : ''}</div>`;
  }).join('');
}

function preview() {                              // put what the page is about in the stable
  if (tab === 'mine') { const r = ride(sel); if (r) { showRide(r); return info(r.name, `${r.breed}. ${C.levels[r.level - 1].perk}.`); } }
  if (tab === 'tack') { const r = ride(tackHorse); if (r) { showRide(r); return info(r.name, r.breed); } }
  if (tab === 'buy' || tab === 'mine' || tab === 'supplies' || tab === 'tack') {
    const h = C.horses.find(x => x.model === coat) || (first('horse') ? null : C.horses[0]);
    if (tab === 'buy' && h) { show({ kind: 'horse', model: h.model, gender: 'stallion', gear: {}, level: 1 }); return info(h.breed, `${h.coat}. ${h.note}`); }
    const r = first('horse'); if (r) { showRide(r); return info(r.name, r.breed); }
    return info();
  }
  if (tab === 'wagons') {
    const w = C.wagons.find(x => x.model === wagon), r = ride(sel);
    if (w) { show({ kind: 'wagon', model: w.model }); return info(w.name, `Carries ${w.cargo} items.`); }
    if (r && r.kind === 'wagon') { showRide(r); return info(r.name, r.breed); }
    if (C.wagons[0]) { wagon = C.wagons[0].model; draw(); }
    return;
  }
  info();
}
function draw() {
  $('money').textContent = cash(S.money);
  $('tabs').innerHTML = TABS.map(([k, n]) => `<button class="${k === tab ? 'on' : ''}" data-tab="${k}">${n}${k === 'offers' && S.offers.length ? `<i>${S.offers.length}</i>` : ''}</button>`).join('');
  const at = $('page').scrollTop;
  $('page').innerHTML = page[tab]();
  $('page').scrollTop = at;
  preview();
}
function go(t) { tab = t; tried = null; styleAt = {}; $('page').scrollTop = 0; draw(); }

// ---- dialogs ------------------------------------------------------------------
function dialog(d) { dlg = d; $('shade').classList.toggle('hide', !d); if (d) { d.draw(); const i = $('dialog').querySelector('input'); if (i) i.focus(); } }
function confirmBox(title, text, yes, run, bad) {
  dialog({ draw() { $('dialog').innerHTML = `<h2>${esc(title)}</h2><p class="lead">${esc(text)}</p><div class="end"><button class="btn" data-do="no">Cancel</button><button class="btn ${bad ? 'bad' : 'main'}" data-do="yes">${esc(yes)}</button></div>`; }, yes: run });
}
function askName(title, value, yes, run) {
  dialog({ draw() { $('dialog').innerHTML = `<h2>${esc(title)}</h2><label>Name</label><input id="name" maxlength="24" value="${esc(value)}"><div class="end"><button class="btn" data-do="no">Cancel</button><button class="btn main" data-do="yes">${esc(yes)}</button></div>`; $('name').select(); },
    yes() { run($('name').value.trim()); } });
}
// what is left to pay, or comes back: the same sum the server makes
const due = (price, t) => t <= price ? price - t : -Math.floor((t - price) * C.cashRate);
function buyBox(k, e, trade) {
  const d = { name: '', gender: 'stallion', trade: trade || null, msg: '', mine: rides(k), full: rides(k).length >= (k === 'horse' ? C.maxHorses : C.maxWagons) };
  if (d.full && !d.trade) d.msg = 'You have no room left: trade one in.';
  d.draw = () => {
    const old = d.mine.find(r => r.id === d.trade), total = due(e.price, old ? old.trade : 0);
    const stop = total > S.money || (d.full && !old);
    $('dialog').innerHTML = `<h2>${esc(k === 'horse' ? `${e.breed}, ${e.coat}` : e.name)}</h2>
      <label>What will you call it?</label><input id="name" maxlength="24" value="${esc(d.name)}" placeholder="Name">
      ${k === 'horse' ? `<label>Mare or stallion?</label><div class="two">${['mare', 'stallion'].map(g => `<button class="opt ${d.gender === g ? 'on' : ''}" data-do="gender" data-g="${g}">${g === 'mare' ? 'Mare' : 'Stallion'}</button>`).join('')}</div>` : ''}
      ${d.mine.length ? `<label>Trade one in?</label><div class="opts"><button class="opt ${old ? '' : 'on'}" data-do="trade" data-id="">No, keep ${d.mine.length > 1 ? 'them all' : 'it'}</button>${d.mine.map(r => `<button class="opt ${d.trade === r.id ? 'on' : ''}" data-do="trade" data-id="${r.id}"><span>${esc(r.name)} (${esc(r.breed)}${r.kind === 'horse' ? `, bond ${r.level}` : ''})</span><b>${cash(r.trade)}</b></button>`).join('')}</div>` : ''}
      <div class="sum"><div><span>Price</span><span>${cash(e.price)}</span></div>${old ? `<div><span>${esc(old.name)} traded in</span><span>-${cash(old.trade)}</span></div>` : ''}
        <div class="total"><span>${total < 0 ? 'You get back' : 'You pay'}</span><span>${cash(Math.abs(total))}</span></div></div>
      <div class="warn">${esc(total > S.money ? `You have ${cash(S.money)}.` : stop || d.msg && !old ? d.msg : old ? `${old.name} will be gone for good. Its tack stays yours.` : '')}</div>
      <div class="end"><button class="btn" data-do="no">Cancel</button><button class="btn main" data-do="yes" ${stop ? 'disabled' : ''}>${old ? 'Trade' : 'Buy'}</button></div>`;
  };
  d.yes = async () => {
    d.name = $('name').value.trim();
    if (d.name.length < 2) { toast('Please give it a name of at least 2 letters.', 'bad'); return $('name').focus(); }
    const r = await ask('buy', { kind: k, model: e.model, name: d.name, gender: d.gender, trade: d.trade || undefined });
    if (r.ok) { dialog(null); sel = r.id; wagon = null; if (k === 'horse') go('mine'); else draw(); } else if (r.state) d.mine = rides(k);
  };
  dialog(d);
}
function offerBox(r) {
  if (!S.near.length) return toast('Nobody is near enough. Both of you have to be at the stable.', 'bad');
  const d = { to: S.near[0].id, price: '' };
  d.draw = () => { $('dialog').innerHTML = `<h2>Offer ${esc(r.name)}</h2><p class="lead">They have 10 minutes to accept. You get the money when they do.</p><label>To whom?</label><div class="opts">${S.near.map(p => `<button class="opt ${p.id === d.to ? 'on' : ''}" data-do="to" data-id="${p.id}">${esc(p.name)}</button>`).join('')}</div>
    <label>Price in whole dollars (0 gives it away)</label><input id="ask" inputmode="numeric" maxlength="4" value="${esc(d.price)}" placeholder="${r.trade}"><div class="end"><button class="btn" data-do="no">Cancel</button><button class="btn main" data-do="yes">Offer</button></div>`; };
  d.yes = async () => {
    d.price = $('ask').value.trim();
    if (!/^\d+$/.test(d.price)) return toast('Please fill in a price in whole dollars.', 'bad');
    const a = await ask('offer', { id: r.id, to: d.to, price: Number(d.price) });
    if (a.ok) { dialog(null); draw(); }
  };
  dialog(d);
}

// ---- clicks -------------------------------------------------------------------
const then = async p => { const r = await p; if (S) draw(); return r; };
const act = {
  no() { dialog(null); }, yes() { if (!busy) dlg.yes(); },
  gender(d) { dlg.name = $('name').value; dlg.gender = d.g; dlg.draw(); },
  trade(d) { dlg.name = $('name').value; dlg.trade = d.id ? Number(d.id) : null; dlg.draw(); },
  to(d) { dlg.price = $('ask').value; dlg.to = Number(d.id); dlg.draw(); },
  pick(d) { sel = Number(d.id); wagon = null; draw(); },
  levels() { showLevels = !showLevels; draw(); },
  async bring(d) { const r = ride(Number(d.id)); const a = await ask('', { id: r.id, kind: r.kind }, 'bring'); if (!a.ok) draw(); },
  active(d) { then(ask('active', { id: Number(d.id) })); },
  vet(d) { then(ask('vet', { id: Number(d.id) })); },
  withdraw(d) { then(ask('withdraw', { id: Number(d.id) })); },
  gotack(d) { tackHorse = Number(d.id); go('tack'); },
  rename(d) { const r = ride(Number(d.id)); askName('Rename ' + r.name, r.name, 'Save', async n => { const a = await ask('rename', { id: r.id, name: n }); if (a.ok) { dialog(null); draw(); } }); },
  tradein(d) {
    const r = ride(Number(d.id));
    tradeFor = r.id; go(r.kind === 'horse' ? 'buy' : 'wagons');
    toast(`${esc(r.name)} is worth ${cash(r.trade)} in trade. Pick a new ${r.kind}.`);
  },
  offer(d) { offerBox(ride(Number(d.id))); },
  sell(d) {
    const r = ride(Number(d.id));
    confirmBox(`Sell ${r.name}?`, `You get ${cash(r.cash)} in cash and ${r.name} is gone for good. As a trade-in it is worth ${cash(r.trade)}.${r.kind === 'horse' ? ' Its tack stays yours.' : ''}`, 'Sell', async () => { await ask('sell', { id: r.id }); dialog(null); draw(); }, true);
  },
  breed(d) { if (breed === d.b) return; breed = d.b; const l = C.horses.filter(h => h.breed === breed); coat = (l.find(h => !h.rare) || l[0]).model; draw(); },
  coat(d) { coat = d.m; draw(); },
  sort() { const k = Object.keys(SORTS); sort = k[(k.indexOf(sort) + 1) % k.length]; draw(); },
  kind(d) { kind = d.k; draw(); },
  tackhorse(d) { tried = null; tackHorse = Number(d.id); styleAt = {}; draw(); },
  buyhorse() { buyBox('horse', C.horses.find(h => h.model === coat), traded('horse')); },
  wagon(d) { wagon = d.m; draw(); },
  buywagon() { buyBox('wagon', C.wagons.find(w => w.model === wagon), traded('wagon')); },
  cat(d) { untry(); cat = d.cat; styleAt = {}; $('page').scrollTop = 0; draw(); },
  try(d) { tryOn(Number(d.i), Number(d.n)); },
  style(d) { tryOn(Number(d.i), Number(d.n)); },
  async fit(d) { const h = Number(d.h); const a = await ask('fit', { id: tackHorse, hash: h }); if (a.ok) { tried = null; settle(); } draw(); },
  async strip() { const a = await ask('strip', { id: tackHorse, cat }); if (a.ok) { tried = null; settle(); } draw(); },
  supply(d) { then(ask('supply', { item: d.item, count: Number(d.n) })); },
  seeoffer(d) { const r = S.offers.find(o => o.id === Number(d.id)); if (r) { showRide(r); info(r.name, `${r.breed}, offered by ${r.from}`); } },
  accept(d) {
    const r = S.offers.find(o => o.id === Number(d.id));
    if (r) confirmBox(`Take ${r.name}?`, `${r.from} asks ${r.price ? cash(r.price) : 'nothing'}.`, 'Accept', async () => { await ask('accept', { id: r.id, price: r.price }); dialog(null); draw(); });
  },
  decline(d) { then(ask('decline', { id: Number(d.id) })); },
};
let tradeFor = null;
const traded = k => { const r = ride(tradeFor); return r && r.kind === k ? r.id : null; };
function tryOn(i, n) {
  const t = C.tack.find(x => x.key === cat), h = list(list(t.items)[i][2])[n];
  styleAt[cat + i] = n; tried = h;
  post('try', { cat, hash: h });
  draw();
}
function untry() {                                // put back what the horse really wears
  if (!tried) return;
  const r = ride(tackHorse);
  tried = null;
  if (r) post('try', { cat, hash: gearOf(r)[cat] });
}
function settle() {                               // the horse on show now wears what it owns: no need to load it again
  const r = ride(tackHorse);
  if (!r) return;
  const g = gearOf(r);
  post('try', { cat, hash: g[cat] });
  lastShown = JSON.stringify({ kind: 'horse', model: r.model, gender: r.gender, gear: g, level: r.level });
}

document.addEventListener('click', e => {
  if (!S) return;
  if (e.target.closest('#close')) return post('close');
  const b = e.target.closest('[data-tab],[data-do]');
  if (!b || b.disabled) return;
  if (b.dataset.tab) { if (tab === 'tack') untry(); if (tab === 'buy' || tab === 'wagons') tradeFor = null; return go(b.dataset.tab); }
  act[b.dataset.do](b.dataset);
});
document.addEventListener('input', e => { if (e.target.id === 'find') { find = e.target.value; $('breeds').innerHTML = breeds(); } });
document.addEventListener('keydown', e => {
  if (!S) return;
  if (e.key === 'Escape') { if (dlg) dialog(null); else post('close'); }
  if (e.key === 'Enter' && dlg && e.target.tagName === 'INPUT') { const y = $('dialog').querySelector('[data-do=yes]'); if (y && !y.disabled) act.yes(); }
});
let drag = null, turned = 0, raised = 0;
$('turn').addEventListener('mousedown', e => { drag = [e.clientX, e.clientY]; });
window.addEventListener('mouseup', () => { drag = null; });
window.addEventListener('keydown', e => { if (e.key === 'Escape' && !$('pick').classList.contains('hide')) post('pickWagon', {}); });
window.addEventListener('mousemove', e => {
  if (drag === null) return;
  turned += (e.clientX - drag[0]) * .35; raised += (e.clientY - drag[1]) * .004; drag = [e.clientX, e.clientY];
});
setInterval(() => { if (turned || raised) { post('turn', { by: turned, up: raised }); turned = raised = 0; } }, 33);
$('turn').addEventListener('wheel', e => post('zoom', { by: Math.sign(e.deltaY) }));

// ---- from the game ------------------------------------------------------------
let cardTimer;
window.addEventListener('message', ({ data: m }) => {
  if (m.action === 'pickWagon') {
    const p = $('pick');
    if (!m.list) { p.classList.add('hide'); p.innerHTML = ''; return; }
    p.innerHTML = `<h2 class="serif">Which wagon?</h2>` + m.list.map(w => `<button class="w" data-id="${w.id}"><b>${esc(w.name)}</b>${w.active ? ' &middot; last used' : ''}<small>${esc(w.kind)}</small></button>`).join('') + `<div class="foot">Esc to cancel</div>`;
    p.querySelectorAll('button.w').forEach(b => b.onclick = () => post('pickWagon', { id: Number(b.dataset.id) }));
    p.classList.remove('hide');
    return;
  }
  if (m.action === 'hint') $('hint').classList.toggle('hide', !m.show);
  else if (m.action === 'open') {
    C = m.catalog; for (const k of ['horses', 'wagons', 'tack', 'levels', 'supplies']) C[k] = list(C[k]);
    take(m.state);
    tab = S.offers.length ? 'offers' : rides('horse').length ? 'mine' : 'buy';
    sel = wagon = coat = breed = tackHorse = tried = tradeFor = statsFor = null; find = kind = lastShown = ''; styleAt = {}; showLevels = false;
    $('card').classList.add('hide');
    $('stable').textContent = m.stable;
    $('shop').classList.remove('hide');
    dialog(null);
    $('page').scrollTop = 0;
    if (tab === 'buy') act.breed({ b: C.horses.reduce((a, h) => h.price < a.price && h.kind === 'Riding' ? h : a, C.horses.find(h => h.kind === 'Riding') || C.horses[0]).breed }); else draw();
  } else if (m.action === 'close') { $('shop').classList.add('hide'); dialog(null); C = S = null; lastShown = ''; } else if (m.action === 'state' && S) { take(m.state); draw(); }
  else if (m.action === 'stats' && S) { statsFor = m; preview(); }
  else if (m.action === 'bond') {
    if (m.up) toast(`<h3 class="serif">Bond ${m.level} with ${esc(m.name)}: ${esc(m.title)}</h3>${esc(m.perk)}`, 'up', 7000);
    else toast(`${esc(m.name)} trusts you a little more (+${m.xp})`, 'small', 2600);
  } else if (m.action === 'card') {
    const h = m.horse, pct = h.need ? Math.round(100 * h.into / h.need) : 100;
    $('card').innerHTML = `<h2>${esc(h.name)}</h2><div class="sub">${esc(h.breed)}${h.coat ? ', ' + esc(h.coat) : ''} &middot; ${sexOf(h)}</div>
      <div class="bond"><div class="top"><b>Bond ${h.level}: ${esc(h.title)}</b><span>${h.need ? `${h.into} / ${h.need}` : ''}</span></div><div class="bar"><i style="width:${pct}%"></i></div></div>
      <div style="margin-top:1rem">${[['Health', h.health], ['Stamina', h.stamina]].map(([n, v]) => `<div class="stat"><span>${n}</span><div class="bar"><i style="width:${Math.max(0, Math.min(100, v))}%"></i></div></div>`).join('')}</div>
      <div class="next">${h.rest > 0 ? 'Hurt, and resting at the stable. ' : ''}${h.next ? `At bond ${h.next.level}: ${esc(h.next.perk)}.` : 'You two could not be closer.'}</div>`;
    $('card').classList.remove('hide');
    clearTimeout(cardTimer); cardTimer = setTimeout(() => $('card').classList.add('hide'), 8000);
  }
});

'use strict';
const $ = (id) => document.getElementById(id);
const post = (name, data) => fetch(`https://${window.GetParentResourceName ? GetParentResourceName() : 'sb_posse'}/${name}`, { method: 'POST', body: JSON.stringify(data || {}) }).catch(() => {});
let S = null, tab = 'players', chat = 'pc', menuFor = null, renaming = false, last = '';

function el(tag, cls, text, kids) {                       // names come from players: text only, never HTML
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined && text !== null) e.textContent = text;
  for (const k of kids || []) if (k) e.appendChild(k);
  return e;
}
const arr = (v) => Array.isArray(v) ? v : Object.values(v || {});
const act = (what, cid, text) => { hideMenu(); post('act', { what, cid, text }); };
const button = (label, cls, fn) => { const b = el('button', cls, label); b.onclick = (e) => { e.stopPropagation(); fn(); }; return b; };

// what a right-click offers
function choices(p, where) {
  const o = [], lead = S.posse && S.posse.leader === S.me;
  if (p.cid === S.me) return o;
  if (p.rel === 'friend' || !S.friendsOnly) {
    if (p.online && !p.posse && S.mayInvite) o.push([S.posse ? 'Ask to join the posse' : 'Start a posse together', 'invite']);
  }
  if (where === 'posse' && lead) { if (p.online) o.push(['Make leader', 'lead']); o.push(['Send away from the posse', 'kick', 1]); }
  if (p.rel === 'got') o.push(['Accept friend request', 'accept'], ['Turn down', 'decline', 1]);
  else if (p.rel === 'sent') o.push(['Take back friend request', 'cancel', 1]);
  else if (p.rel === 'friend') o.push(['Remove friend', 'unfriend', 1]);
  else if (p.online) o.push(['Send friend request', 'request']);
  return o;
}
function hideMenu() { menuFor = null; $('menu').classList.add('hidden'); document.querySelectorAll('.row.sel').forEach((r) => r.classList.remove('sel')); }
function showMenu(e, p, where) {
  e.preventDefault(); e.stopPropagation(); hideMenu();
  if (p.cid === S.me) return;
  menuFor = p.cid;
  e.currentTarget.classList.add('sel');
  const m = $('menu'), o = choices(p, where);
  m.replaceChildren(el('p', '', p.name), ...o.map(([l, w, bad]) => button(l, bad ? 'bad' : '', () => act(w, p.cid))));
  if (p.rel === 'friend' && p.posse && !p.mine) m.appendChild(el('span', '', 'Already rides with a posse'));
  else if (p.rel === 'friend' && !p.online) m.appendChild(el('span', '', 'Not in the territory right now'));
  else if (!o.length) m.appendChild(el('span', '', 'Nothing to do here'));
  m.classList.remove('hidden');
  m.style.left = Math.min(e.clientX, innerWidth - m.offsetWidth - 8) + 'px';
  m.style.top = Math.min(e.clientY, innerHeight - m.offsetHeight - 8) + 'px';
}
function row(p, where, extra) {
  const r = el('div', `row${p.online ? '' : ' off'}${p.cid === S.me ? ' me' : ''}${menuFor === p.cid ? ' sel' : ''}`, null, [el('i', `dot${p.online ? ' on' : ''}`), el('b', '', p.name)].concat(extra || []));
  r.oncontextmenu = r.onclick = (e) => showMenu(e, p, where);
  return r;
}
const tag = (t, cls) => el('span', `tag ${cls || ''}`, t);

const views = {
  players(match) {
    const l = arr(S.players).filter(match).map((p) => row({ ...p, online: true }, 'players', [p.mine ? tag('Your posse', 'lead') : p.posse ? tag('In a posse') : null,
      p.rel === 'friend' ? tag('Friend', 'good') : p.rel === 'sent' ? tag('Asked') : p.rel === 'got' ? tag('Wants to be friends', 'good') : null, el('small', '', `ID ${p.id}`)]));
    return l.length ? l : [el('p', 'empty', arr(S.players).length ? 'Nobody by that name is here.' : 'Nobody else is in the territory right now.')];
  },
  friends(match) {
    const o = [], got = arr(S.requests).filter(match), fr = arr(S.friends).filter(match);
    if (got.length) o.push(el('h2', '', 'Friend requests'), ...got.map((p) => row(p, 'friends', [button('Accept', '', () => act('accept', p.cid)), button('Turn down', 'bad', () => act('decline', p.cid))])));
    if (fr.length) o.push(el('h2', '', 'Friends'), ...fr.map((p) => row(p, 'friends', [p.mine ? tag('Your posse', 'lead') : p.posse ? tag('In a posse') : null, el('small', '', p.online ? 'Here' : 'Away')])));
    return o.length ? o : [el('p', 'empty', 'No friends yet. Right-click someone in the Players list and send them a friend request.')];
  },
  posse() {
    const o = arr(S.invites).map((i) => { const r = el('div', 'row me', null, [el('b', '', `${i.name} asks you to ride along`), button('Accept', '', () => act('join', i.cid)), button('Turn down', 'bad', () => act('refuse', i.cid))]); return r; });
    if (o.length) o.unshift(el('h2', '', 'Invites'));
    const P = S.posse;
    if (!P) return o.concat(el('p', 'empty', 'You ride alone. Right-click a friend in the Friends list and choose "Start a posse together".'));
    const lead = P.leader === S.me, rel = (cid) => { const f = arr(S.friends).concat(arr(S.requests), arr(S.players)).find((x) => x.cid === cid); return f && f.rel; };
    o.push(el('h2', '', `${P.name}  (${arr(P.members).length} of ${S.max})`));
    for (const m of arr(P.members)) o.push(row({ ...m, posse: true, mine: true, rel: rel(m.cid) }, 'posse', [m.leader ? tag('Leader', 'lead') : null, m.cid === S.me ? tag('You') : null, el('small', '', m.online ? 'Here' : 'Away')]));
    if (renaming && lead) {
      const i = el('input'); i.maxLength = 32; i.value = P.name; i.id = 'newname';
      const save = () => { renaming = false; act('rename', null, i.value); };
      i.onkeydown = (e) => { if (e.key === 'Enter') save(); };
      o.push(el('div', 'acts name', null, [i, button('Save', '', save)]));
    }
    o.push(el('div', 'acts', null, [lead ? button('Rename', '', () => { renaming = !renaming; draw(); const i = $('newname'); if (i) i.select(); }) : null, button('Leave the posse', 'bad', () => act('leave')), lead ? button('Break up the posse', 'bad', () => act('disband')) : null]));
    o.push(el('p', 'empty', `Talk to your posse only: /${chat} your message`));
    return o;
  },
};
function draw() {
  if (!S) return;
  const n = { players: 0, friends: arr(S.requests).length, posse: arr(S.invites).length };
  $('tabs').replaceChildren(...[['players', `Players (${arr(S.players).length + 1})`], ['friends', 'Friends'], ['posse', 'My Posse']].map(([k, l]) => {
    const b = button(l, tab === k ? 'on' : '', () => { tab = k; renaming = false; hideMenu(); $('find').value = ''; draw(); });
    if (n[k]) b.appendChild(el('i', '', n[k]));
    return b;
  }));
  $('find').classList.toggle('hidden', tab === 'posse');
  $('tip').textContent = tab === 'posse' && !S.posse ? '' : 'Right-click a name to choose what to do';
  const q = $('find').value.trim().toLowerCase(), top = $('list').scrollTop;
  $('list').replaceChildren(...views[tab]((p) => !q || p.name.toLowerCase().includes(q)));
  $('list').scrollTop = top;
}
$('find').oninput = draw;
document.addEventListener('click', hideMenu);
document.addEventListener('contextmenu', (e) => { e.preventDefault(); hideMenu(); });
document.addEventListener('keydown', (e) => { if (e.key === 'Escape') { if (menuFor) hideMenu(); else post('close'); } });
window.addEventListener('message', ({ data }) => {
  if (data.action === 'open') { S = null; tab = 'players'; chat = data.chat; renaming = false; hideMenu(); $('find').value = ''; $('tabs').replaceChildren(); $('list').replaceChildren(el('p', 'empty', 'Asking around...')); $('win').classList.remove('hidden'); }
  else if (data.action === 'close') { hideMenu(); $('win').classList.add('hidden'); }
  else if (data.action === 'state') {
    const first = !S, now = JSON.stringify(data.state);
    if (!first && now === last) return;                    // nothing new: do not redraw under the mouse
    last = now; S = data.state;
    if (first) tab = arr(S.invites).length || S.posse ? 'posse' : arr(S.requests).length ? 'friends' : 'players';
    if (!(renaming && document.activeElement && document.activeElement.id === 'newname')) draw();     // not while typing a name
  }
});

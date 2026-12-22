const board = document.getElementById('board');
const list = document.getElementById('posters');
const res = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'sb_bounties';
const post = (name, data) => fetch(`https://${res}/${name}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) }).catch(() => {});
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

window.addEventListener('message', e => {
  const d = e.data || {};
  if (d.action === 'open') {
    document.getElementById('boardName').textContent = d.board + ' Bounty Board';
    board.classList.toggle('busy', !!d.hasActive);
    document.getElementById('hint').innerHTML = d.hasActive
      ? 'You are already hunting a bounty (/bountycancel to give it up) &nbsp;&middot;&nbsp; ESC to leave'
      : 'Click a poster to take the bounty &nbsp;&middot;&nbsp; ESC to leave';
    list.innerHTML = '';
    if (!d.posters || !d.posters.length) {
      list.innerHTML = '<div class="empty">No bounties posted. Check back later.</div>';
    }
    (d.posters || []).forEach(p => {
      const el = document.createElement('div');
      el.className = 'poster';
      el.innerHTML = `<div class="pin"></div>
        <div class="wanted">WANTED</div>
        <div class="doa">Dead or Alive</div>
        <div class="sketch"></div>
        <div class="name">${esc(p.name)}</div>
        <div class="crime">for ${esc(p.crime)}</div>
        <div class="reward">Reward</div>
        <div class="amount">$${Number(p.reward)}</div>
        <div class="dead">($${Number(p.deadReward)} if dead)</div>
        <div class="gang">${p.gang > 0 ? 'Rides with ' + Number(p.gang) + ' men' : 'Travels alone'}</div>
        <div class="tier">${esc(p.tier)}</div>`;
      el.onclick = () => { if (!d.hasActive) post('accept', { id: p.id }); };
      list.appendChild(el);
    });
    board.classList.remove('hidden');
  } else if (d.action === 'close') {
    board.classList.add('hidden');
  }
});

document.addEventListener('keydown', e => { if (e.key === 'Escape' || e.key === 'Backspace') post('close'); });

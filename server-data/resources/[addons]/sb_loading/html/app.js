(() => {
  const S = window.SERVER, $ = id => document.getElementById(id);
  $('top').textContent = S.nameTop; $('bottom').textContent = S.nameBottom;
  $('tagline').textContent = S.tagline; $('discord').textContent = S.discord;

  // ---- photographs: cross-fade with a slow camera push ----
  const hold = S.secondsPerPicture * 1000, fade = 2600;
  let shot = -1, current = null;
  const ready = p => new Promise(done => { const i = new Image(); i.onload = () => done(true); i.onerror = () => done(false); i.src = p.file; });
  const next = async (tries = 0) => {
    shot = (shot + 1) % S.pictures.length;
    const p = S.pictures[shot];
    if (!await ready(p)) { if (tries < S.pictures.length) next(tries + 1); return; }
    const el = document.createElement('div');
    el.style.backgroundImage = `url("${p.file}")`;
    el.style.backgroundPosition = el.style.transformOrigin = `${p.x}% ${p.y}%`;
    el.style.animation = `${p.zoom === 'out' ? 'zout' : 'zin'} ${hold + fade * 2}ms linear forwards`;
    $('reel').append(el);
    el.offsetWidth; // start the fade from 0
    el.classList.add('on');
    const old = current; current = el;
    if (old) setTimeout(() => old.remove(), fade + 100); // the new photo is fully opaque on top by then
    const after = S.pictures[(shot + 1) % S.pictures.length];
    ready(after);
    setTimeout(next, hold);
  };
  next();

  // ---- dust motes in the light ----
  const dc = $('dust'), d = dc.getContext('2d'); let W, H;
  const size = () => { W = dc.width = innerWidth; H = dc.height = innerHeight; };
  size(); addEventListener('resize', size);
  const motes = Array.from({ length: 70 }, () => ({ x: Math.random(), y: Math.random(), z: .25 + Math.random() ** 3 * 1.6, p: Math.random() * 6.28 }));
  // ---- film grain: one fine tile, jumped around every few frames ----
  const tile = document.createElement('canvas'); tile.width = tile.height = 512;
  const g = tile.getContext('2d'), f = g.createImageData(512, 512);
  for (let i = 0; i < f.data.length; i += 4) { f.data[i] = f.data[i + 1] = f.data[i + 2] = Math.random() * 255; f.data[i + 3] = 255; }
  g.putImageData(f, 0, 0); $('grain').style.backgroundImage = `url(${tile.toDataURL()})`;
  let last = 0, tick = 0;
  const loop = now => {
    requestAnimationFrame(loop);
    if (now - last < 40) return; // 25 pictures a second is plenty and leaves the PC free to load
    const dt = Math.min(.1, (now - last) / 1000); last = now; tick++;
    if (tick % 2) $('grain').style.backgroundPosition = `${Math.random() * 512 | 0}px ${Math.random() * 512 | 0}px`;
    d.clearRect(0, 0, W, H);
    for (const m of motes) {
      m.x += dt * .022 * m.z; m.y += dt * Math.sin(now / 2600 + m.p) * .006;
      if (m.x > 1.03) { m.x = -.03; m.y = Math.random(); }
      d.globalAlpha = (.1 + .16 * (1 + Math.sin(now / 1700 + m.p))) / (1 + m.z * .5);
      d.fillStyle = '#f2d3a0';
      d.beginPath(); d.arc(m.x * W, m.y * H, m.z * H / 640, 0, 6.28); d.fill();
    }
  };
  requestAnimationFrame(loop);

  // ---- tips ----
  let n = Math.floor(Math.random() * S.tips.length);
  $('tip').textContent = S.tips[n];
  setInterval(() => {
    $('tip').style.opacity = 0;
    setTimeout(() => { n = (n + 1) % S.tips.length; $('tip').textContent = S.tips[n]; $('tip').style.opacity = 1; }, 600);
  }, 9000);

  // ---- real progress from the game (never runs backwards) ----
  let best = 0;
  addEventListener('message', e => {
    if (!e.data || e.data.eventName !== 'loadProgress') return;
    best = Math.max(best, Math.min(1, Number(e.data.loadFraction) || 0));
    $('fill').style.width = best * 100 + '%';
    $('pct').textContent = Math.round(best * 100) + '%';
  });

  // ---- music ----
  const au = new Audio(); let song = 0, on = true, failed = 0;
  const label = () => { $('sound').textContent = on && !au.paused ? 'Sound on' : 'Sound off'; };
  const play = () => au.play().then(label, label);
  const load = () => { const s = S.music[song]; $('credit').textContent = s.credit || ''; au.src = s.file; play(); };
  if (!S.music.length) { $('sound').style.display = 'none'; return; }
  au.volume = 0;
  au.onplaying = () => { failed = 0; label(); };
  au.onended = () => { song = (song + 1) % S.music.length; load(); };
  au.onerror = () => { if (++failed < S.music.length) au.onended(); else $('sound').style.display = 'none'; };
  // gentle fade whenever the sound is switched
  setInterval(() => {
    const to = on ? S.volume : 0, v = au.volume + (to - au.volume) * .07;
    au.volume = Math.abs(to - v) < .004 ? to : v;
  }, 50);
  load();
  // if the browser held the music back, the first click or key starts it
  let woke = false;
  const wake = () => { woke = on && au.paused; if (woke) play(); };
  addEventListener('pointerdown', wake); addEventListener('keydown', wake);
  $('sound').onclick = () => {
    if (woke) { woke = false; return; }
    on = !on; if (on && au.paused) play(); else label();
  };
})();

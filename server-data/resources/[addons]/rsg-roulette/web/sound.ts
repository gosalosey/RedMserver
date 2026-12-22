// Small synthesised sounds, no audio files needed.
let ctx: AudioContext | null = null;
let master: GainNode | null = null;
let roll: GainNode | null = null;
let noise: AudioBuffer | null = null;
let muted = false;
try { muted = localStorage.getItem('roulette-muted') === '1'; } catch { /* storage unavailable */ }

const VOLUME = 0.5;

function ac() {
  if (!ctx) {
    ctx = new AudioContext();
    master = ctx.createGain();
    master.gain.value = muted ? 0 : VOLUME;
    master.connect(ctx.destination);
    noise = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
    const d = noise.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
    const src = ctx.createBufferSource();
    src.buffer = noise; src.loop = true;
    const f = ctx.createBiquadFilter();
    f.type = 'bandpass'; f.frequency.value = 620; f.Q.value = 1.1;
    roll = ctx.createGain(); roll.gain.value = 0;
    src.connect(f).connect(roll).connect(master);
    src.start();
  }
  if (ctx.state === 'suspended') void ctx.resume();
  return ctx;
}

function burst(freq: number, q: number, vol: number, len: number, delay = 0) {
  const c = ac(), t = c.currentTime + delay;
  const s = c.createBufferSource(); s.buffer = noise;
  const f = c.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = freq; f.Q.value = q;
  const g = c.createGain();
  g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  s.connect(f).connect(g).connect(master!);
  s.start(t, Math.random() * 0.5, len + 0.02);
}

function tone(freq: number, vol: number, len: number, delay = 0, type: OscillatorType = 'triangle') {
  const c = ac(), t = c.currentTime + delay;
  const o = c.createOscillator(); o.type = type; o.frequency.value = freq;
  const g = c.createGain();
  g.gain.setValueAtTime(0.0001, t); g.gain.linearRampToValueAtTime(vol, t + 0.01);
  g.gain.exponentialRampToValueAtTime(0.0001, t + len);
  o.connect(g).connect(master!); o.start(t); o.stop(t + len + 0.05);
}

export const sound = {
  get muted() { return muted; },
  setMuted(v: boolean) {
    muted = v;
    try { localStorage.setItem('roulette-muted', v ? '1' : '0'); } catch { /* ignore */ }
    if (master) master.gain.value = v ? 0 : VOLUME;
  },
  chip() { burst(3200, 5, 0.9, 0.05); burst(2300, 6, 0.7, 0.06, 0.045); },
  remove() { burst(1700, 5, 0.7, 0.07); },
  tick(s: number) { burst(2600, 9, 0.5 + s * 1.2, 0.04); },
  knock() { burst(1500, 4, 1.4, 0.06); },
  roll(speed: number) {
    if (speed > 0) ac();
    if (roll && ctx) roll.gain.setTargetAtTime(speed * 0.35, ctx.currentTime, 0.08);
  },
  clock() { tone(880, 0.12, 0.08); },
  bell() { tone(1318, 0.22, 0.7); tone(2637, 0.08, 0.5); },
  win(big: boolean) {
    const n = big ? [523, 659, 784, 1047, 1319, 1568] : [523, 659, 784, 1047];
    n.forEach((f, i) => tone(f, 0.24, 0.35, i * 0.1));
    for (let i = 0; i < (big ? 16 : 7); i++) tone(2400 + Math.random() * 1800, 0.07, 0.12, 0.35 + i * 0.07, 'sine');
  },
  lose() { tone(220, 0.16, 0.3); tone(165, 0.16, 0.5, 0.18); },
};

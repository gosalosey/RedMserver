'use strict';
/* A saloon upright made of sine waves, and five old tunes (all long out of copyright).
   Tune: bpm, bar = beats in a left-hand bar, notes = "pitch:beats", chords = one per bar, pick = beats before the first bar. */
const TUNES = [
  { bpm: 168, bar: 4, pick: 1, chords: 'G G G D7 G G D7 G G G G D7 G G D7 G C C G D7 G G D7 G',
    notes: 'G4:.5 A4:.5 ' +
      'B4:1 D5:1 D5:1.5 E5:.5 D5:1 B4:1 G4:1.5 A4:.5 B4:1 B4:1 A4:1 G4:1 A4:3 G4:.5 A4:.5 ' +
      'B4:1 D5:1 D5:1.5 E5:.5 D5:1 B4:1 G4:1.5 A4:.5 B4:1 B4:1 A4:1 A4:1 G4:3 G4:.5 A4:.5 ' +
      'B4:1 D5:1 D5:1.5 E5:.5 D5:1 B4:1 G4:1.5 A4:.5 B4:1 B4:1 A4:1 G4:1 A4:3 G4:.5 A4:.5 ' +
      'B4:1 D5:1 D5:1.5 E5:.5 D5:1 B4:1 G4:1.5 A4:.5 B4:1 B4:1 A4:1 A4:1 G4:4 ' +
      'C5:2 C5:2 E5:1 E5:2 E5:1 D5:1 D5:1 B4:1 G4:1 A4:3 G4:.5 A4:.5 ' +
      'B4:1 D5:1 D5:1.5 E5:.5 D5:1 B4:1 G4:1.5 A4:.5 B4:1 B4:1 A4:1 A4:1 G4:3' },
  { bpm: 190, bar: 4, chords: 'D D A7 A7 D D A7 D D D G D D D A7 D',
    notes: 'A4:1 A4:1 F#4:1 A4:1 B4:1 A4:1 F#4:2 F#4:1 E4:3 F#4:1 E4:3 ' +
      'A4:1 A4:1 F#4:1 A4:1 B4:1 A4:1 F#4:2 E4:1 F#4:1 E4:2 D4:4 ' +
      'D4:1.5 D4:.5 F#4:1 A4:1 D5:4 B4:1.5 B4:.5 D5:1 B4:1 A4:4 ' +
      'A4:1 A4:1 F#4:1 A4:1 B4:1 A4:1 F#4:2 E4:1 F#4:1 E4:2 D4:4' },
  { bpm: 138, bar: 3, pick: 1, chords: 'F F F C7 C7 F C7 F',
    notes: 'F4:.5 F4:.5 F4:1 C4:1 A4:.5 A4:.5 A4:1 F4:1 F4:.5 A4:.5 C5:1.5 C5:.5 Bb4:.5 A4:.5 G4:2 ' +
      'G4:.5 A4:.5 Bb4:1 Bb4:1 A4:.5 G4:.5 A4:1 F4:1 F4:.5 A4:.5 G4:1 C4:1 E4:.5 G4:.5 F4:2' },
  { bpm: 132, bar: 4, pick: 2, chords: 'G D7 G G G G D7 D7 G G7 C C D7 D7 G G',
    notes: 'D4:1 G4:1 B4:2 B4:1 A4:1 B4:1 A4:1 G4:2 G4:4 G4:2 ' +
      'D4:1 G4:1 B4:2 G4:1 B4:1 D5:2 C5:1 B4:1 A4:4 A4:2 ' +
      'D5:1 C5:1 B4:2 B4:1 A4:1 G4:2 A4:1 B4:1 D5:2 C5:2 C5:2 ' +
      'E4:1 E4:1 D4:2 F#4:1 G4:1 A4:2 B4:1 A4:1 G4:4 G4:2' },
  { bpm: 138, bar: 3, pick: 1, roll: 1, chords: '- Am E Am - Am E Am',
    notes: 'E5:.5 D#5:.5 E5:.5 D#5:.5 E5:.5 B4:.5 D5:.5 C5:.5 A4:1.5 C4:.5 E4:.5 A4:.5 B4:1.5 E4:.5 G#4:.5 B4:.5 C5:1.5 E4:.5 ' +
      'E5:.5 D#5:.5 E5:.5 D#5:.5 E5:.5 B4:.5 D5:.5 C5:.5 A4:1.5 C4:.5 E4:.5 A4:.5 B4:1.5 E4:.5 C5:.5 B4:.5 A4:3' },
];
const STEP = { C: 0, D: 2, E: 4, F: 5, G: 7, A: 9, B: 11 };
const midi = s => { const m = /^([A-G])([#b]?)(\d)$/.exec(s); return 12 * (+m[3] + 1) + STEP[m[1]] + (m[2] === '#' ? 1 : m[2] === 'b' ? -1 : 0); };
const chord = c => { const m = /^([A-G])(m?)(7?)$/.exec(c), r = 36 + STEP[m[1]]; return [r, r + 12 + (m[2] ? 3 : 4), r + 19, m[3] ? r + 22 : r + 24]; };
/* [second, midi, loudness, length] for one time through, and how long that takes */
function score(t) {
  const beat = 60 / t.bpm, out = []; let b = 0;
  for (const n of t.notes.split(' ')) { const [p, d] = n.split(':'); out.push([b * beat, midi(p), .9, d * beat]); b += +d; }
  const start = t.pick || 0, bars = t.chords.split(' ');
  bars.forEach((c, i) => {
    if (c === '-') return;
    const [lo, a, e, h] = chord(c), at = start + i * t.bar;
    if (t.roll) [lo + 12, e, h].forEach((m, k) => out.push([(at + k * .5) * beat, m, .5, beat]));
    else for (let k = 0; k < t.bar; k++) {
      if (k === 0 || (t.bar === 4 && k === 2)) out.push([(at + k) * beat, k ? e - 12 : lo, .6, beat]);
      else for (const m of [a, e, h]) out.push([(at + k) * beat, m, .28, beat * .6]);
    }
  });
  return { notes: out.sort((x, y) => x[0] - y[0]), total: Math.max(b, start + bars.length * t.bar) * beat, melody: b };
}
/* one struck pair of strings, a hair out of tune with each other */
function strike(ac, to, when, m, loud, long) {
  const f = 440 * 2 ** ((m - 69) / 12), g = ac.createGain(), ring = Math.max(.35, Math.min(2.2, 260 / f)) + long * .5;
  g.gain.setValueAtTime(0, when);
  g.gain.linearRampToValueAtTime(.16 * loud, when + .004);
  g.gain.exponentialRampToValueAtTime(.05 * loud, when + .16);
  g.gain.exponentialRampToValueAtTime(.0004, when + ring);
  g.connect(to);
  const parts = [[1, 1], [2, .5], [3, .28], [4, .16], [5, .07]].filter(p => p[0] * f < 9000);
  for (const cents of [-5, 5]) for (const [n, v] of parts) {
    const o = ac.createOscillator(), q = ac.createGain();
    o.frequency.value = f * n * (1 + .0004 * n * n); o.detune.value = cents; q.gain.value = v * .5;
    o.connect(q); q.connect(g); o.start(when); o.stop(when + ring + .02);
    o.onended = () => { o.disconnect(); q.disconnect(); };
  }
}
if (typeof module !== 'undefined') module.exports = { TUNES, score };

// Canvas roulette wheel: spinning rotor + scripted ball that always lands on the number the server picked.
export const ORDER = [
  0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
  5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26,
];
const REDS = new Set([1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]);
export const colorOf = (n: number) => (n === 0 ? 'green' : REDS.has(n) ? 'red' : 'black');

const TAU = Math.PI * 2;
const SEG = TAU / 37;
const mod = (a: number, m: number) => ((a % m) + m) % m;
const shortest = (a: number) => mod(a + Math.PI, TAU) - Math.PI;
const FILL: Record<string, string> = { red: '#a3261c', black: '#17120f', green: '#1f6b3a' };
const R_TRACK = 412;
const R_POCKET = 236;
const IDLE = 0.16; // rotor speed, radians per second
const SPIN = 1.15;

export interface WheelHooks {
  onTick?: (strength: number) => void;
  onKnock?: () => void;
  onSpeed?: (speed: number) => void;
  onLand?: (n: number) => void;
}

interface Anim { start: number; dur: number; phiEnd: number; total: number; num: number; pocket: number; hops: number; knocked: boolean }

export class Wheel {
  private ctx: CanvasRenderingContext2D;
  private base!: HTMLCanvasElement;
  private rotor!: HTMLCanvasElement;
  private px = 0;
  private raf = 0;
  private last = 0;
  private theta = Math.random() * TAU;
  private omega = IDLE;
  private ballAngle = 0; // world angle
  private ballR = 0;
  private trail: { x: number; y: number }[] = [];
  private anim: Anim | null = null;
  private rest: number | null = null; // number the ball is lying in
  private glow = false;

  constructor(private canvas: HTMLCanvasElement, private hooks: WheelHooks) {
    this.ctx = canvas.getContext('2d')!;
    this.resize();
    this.raf = requestAnimationFrame(this.frame);
    // the number ring is drawn once, so redraw it when the font is ready
    document.fonts?.load('34px "IM Fell"').then(() => { this.px = 0; this.resize(); }).catch(() => {});
  }

  destroy() { cancelAnimationFrame(this.raf); }

  resize() {
    const css = this.canvas.clientWidth || 500;
    const px = Math.round(css * Math.min(window.devicePixelRatio || 1, 2));
    if (px === this.px) return;
    this.px = px;
    this.canvas.width = this.canvas.height = px;
    this.base = this.layer(drawBase);
    this.rotor = this.layer(drawRotor);
  }

  private layer(fn: (c: CanvasRenderingContext2D) => void) {
    const el = document.createElement('canvas');
    el.width = el.height = this.px;
    const c = el.getContext('2d')!;
    c.scale(this.px / 1000, this.px / 1000);
    c.translate(500, 500);
    fn(c);
    return el;
  }

  /** centre of a pocket in rotor space (0 sits at the top when theta = 0) */
  private pocketAngle(n: number) { return ORDER.indexOf(n) * SEG - Math.PI / 2; }

  /** seconds: how long the ball should travel before it settles */
  spin(n: number, seconds: number) {
    const dur = Math.max(1.2, seconds) * 1000;
    if (this.rest === null) this.ballAngle = Math.random() * TAU;
    const phi0 = this.ballAngle - this.theta;
    const phiEnd = this.pocketAngle(n);
    const turns = Math.max(2, Math.round((dur / 1000) * 1.5));
    this.anim = {
      start: performance.now(), dur, phiEnd, num: n, pocket: -1, hops: 0, knocked: false,
      total: mod(phi0 - phiEnd, TAU) + turns * TAU,
    };
    this.rest = null;
    this.glow = false;
    this.trail = [];
  }

  /** put the ball straight into a pocket (joined the table after the spin) */
  place(n: number) {
    this.anim = null;
    this.rest = n;
    this.ballR = R_POCKET;
    this.glow = true;
  }

  clearGlow() { this.glow = false; }
  get busy() { return this.anim !== null; }
  /** the number lying under the ball right now, measured from the drawn positions */
  ballNumber() { return ORDER[mod(Math.round((this.ballAngle - this.theta + Math.PI / 2) / SEG), 37)]; }

  private frame = (now: number) => {
    const dt = Math.min(0.05, (now - (this.last || now)) / 1000);
    this.last = now;
    const target = this.anim ? SPIN : this.glow ? 0.3 : IDLE;
    this.omega += (target - this.omega) * Math.min(1, dt * (this.anim ? 2.2 : 0.8));
    this.theta = mod(this.theta + this.omega * dt, TAU);
    this.stepBall(now);
    this.draw(now);
    this.raf = requestAnimationFrame(this.frame);
  };

  private stepBall(now: number) {
    const a = this.anim;
    if (!a) {
      if (this.rest !== null) this.ballAngle = this.theta + this.pocketAngle(this.rest);
      return;
    }
    const p = Math.max(0, Math.min(1, (now - a.start) / a.dur));
    const prev = this.ballAngle;
    this.ballAngle = this.theta + a.phiEnd + a.total * Math.pow(1 - p, 2.3);

    // ride the rim, drop onto the pockets, bounce, settle
    const DROP = 0.62, HIT = 0.76, REST = 0.97;
    if (p < DROP) {
      this.ballR = R_TRACK;
    } else if (p < HIT) {
      const q = (p - DROP) / (HIT - DROP);
      this.ballR = R_TRACK - (R_TRACK - R_POCKET) * q * q;
      if (q > 0.25 && !a.knocked) { a.knocked = true; this.hooks.onKnock?.(); }
    } else if (p < REST) {
      const q = (p - HIT) / (REST - HIT);
      const bounce = Math.abs(Math.sin(Math.sqrt(q) * Math.PI * 5)) * Math.pow(1 - q, 1.6);
      this.ballR = R_POCKET + 78 * bounce;
      const hop = Math.floor(Math.sqrt(q) * 5);
      if (hop !== a.hops) { a.hops = hop; this.hooks.onTick?.(1 - q); }
    } else this.ballR = R_POCKET;

    // click while rattling across the pocket dividers
    const pocket = Math.floor(mod(this.ballAngle - this.theta, TAU) / SEG);
    if (p > HIT && pocket !== a.pocket) this.hooks.onTick?.(0.35 * (1 - p) + 0.1);
    a.pocket = pocket;

    const speed = Math.min(1, Math.abs(shortest(this.ballAngle - prev)) * 9);
    this.hooks.onSpeed?.(p < HIT ? Math.max(0.12, speed) : 0);

    if (p >= 1) {
      this.anim = null;
      this.rest = a.num;
      this.glow = true;
      this.trail = [];
      this.hooks.onSpeed?.(0);
      this.hooks.onLand?.(a.num);
    }
  }

  private draw(now: number) {
    const { ctx, px } = this;
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.clearRect(0, 0, px, px);
    ctx.drawImage(this.base, 0, 0);
    ctx.save();
    ctx.translate(px / 2, px / 2);
    ctx.rotate(this.theta);
    ctx.drawImage(this.rotor, -px / 2, -px / 2);
    ctx.restore();

    ctx.setTransform(px / 1000, 0, 0, px / 1000, px / 2, px / 2);

    if (this.rest !== null && this.glow) {
      const c = this.theta + this.pocketAngle(this.rest);
      const pulse = 0.55 + 0.45 * Math.sin(now / 170);
      ctx.beginPath();
      ctx.arc(0, 0, 340, c - SEG / 2, c + SEG / 2);
      ctx.arc(0, 0, 206, c + SEG / 2, c - SEG / 2, true);
      ctx.closePath();
      ctx.fillStyle = `rgba(255,214,120,${0.12 + 0.22 * pulse})`;
      ctx.fill();
      ctx.lineWidth = 6;
      ctx.strokeStyle = `rgba(255,220,130,${0.55 + 0.45 * pulse})`;
      ctx.shadowColor = '#ffcf6a';
      ctx.shadowBlur = 30 * pulse * (px / 1000);
      ctx.stroke();
      ctx.shadowBlur = 0;
    }

    if (this.anim || this.rest !== null) {
      const x = Math.cos(this.ballAngle) * this.ballR;
      const y = Math.sin(this.ballAngle) * this.ballR;
      if (this.anim) {
        this.trail.push({ x, y });
        if (this.trail.length > 12) this.trail.shift();
        this.trail.forEach((t, i) => {
          ctx.beginPath();
          ctx.arc(t.x, t.y, 5 + i * 0.75, 0, TAU);
          ctx.fillStyle = `rgba(255,248,230,${(i / 12) * 0.2})`;
          ctx.fill();
        });
      }
      const lift = this.ballR > R_POCKET + 2 && this.ballR < R_TRACK - 2 ? 8 : 3;
      ctx.beginPath();
      ctx.arc(x + lift, y + lift + 3, 15, 0, TAU);
      ctx.fillStyle = 'rgba(0,0,0,.5)';
      ctx.fill();
      const g = ctx.createRadialGradient(x - 5, y - 6, 1, x, y, 16);
      g.addColorStop(0, '#ffffff');
      g.addColorStop(0.45, '#f4ecd8');
      g.addColorStop(1, '#a89a7c');
      ctx.beginPath();
      ctx.arc(x, y, 15, 0, TAU);
      ctx.fillStyle = g;
      ctx.fill();
    }

    // fixed light falling across the whole wheel
    const l = ctx.createLinearGradient(-380, -420, 380, 420);
    l.addColorStop(0, 'rgba(255,236,190,.17)');
    l.addColorStop(0.42, 'rgba(255,236,190,0)');
    l.addColorStop(1, 'rgba(0,0,0,.3)');
    ctx.beginPath();
    ctx.arc(0, 0, 488, 0, TAU);
    ctx.fillStyle = l;
    ctx.fill();
  }
}

function ring(c: CanvasRenderingContext2D, r: number, fill: string | CanvasGradient) {
  c.beginPath(); c.arc(0, 0, r, 0, TAU); c.fillStyle = fill; c.fill();
}
function line(c: CanvasRenderingContext2D, r: number, w: number, style: string) {
  c.beginPath(); c.arc(0, 0, r, 0, TAU); c.lineWidth = w; c.strokeStyle = style; c.stroke();
}
function brass(c: CanvasRenderingContext2D) {
  const g = c.createLinearGradient(-400, -400, 400, 400);
  g.addColorStop(0, '#f6dc97'); g.addColorStop(0.3, '#a8772c'); g.addColorStop(0.5, '#e9c672');
  g.addColorStop(0.75, '#7c5319'); g.addColorStop(1, '#d9ae58');
  return g;
}

function drawBase(c: CanvasRenderingContext2D) {
  const wood = c.createRadialGradient(0, 0, 420, 0, 0, 492);
  wood.addColorStop(0, '#2c150a'); wood.addColorStop(0.35, '#6b3a1c'); wood.addColorStop(0.75, '#81481f'); wood.addColorStop(1, '#31180b');
  ring(c, 492, wood);
  c.save(); // wood grain
  c.globalAlpha = 0.16;
  for (let i = 0; i < 46; i++) {
    const r = 444 + ((i * 37) % 46), a = i * 2.39;
    c.beginPath(); c.arc(0, 0, r, a, a + 0.6 + (i % 5) * 0.22);
    c.lineWidth = 1 + (i % 3); c.strokeStyle = i % 2 ? '#1c0c05' : '#c98a4c'; c.stroke();
  }
  c.restore();
  ring(c, 440, brass(c));
  const track = c.createRadialGradient(0, 0, 345, 0, 0, 434);
  track.addColorStop(0, '#50290f'); track.addColorStop(0.55, '#5f3316'); track.addColorStop(0.85, '#2a1308'); track.addColorStop(1, '#150803');
  ring(c, 434, track);
  for (let i = 0; i < 8; i++) { // brass deflectors
    c.save();
    c.rotate(((i + 0.5) * TAU) / 8);
    c.translate(376, 0);
    if (i % 2) c.rotate(Math.PI / 2);
    c.beginPath(); c.moveTo(-18, 0); c.lineTo(0, -8); c.lineTo(18, 0); c.lineTo(0, 8); c.closePath();
    c.shadowColor = 'rgba(0,0,0,.7)'; c.shadowBlur = 6; c.shadowOffsetY = 3;
    c.fillStyle = '#e7c067'; c.fill();
    c.restore();
  }
  line(c, 352, 8, 'rgba(0,0,0,.6)');
}

function drawRotor(c: CanvasRenderingContext2D) {
  ring(c, 348, brass(c));
  ORDER.forEach((n, i) => {
    const mid = i * SEG - Math.PI / 2, a = mid - SEG / 2, b = mid + SEG / 2;
    const col = FILL[colorOf(n)];
    c.beginPath(); c.arc(0, 0, 340, a, b); c.arc(0, 0, 268, b, a, true); c.closePath();
    c.fillStyle = col; c.fill();
    c.beginPath(); c.arc(0, 0, 264, a, b); c.arc(0, 0, 206, b, a, true); c.closePath();
    c.fillStyle = col; c.fill();
    const sh = c.createRadialGradient(0, 0, 206, 0, 0, 264);
    sh.addColorStop(0, 'rgba(0,0,0,.62)'); sh.addColorStop(1, 'rgba(0,0,0,.18)');
    c.fillStyle = sh; c.fill();
    c.save();
    c.rotate(mid + Math.PI / 2);
    c.translate(0, -304);
    c.fillStyle = '#fff6df';
    c.font = '38px "IM Fell", Georgia, serif';
    c.textAlign = 'center'; c.textBaseline = 'middle';
    c.fillText(String(n), 0, 2);
    c.restore();
  });
  for (let i = 0; i < 37; i++) { // pocket dividers
    const a = (i + 0.5) * SEG - Math.PI / 2;
    c.beginPath();
    c.moveTo(Math.cos(a) * 204, Math.sin(a) * 204);
    c.lineTo(Math.cos(a) * 340, Math.sin(a) * 340);
    c.lineWidth = 3.5; c.strokeStyle = '#d7ad58'; c.stroke();
  }
  line(c, 266, 5, '#d7ad58');
  const cone = c.createRadialGradient(0, 0, 10, 0, 0, 206);
  cone.addColorStop(0, '#a5652f'); cone.addColorStop(0.55, '#6a3818'); cone.addColorStop(1, '#2d1407');
  ring(c, 204, cone);
  line(c, 204, 6, '#c99b47');
  for (let i = 0; i < 12; i++) {
    c.save(); c.rotate((i * TAU) / 12);
    c.beginPath(); c.moveTo(66, 0); c.lineTo(128, -15); c.lineTo(192, 0); c.lineTo(128, 15); c.closePath();
    c.fillStyle = i % 2 ? 'rgba(0,0,0,.22)' : 'rgba(255,205,130,.13)'; c.fill();
    c.restore();
  }
  c.save(); // brass turret with four arms
  c.shadowColor = 'rgba(0,0,0,.6)'; c.shadowBlur = 14;
  for (let i = 0; i < 4; i++) {
    c.save(); c.rotate((i * TAU) / 4 + 0.4);
    c.fillStyle = '#c99b47'; c.fillRect(20, -8, 98, 16);
    c.beginPath(); c.arc(124, 0, 17, 0, TAU); c.fillStyle = '#ecca7c'; c.fill();
    c.restore();
  }
  ring(c, 52, brass(c));
  c.restore();
  const knob = c.createRadialGradient(0, 0, 2, 0, 0, 34);
  knob.addColorStop(0, '#fff3c9'); knob.addColorStop(0.5, '#d8ab52'); knob.addColorStop(1, '#6d4714');
  ring(c, 34, knob);
}

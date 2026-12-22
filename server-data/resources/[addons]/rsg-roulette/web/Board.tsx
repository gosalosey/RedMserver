import { useMemo, useState, MouseEvent } from 'react';
import { colorOf } from './wheel';

export interface Bet { type: string; value: number | string; amount: number }
type Tr = (key: string, fallback?: string) => string;

const ODDS: Record<string, number> = { straight: 35, split: 17, corner: 8, dozen: 2, column: 2 };
const oddsOf = (type: string) => ODDS[type.replace(/\d$/, '')] ?? 1;

const ALL = Array.from({ length: 36 }, (_, i) => i + 1);
/** numbers a bet covers, used only to highlight the board: the server decides who wins */
function covers(type: string, value: number | string): number[] {
  switch (type) {
    case 'straight': return [Number(value)];
    case 'split': case 'corner': return String(value).split('-').map(Number);
    case 'red': case 'black': return ALL.filter(n => colorOf(n) === type);
    case 'odd': return ALL.filter(n => n % 2 === 1);
    case 'even': return ALL.filter(n => n % 2 === 0);
    case 'low': return ALL.slice(0, 18);
    case 'high': return ALL.slice(18);
    case 'dozen1': return ALL.slice(0, 12);
    case 'dozen2': return ALL.slice(12, 24);
    case 'dozen3': return ALL.slice(24);
    case 'column1': return ALL.filter(n => n % 3 === 1);
    case 'column2': return ALL.filter(n => n % 3 === 2);
    case 'column3': return ALL.filter(n => n % 3 === 0);
  }
  return [];
}

const W = 50, H = 58, Z = 54, C2 = 50, DZ = 42, OUT = 46, PAD = 10;
const FELT: Record<string, string> = { red: '#9d271d', black: '#191311', green: '#2c8a4e' };

interface Spot { type: string; value: number | string; x: number; y: number; w: number; h: number; cx: number; cy: number; label?: string; small?: boolean }

const cellX = (n: number) => Z + Math.floor((n - 1) / 3) * W;
const cellY = (n: number) => (2 - ((n - 1) % 3)) * H;

function buildSpots(t: Tr): Spot[] {
  const s: Spot[] = [];
  const add = (type: string, value: number | string, x: number, y: number, w: number, h: number, label?: string) =>
    s.push({ type, value, x, y, w, h, cx: x + w / 2, cy: y + h / 2, label });
  const seam = (type: string, value: string, cx: number, cy: number) =>
    s.push({ type, value, x: cx - 8, y: cy - 8, w: 16, h: 16, cx, cy, small: true });

  add('straight', 0, 0, 0, Z, 3 * H, '0');
  ALL.forEach(n => add('straight', n, cellX(n), cellY(n), W, H, String(n)));
  [3, 2, 1].forEach((c, i) => add(`column${c}`, `col${c}`, Z + 12 * W, i * H, C2, H, '2 : 1'));
  ['1st12', '2nd12', '3rd12'].forEach((d, i) =>
    add(`dozen${i + 1}`, d, Z + i * 4 * W, 3 * H, 4 * W, DZ, t(['ui_dozen_1st', 'ui_dozen_2nd', 'ui_dozen_3rd'][i])));
  ([['low', '1-18', 'ui_low'], ['even', 'even', 'ui_even'], ['red', 'red', 'ui_red'], ['black', 'black', 'ui_black'], ['odd', 'odd', 'ui_odd'], ['high', '19-36', 'ui_high']] as const)
    .forEach(([type, value, key], i) => add(type, value, Z + i * 2 * W, 3 * H + DZ, 2 * W, OUT, t(key)));

  // seams between numbers (same value format the server already accepts)
  [1, 2, 3].forEach(n => seam('split', `0-${n}`, Z, cellY(n) + H / 2));
  ALL.forEach(n => {
    if (n % 3 !== 0) seam('split', `${n + 1}-${n}`, cellX(n) + W / 2, cellY(n));
    if (n <= 33) seam('split', `${n}-${n + 3}`, cellX(n) + W, cellY(n) + H / 2);
    if (n % 3 !== 0 && n <= 33) seam('corner', `${n + 1}-${n + 4}-${n}-${n + 3}`, cellX(n) + W, cellY(n));
  });
  return s;
}

export const CHIP_COLORS = (v: number) =>
  v >= 100 ? { base: '#1b1613', accent: '#e2b554', text: '#f6dc97' }
  : v >= 50 ? { base: '#5d3a78', accent: '#f1e6ff', text: '#fff' }
  : v >= 25 ? { base: '#b5651d', accent: '#fff0dc', text: '#fff' }
  : v >= 10 ? { base: '#23517c', accent: '#dfeefb', text: '#fff' }
  : v >= 5 ? { base: '#a3261c', accent: '#ffe5dd', text: '#fff' }
  : { base: '#e9e0cb', accent: '#9b7d4a', text: '#2a1a0c' };

function ChipStack({ x, y, amount, cls }: { x: number; y: number; amount: number; cls: string }) {
  const layers = amount >= 100 ? 5 : amount >= 50 ? 4 : amount >= 25 ? 3 : amount >= 10 ? 2 : 1;
  const c = CHIP_COLORS(amount);
  const top = y - (layers - 1) * 3;
  return (
    <g className={`chip-stack ${cls}`} style={{ transformOrigin: `${x}px ${y}px` }} pointerEvents="none">
      <ellipse cx={x + 2} cy={y + 4} rx={15} ry={14} fill="rgba(0,0,0,.5)" />
      {Array.from({ length: layers }, (_, i) => (
        <g key={i}>
          <circle cx={x} cy={y - i * 3 + 1.5} r={14} fill="#0c0806" />
          <circle cx={x} cy={y - i * 3} r={14} fill={c.base} />
          <circle cx={x} cy={y - i * 3} r={12} fill="none" stroke={c.accent} strokeWidth={4} strokeDasharray="6.283 6.283" />
        </g>
      ))}
      <circle cx={x} cy={top} r={9.5} fill={c.base} stroke={c.accent} strokeWidth={0.8} />
      <text x={x} y={top + 0.5} className="chip-num" fill={c.text} fontSize={amount >= 100 ? 9.5 : 12}>{amount}</text>
    </g>
  );
}

export function Board({ bets, canBet, chip, winner, t, onBet, onRemove }: {
  bets: Bet[]; canBet: boolean; chip: number; winner: number | null; t: Tr;
  onBet: (type: string, value: number | string, e: MouseEvent) => void;
  onRemove: (type: string, value: number | string) => void;
}) {
  const [hover, setHover] = useState<Spot | null>(null);
  const spots = useMemo(() => buildSpots(t), [t]);
  const lit = useMemo(() => new Set(hover && canBet ? covers(hover.type, hover.value) : []), [hover, canBet]);

  const name = (s: Spot) => {
    const nums = covers(s.type, s.value).sort((a, b) => a - b).join(' / ');
    if (s.type === 'straight') return `${t('ui_number', 'Number')} ${s.value}`;
    if (s.type === 'split') return `${t('ui_split', 'Split')} ${nums}`;
    if (s.type === 'corner') return `${t('ui_corner', 'Corner')} ${nums}`;
    if (s.type.startsWith('column')) return `${t('ui_column', 'Column')} ${s.type.slice(-1)}`;
    return s.label ?? s.type;
  };
  const hoverBet = hover && bets.find(b => b.type === hover.type && b.value === hover.value);

  return (
    <div className="board-wrap">
      <svg viewBox={`${-PAD} ${-PAD} ${Z + 12 * W + C2 + PAD * 2} ${3 * H + DZ + OUT + PAD * 2}`} className={`board ${canBet ? '' : 'locked'}`} onMouseLeave={() => setHover(null)}>
        {spots.map(s => {
          const isNum = s.type === 'straight';
          const n = Number(s.value);
          const color = isNum ? colorOf(n) : s.type === 'red' || s.type === 'black' ? s.type : null;
          const won = winner !== null && covers(s.type, s.value).includes(winner);
          const on = canBet && (hover === s || (isNum && lit.has(n)));
          return (
            <g
              key={`${s.type}:${s.value}`}
              data-spot={`${s.type}:${s.value}`}
              className={`spot ${canBet ? 'live' : ''} ${on ? 'on' : ''}`}
              onMouseEnter={() => setHover(s)}
              onClick={e => canBet && onBet(s.type, s.value, e)}
              onContextMenu={e => { e.preventDefault(); if (canBet) onRemove(s.type, s.value); }}
            >
              <rect x={s.x} y={s.y} width={s.w} height={s.h} fill="transparent" stroke={s.small ? 'none' : 'rgba(233,205,140,.65)'} strokeWidth={1.4} />
              {!s.small && color && (
                isNum && n !== 0
                  ? <ellipse cx={s.cx} cy={s.cy} rx={19} ry={23} fill={FELT[color]} />
                  : <rect x={s.x + 5} y={s.y + 5} width={s.w - 10} height={s.h - 10} rx={isNum ? 20 : 6} fill={FELT[color]} />
              )}
              {!s.small && <rect className="shine" x={s.x + 1} y={s.y + 1} width={s.w - 2} height={s.h - 2} />}
              {!s.small && <text x={s.cx} y={s.cy + 1} className="spot-label" fontSize={isNum ? 23 : s.type.startsWith('column') ? 14 : 17}>{s.label}</text>}
              {s.small && on && <circle cx={s.cx} cy={s.cy} r={6} fill="#ffd97e" stroke="#4a2e0c" />}
              {won && !s.small && <rect className={isNum ? 'win-cell main' : 'win-cell'} x={s.x + 2} y={s.y + 2} width={s.w - 4} height={s.h - 4} rx={4} />}
            </g>
          );
        })}
        {spots.map(s => {
          const b = bets.find(v => v.type === s.type && v.value === s.value);
          if (!b) return null;
          const state = winner === null ? '' : covers(s.type, s.value).includes(winner) ? 'won' : 'lost';
          // on wide boxes the chip sits beside the label so the words stay readable
          const x = s.w > 60 ? s.x + s.w - 12 : s.cx;
          return <ChipStack key={`c${s.type}:${s.value}:${b.amount}`} x={x} y={s.cy} amount={b.amount} cls={state} />;
        })}
      </svg>
      <div className="board-tip">
        {hover && canBet ? (
          <>
            <b>{name(hover)}</b>
            <span>{t('ui_pays', 'pays')} {oddsOf(hover.type)} {t('ui_to', 'to')} 1</span>
            <span>{t('ui_tip_bet', 'click to bet')} ${chip}{hoverBet ? `, ${t('ui_tip_remove', 'right-click takes back')} $${hoverBet.amount}` : ''}</span>
          </>
        ) : (
          <span>{canBet ? t('ui_tip_idle', 'Pick a chip, then click the table. Click a line between numbers to cover two or four at once.') : ' '}</span>
        )}
      </div>
    </div>
  );
}

import { useState, useCallback, useEffect, useMemo, useRef, MouseEvent, CSSProperties } from 'react';
import { useNuiEvent, fetchNui } from './hooks/useNui';
import { Wheel, colorOf } from './wheel';
import { sound } from './sound';
import { Board, Bet, CHIP_COLORS } from './Board';
import { PlacementHud } from './PlacementHud';

const CHIPS = [1, 5, 10, 25, 50, 100];
const ACTION_GAP = 190; // ms between bet actions, just above the server's own limit
type Phase = 'betting' | 'spinning' | 'result' | 'waiting';
interface Spin { num: number; color: string; count?: number }
interface Sync {
  phase: Phase; countdown: number; result: number | null; resultColor: string | null;
  history?: Spin[]; hottestNumbers?: Spin[]; cash?: number; bets?: Bet[]; maxBet?: number;
}
type Job = { name: string; bet?: { type: string; value: number | string; amount?: number } };

const money = (n: number) => {
  const cents = Math.round(n * 100) / 100;
  return '$' + cents.toLocaleString('en-US', { minimumFractionDigits: cents % 1 ? 2 : 0, maximumFractionDigits: 2 });
};
const sumOf = (b: Bet[]) => b.reduce((s, x) => s + x.amount, 0);
/** an empty Lua table can arrive as {} */
const asBets = (b: unknown) => (Array.isArray(b) ? (b as Bet[]) : []);

function ChipFace({ value }: { value: number }) {
  const c = CHIP_COLORS(value);
  return (
    <svg viewBox="0 0 64 64">
      <circle cx={32} cy={34} r={29} fill="#0c0806" />
      <circle cx={32} cy={31} r={29} fill={c.base} />
      <circle cx={32} cy={31} r={25} fill="none" stroke={c.accent} strokeWidth={8} strokeDasharray="13.09 13.09" />
      <circle cx={32} cy={31} r={19} fill={c.base} stroke={c.accent} strokeWidth={1.5} />
      <text x={32} y={32} className="chip-num" fill={c.text} fontSize={value >= 100 ? 19 : 23}>{value}</text>
    </svg>
  );
}

function CountUp({ to }: { to: number }) {
  const [v, setV] = useState(0);
  useEffect(() => {
    let raf = 0;
    const start = performance.now();
    const step = (now: number) => {
      const p = Math.max(0, Math.min(1, (now - start) / 900));
      setV(p < 1 ? Math.round(to * (1 - Math.pow(1 - p, 3))) : to);
      if (p < 1) raf = requestAnimationFrame(step);
    };
    raf = requestAnimationFrame(step);
    return () => cancelAnimationFrame(raf);
  }, [to]);
  return <>{money(v)}</>;
}

function CoinRain({ count }: { count: number }) {
  const coins = useMemo(() => Array.from({ length: count }, () => ({
    left: `${Math.random() * 100}%`, '--d': `${Math.random() * 1.2}s`, '--t': `${1.6 + Math.random() * 1.4}s`,
    '--s': `${14 + Math.random() * 16}px`, '--x': `${(Math.random() - 0.5) * 160}px`,
  })), [count]);
  return <div className="coins">{coins.map((st, i) => <i key={i} style={st as CSSProperties} />)}</div>;
}

function Table({ locale, sync, cash, bets, outcome, toast, showToast, onClose }: {
  locale: Record<string, string>; sync: Sync; cash: number; bets: Bet[];
  outcome: number | null; toast: string | null; showToast: (m: string) => void; onClose: () => void;
}) {
  const t = useCallback((key: string, fallback?: string) => locale?.[key] ?? fallback ?? key, [locale]);
  const [chip, setChip] = useState(10);
  const [muted, setMuted] = useState(sound.muted);
  const [landed, setLanded] = useState<number | null>(null);
  const [roundSecs, setRoundSecs] = useState(30);
  const [busy, setBusy] = useState(false);
  const [lastBets, setLastBets] = useState<Bet[]>([]);
  const [fly, setFly] = useState<{ id: number; x: number; y: number; dx: number; dy: number; v: number }[]>([]);
  const canvas = useRef<HTMLCanvasElement>(null);
  const wheel = useRef<Wheel | null>(null);
  const rail = useRef<HTMLDivElement>(null);
  const { phase, countdown, result } = sync;
  const canBet = phase === 'betting';
  const maxBet = sync.maxBet ?? 0;
  const total = sumOf(bets);

  useEffect(() => {
    const w = new Wheel(canvas.current!, {
      onTick: s => sound.tick(s), onKnock: () => sound.knock(), onSpeed: s => sound.roll(s),
      onLand: n => { sound.bell(); setLanded(n); },
    });
    wheel.current = w;
    const ro = new ResizeObserver(() => w.resize());
    ro.observe(canvas.current!);
    return () => { ro.disconnect(); w.destroy(); sound.roll(0); wheel.current = null; };
  }, []);

  // round changes
  useEffect(() => {
    const w = wheel.current;
    if (phase === 'betting') {
      setRoundSecs(Math.max(countdown, 1));
      setLanded(null);
      w?.clearGlow();
    } else if (phase === 'spinning' && result !== null) {
      setLanded(null);
      w?.spin(result, countdown - 0.5);
      if (bets.length) setLastBets(bets);
    } else if (phase === 'result' && result !== null && !w?.busy) {
      w?.place(result);
      setLanded(result);
    }
  }, [phase]);

  useEffect(() => { if (canBet && countdown > 0 && countdown <= 5) sound.clock(); }, [countdown, canBet]);

  const show = landed !== null && phase === 'result';
  const bigWin = outcome !== null && outcome >= total * 5;
  useEffect(() => {
    if (!show || outcome === null) return;
    if (outcome > 0) sound.win(bigWin); else sound.lose();
  }, [show, outcome]);

  // bet actions go out one at a time so fast clicking never trips the server's limit
  const queue = useRef<Job[]>([]);
  const pump = useRef<ReturnType<typeof setTimeout>>(undefined);
  const phaseRef = useRef(phase);
  phaseRef.current = phase;
  const run = useCallback(() => {
    const job = phaseRef.current === 'betting' ? queue.current.shift() : undefined;
    if (!job) { queue.current = []; pump.current = undefined; setBusy(false); return; }
    void fetchNui(job.name, job.bet ? { bet: job.bet } : {}, {});
    pump.current = setTimeout(run, ACTION_GAP);
  }, []);
  const send = (job: Job) => {
    queue.current.push(job);
    setBusy(true);
    if (pump.current === undefined) run();
  };
  useEffect(() => () => clearTimeout(pump.current), []);

  // early hint only, the server checks money and limits again for every chip
  const afford = (amount: number) => {
    const waiting = queue.current.reduce((s, j) => s + (j.bet?.amount ?? 0), 0);
    if (cash < amount + waiting) { showToast(t('not_enough_cash')); return false; }
    if (maxBet && total + waiting + amount > maxBet) { showToast(t('total_bet_exceeds_max').replace('%s', String(maxBet))); return false; }
    return true;
  };

  const bet = (type: string, value: number | string, e: MouseEvent) => {
    if (!canBet || !afford(chip)) return;
    const from = rail.current?.querySelector('.chip.sel')?.getBoundingClientRect();
    if (from) {
      const id = Math.random(), x = from.left + from.width / 2, y = from.top + from.height / 2;
      setFly(f => [...f, { id, x, y, dx: e.clientX - x, dy: e.clientY - y, v: chip }]);
      setTimeout(() => setFly(f => f.filter(c => c.id !== id)), 300);
    }
    sound.chip();
    send({ name: 'placeBet', bet: { type, value, amount: chip } });
  };
  const remove = (type: string, value: number | string) => {
    if (!bets.some(b => b.type === type && b.value === value)) return;
    sound.remove();
    send({ name: 'removeBet', bet: { type, value } });
  };
  const placeAll = (list: Bet[]) => {
    if (!canBet || !list.length || !afford(sumOf(list))) return;
    list.forEach(b => send({ name: 'placeBet', bet: { ...b } }));
    sound.chip();
  };

  const label = { betting: t('ui_phase_betting'), spinning: t('ui_phase_spinning'), result: t('ui_phase_spinning'), waiting: t('ui_phase_waiting') }[phase];
  const net = outcome !== null ? outcome - total : 0;
  const landedColor = landed !== null ? colorOf(landed) : 'black';
  const hidden = phase === 'result' && !show ? 1 : 0; // never spoil the spin
  const history = asSpins(sync.history).slice(hidden);
  const hottest = asSpins(sync.hottestNumbers).slice(0, 6);
  const shownCash = show && outcome ? cash + outcome : cash; // winnings are already paid, the purse catches up

  return (
    <div className={`saloon ${phase} ${show ? 'revealed' : ''}`}>
      {toast && <div className="toast">{toast}</div>}
      {show && !!outcome && <CoinRain count={bigWin ? 70 : 28} />}

      <header>
        <div className="purse"><span>{t('ui_balance')}</span><b>{money(shownCash)}</b></div>
        <div className="purse">
          <span>{t('ui_total_bet')}</span><b>{money(total)}</b>
          {maxBet > 0 && <small>{t('ui_max_bet').replace('%s', String(maxBet))}</small>}
        </div>
        <h1>{t('ui_title')}</h1>
        <div className="corner">
          <button onClick={() => { sound.setMuted(!muted); setMuted(!muted); }}>{muted ? t('ui_sound_off', 'Sound off') : t('ui_sound_on', 'Sound on')}</button>
          <button onClick={onClose}>{t('ui_close')}</button>
        </div>
      </header>

      <main>
        <section className="wheel-side">
          <div className="wheel-box">
            <canvas ref={canvas} />
            {show && (
              <div className={`plaque ${landedColor}`}>
                <b>{landed}</b>
                <span>{t(`color_${landedColor}`)}</span>
              </div>
            )}
          </div>
          <div className="call">
            {show && outcome !== null ? (
              outcome > 0 ? (
                <>
                  <strong className="won">{t('ui_paid', 'Paid')} <CountUp to={outcome} /></strong>
                  <em>{net > 0 ? `${t('ui_up', 'You are up')} ${money(net)}` : net < 0 ? `${t('ui_down', 'Down')} ${money(-net)}` : t('ui_even_money', 'You broke even')}</em>
                </>
              ) : (
                <><strong>{t('ui_no_win')}</strong><em>{t('ui_house', 'The house takes')} {money(total)}</em></>
              )
            ) : (
              <>
                <strong>{show ? t('ui_phase_result') : label}</strong>
                <div className={`fuse ${canBet && countdown <= 5 ? 'hurry' : ''}`}>
                  <i style={{ transform: `scaleX(${canBet ? Math.min(1, Math.max(0, (countdown - 1) / roundSecs)) : 0})` }} />
                </div>
                <em>{canBet ? `${countdown}s` : phase !== 'waiting' && !show ? t('ui_round_she_goes', 'Round and round she goes') : ' '}</em>
              </>
            )}
          </div>
        </section>

        <section className="felt-side">
          <Board bets={bets} canBet={canBet} chip={chip} winner={show ? landed : null} t={t} onBet={bet} onRemove={remove} />
          <div className="rail" ref={rail}>
            <div className="chips">
              {CHIPS.map(v => (
                <button key={v} className={`chip ${chip === v ? 'sel' : ''}`} disabled={!canBet} onClick={() => { setChip(v); sound.chip(); }}>
                  <ChipFace value={v} />
                </button>
              ))}
            </div>
            <div className="acts">
              <button disabled={!canBet || busy || !!bets.length || !lastBets.length} onClick={() => placeAll(lastBets)}>{t('ui_rebet', 'Same again')}</button>
              <button disabled={!canBet || busy || !bets.length} onClick={() => placeAll(bets)}>{t('ui_double', 'Double')}</button>
              <button disabled={!canBet || busy || !bets.length} onClick={() => { sound.remove(); send({ name: 'clearBets' }); }}>{t('ui_clear_bets')}</button>
            </div>
          </div>
          <div className="ledger">
            <div>
              <h3>{t('ui_last_12')}</h3>
              <div className="balls">{history.length ? history.map((h, i) => <b key={i} className={`${h.color} ${i === 0 ? 'new' : ''}`}>{h.num}</b>) : <em>{t('ui_no_spins_yet')}</em>}</div>
            </div>
            <div>
              <h3>{t('ui_hottest_numbers')}</h3>
              <div className="balls">{hottest.length ? hottest.map(h => <span key={h.num}><b className={h.color}>{h.num}</b>×{h.count}</span>) : <em>{t('ui_no_spins_yet')}</em>}</div>
            </div>
          </div>
        </section>
      </main>

      {fly.map(f => (
        <div key={f.id} className="fly" style={{ left: f.x, top: f.y, '--dx': `${f.dx}px`, '--dy': `${f.dy}px` } as CSSProperties}><ChipFace value={f.v} /></div>
      ))}
    </div>
  );
}

function asSpins(v: unknown) { return Array.isArray(v) ? (v as Spin[]) : []; }

function RouletteApp() {
  const [visible, setVisible] = useState(false);
  const [locale, setLocale] = useState<Record<string, string>>({});
  const [sync, setSync] = useState<Sync | null>(null);
  const [cash, setCash] = useState(0);
  const [bets, setBets] = useState<Bet[]>([]);
  const [outcome, setOutcome] = useState<number | null>(null);
  const [toast, setToast] = useState<string | null>(null);
  const phase = useRef<Phase | null>(null);
  const toastTimer = useRef<ReturnType<typeof setTimeout>>(undefined);

  const showToast = useCallback((m: string) => {
    setToast(m);
    clearTimeout(toastTimer.current);
    toastTimer.current = setTimeout(() => setToast(null), 3000);
  }, []);

  useNuiEvent('open', (d: { locale?: Record<string, string> }) => {
    phase.current = null;
    setSync(null); setBets([]); setOutcome(null); setToast(null);
    if (d?.locale) setLocale(d.locale);
    setVisible(true);
  });
  useNuiEvent('close', () => setVisible(false));
  useNuiEvent('syncState', (d: Sync) => {
    const changed = phase.current !== d.phase;
    phase.current = d.phase;
    setSync(s => ({
      phase: d.phase, countdown: d.countdown, result: d.result ?? null, resultColor: d.resultColor ?? null,
      history: d.history ?? s?.history, hottestNumbers: d.hottestNumbers ?? s?.hottestNumbers, maxBet: d.maxBet ?? s?.maxBet,
    }));
    if (d.cash !== undefined) setCash(d.cash);
    if (d.bets) setBets(asBets(d.bets));
    else if (changed && d.phase === 'betting') setBets([]);
    if (d.phase !== 'result') setOutcome(null);
  });
  useNuiEvent('betAccepted', (d: { bets: Bet[]; cash: number }) => { setBets(asBets(d.bets)); setCash(d.cash); });
  useNuiEvent('betRejected', (d: { message: string }) => showToast(d.message));
  useNuiEvent('betsCleared', (d: { cash?: number }) => {
    setBets([]); setOutcome(null);
    if (d.cash !== undefined) setCash(d.cash);
  });
  useNuiEvent('playerResult', (d: { amount: number }) => setOutcome(d.amount));

  const close = useCallback(() => { setVisible(false); void fetchNui('close', {}, {}); }, []);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape' && visible) close(); };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [close, visible]);

  if (!visible || !sync) return null;
  return <Table locale={locale} sync={sync} cash={cash} bets={bets} outcome={outcome} toast={toast} showToast={showToast} onClose={close} />;
}

export default function App() {
  return <><PlacementHud /><RouletteApp /></>;
}

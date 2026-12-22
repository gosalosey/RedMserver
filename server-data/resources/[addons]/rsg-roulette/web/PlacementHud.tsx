import { useState } from 'react';
import { useNuiEvent } from './hooks/useNui';

interface PlacementState {
  visible: boolean;
  heading?: number;
  height?: number;
  status?: 'ok' | 'too_close' | 'too_far' | 'no_ground';
  locale?: Record<string, string>;
}

export function PlacementHud() {
  const [hud, setHud] = useState<PlacementState>({ visible: false });
  const [locale, setLocale] = useState<Record<string, string>>({});

  useNuiEvent('placement', (data: PlacementState) => {
    if (data.locale) setLocale(data.locale);
    setHud(data);
  });

  if (!hud.visible) return null;

  const t = (key: string) => locale?.[key] ?? key;
  const ok = hud.status === 'ok';
  const statusText = ok
    ? t('ui_place_status_ok')
    : hud.status === 'too_close'
    ? t('ui_place_status_too_close')
    : hud.status === 'too_far'
    ? t('ui_place_status_too_far')
    : t('ui_place_status_no_ground');

  const keys: [string, string][] = [
    [t('ui_place_mouse'), t('ui_place_aim')],
    ['←', t('ui_place_rotate_left')],
    ['→', t('ui_place_rotate_right')],
    ['↑', t('ui_place_raise')],
    ['↓', t('ui_place_lower')],
    [t('ui_key_enter'), t('ui_place_confirm')],
    [t('ui_key_backspace'), t('ui_place_cancel')],
  ];

  return (
    <div className="rdr-panel fixed top-6 left-6 w-[300px] px-5 py-4 rdr-hud-in">
      <div className="text-center">
        <div className="text-lg font-bold uppercase tracking-[1px] text-white" style={{ textShadow: '0 2px 6px rgba(0,0,0,0.9)' }}>
          {t('ui_place_title')}
        </div>
        <div className="rdr-subtitle">{t('ui_place_subtitle')}</div>
      </div>
      <div className="rdr-divider my-3">♦</div>

      <div className="flex flex-col gap-1.5">
        {keys.map(([key, label]) => (
          <div key={key} className="flex items-center justify-between text-sm">
            <span className="italic text-[color:var(--rdr-muted)]">{label}</span>
            <span className="rdr-key">{key}</span>
          </div>
        ))}
      </div>

      <div className="rdr-divider my-3">♦</div>

      <div className="grid grid-cols-2 gap-2 mb-3">
        <div className="rdr-card !p-2 text-center">
          <div className="rdr-label">{t('ui_place_heading')}</div>
          <div className="text-white font-bold tabular-nums">{hud.heading}°</div>
        </div>
        <div className="rdr-card !p-2 text-center">
          <div className="rdr-label">{t('ui_place_height')}</div>
          <div className="text-white font-bold tabular-nums">{(hud.height ?? 0) > 0 ? '+' : ''}{hud.height?.toFixed(2)}m</div>
        </div>
      </div>

      <div
        className="rdr-status"
        style={{ borderLeftColor: ok ? 'var(--rdr-cost-ok)' : 'var(--rdr-cost-over)', color: ok ? 'var(--rdr-cost-ok)' : 'var(--rdr-cost-over)' }}
      >
        <span className="rdr-dot" style={{ background: ok ? 'var(--rdr-cost-ok)' : 'var(--rdr-cost-over)' }} />
        {statusText}
      </div>
    </div>
  );
}


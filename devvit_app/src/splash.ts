import { requestExpandedMode } from '@devvit/client';
import { DAILY_CATALOG_META, DailyCatalogMetaEntry } from './daily_catalog_meta';

function getTodayUtcId(): string {
  try {
    const sp = new URLSearchParams(window.location.search);
    const paramDay = sp.get('dayId');
    if (paramDay && /^\d{4}-\d{2}-\d{2}$/.test(paramDay)) return paramDay;
  } catch {}
  return new Date().toISOString().slice(0, 10);
}

// 与 daily_story_narratives.json 的 dayIndex + 1 保持 100% 一致（12/08–12/17 赛窗为 +2）
function getDayNumber(dayId: string, sortedIdx: number): number {
  const offset = dayId >= '2026-12-08' && dayId <= '2026-12-17' ? 2 : 1;
  return sortedIdx + offset;
}

function getCatalogMeta(dayId: string): { entry: DailyCatalogMetaEntry; dayNumber: number } {
  const keys = Object.keys(DAILY_CATALOG_META).sort();
  const idx = keys.indexOf(dayId);
  if (idx >= 0) {
    return { entry: DAILY_CATALOG_META[dayId], dayNumber: getDayNumber(dayId, idx) };
  }
  const fallbackKey = DAILY_CATALOG_META['2026-12-08'] ? '2026-12-08' : keys[0] || '2026-12-08';
  const fbIdx = Math.max(0, keys.indexOf(fallbackKey));
  return {
    entry: DAILY_CATALOG_META[fallbackKey] || ['Cube_3x3', 7, 5, 'WhD.WH..S'],
    dayNumber: getDayNumber(fallbackKey, fbIdx),
  };
}

function renderMiniGridSvg(layout: string, mechFlags: number): string {
  const cells = (layout || '....H...S').slice(0, 9).padEnd(9, '.');
  const size = 44;
  const gap = 5;
  let inner = '';
  for (let i = 0; i < 9; i++) {
    const r = Math.floor(i / 3);
    const c = i % 3;
    const x = 14 + c * (size + gap);
    const y = 14 + r * (size + gap);
    const ch = cells[i];

    let fill = '#0f172a';
    let stroke = '#334155';
    let glyph = '';
    if (ch === 'W') {
      fill = '#1e293b';
      stroke = '#64748b';
      glyph = `<rect x="${x + 10}" y="${y + 10}" width="${size - 20}" height="${size - 20}" rx="4" fill="#475569"/>`;
    } else if (ch === 'D') {
      fill = '#3b0764';
      stroke = '#f472b6';
      glyph = `<line x1="${x + 8}" y1="${y + size / 2}" x2="${x + size - 8}" y2="${y + size / 2}" stroke="#f472b6" stroke-width="3" stroke-dasharray="4 3"/>`;
    } else if (ch === 'B') {
      fill = '#271705';
      stroke = '#fbbf24';
      glyph = `<rect x="${x + 10}" y="${y + 10}" width="${size - 20}" height="${size - 20}" rx="4" fill="#d97706" stroke="#fde68a" stroke-width="1.5"/>`;
    } else if (ch === 'P') {
      const isGold = (mechFlags & 2) !== 0;
      fill = isGold ? '#292007' : '#082f49';
      stroke = isGold ? '#facc15' : '#22d3ee';
      glyph = `<polygon points="${x + size / 2},${y + 11} ${x + size - 11},${y + size / 2} ${x + size / 2},${y + size - 11} ${x + 11},${y + size / 2}" fill="none" stroke="${stroke}" stroke-width="2.2"/>`;
    } else if (ch === 'H') {
      fill = '#082f49';
      stroke = '#38bdf8';
      glyph = `<circle cx="${x + size / 2}" cy="${y + size / 2}" r="11" fill="#38bdf8"/><circle cx="${x + size / 2}" cy="${y + size / 2}" r="15" fill="none" stroke="#bae6fd" stroke-width="1.5" opacity="0.65"/>`;
    } else if (ch === 'S') {
      fill = '#2e1065';
      stroke = '#c084fc';
      glyph = `<circle cx="${x + size / 2}" cy="${y + size / 2}" r="11" fill="#a855f7"/><circle cx="${x + size / 2}" cy="${y + size / 2}" r="15" fill="none" stroke="#e9d5ff" stroke-width="1.5" opacity="0.65"/>`;
    } else if (ch === 'h' || ch === 's') {
      fill = '#1c1917';
      stroke = '#fbbf24';
      glyph = `<polygon points="${x + size / 2},${y + 9} ${x + size - 9},${y + size - 11} ${x + 9},${y + size - 11}" fill="none" stroke="#fde047" stroke-width="2"/>`;
    } else if (i === 4 && (mechFlags & 8) !== 0 && cells.indexOf('B') === -1) {
      stroke = '#fbbf24';
      glyph = `<rect x="${x + 11}" y="${y + 11}" width="${size - 22}" height="${size - 22}" rx="4" fill="#d97706" stroke="#fde68a" stroke-width="1.5"/>`;
    }
    inner += `<rect x="${x}" y="${y}" width="${size}" height="${size}" rx="8" fill="${fill}" stroke="${stroke}" stroke-width="1.6"/>${glyph}`;
  }
  return `<svg viewBox="0 0 170 170" width="152" height="152" aria-label="Today Cube Preview">${inner}</svg>`;
}

// mechMask 位定义：1=Gravity Plate, 2=Gold Switch, 4=Laser Gate, 8=Push Crate
function buildMechPills(mechFlags: number): string[] {
  const pills: string[] = ['Wall-Rub Desync'];
  if ((mechFlags & 4) !== 0) pills.push('⚡ Laser Gate');
  if ((mechFlags & 2) !== 0) pills.push('◆ Gold Switch');
  if ((mechFlags & 1) !== 0) pills.push('◇ Gravity Plate');
  if ((mechFlags & 8) !== 0) pills.push('▣ Push Crate');
  return pills;
}

function formatUtcCountdown(): string {
  const now = new Date();
  const nextUtc = Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1, 0, 0, 0);
  const diffSec = Math.max(0, Math.floor((nextUtc - now.getTime()) / 1000));
  const h = String(Math.floor(diffSec / 3600)).padStart(2, '0');
  const m = String(Math.floor((diffSec % 3600) / 60)).padStart(2, '0');
  const s = String(diffSec % 60).padStart(2, '0');
  return `Next Cube in ${h}h ${m}m ${s}s`;
}

function isDevvitHost(): boolean {
  const hostName = (window.location?.hostname || '').toLowerCase();
  const isLocal = hostName === 'localhost' || hostName === '127.0.0.1' || hostName === '::1' || hostName === '';
  return !isLocal && (
    !!document.querySelector('script[src*="devvit"]') ||
    hostName.indexOf('devvit') !== -1 ||
    hostName.indexOf('reddit') !== -1 ||
    hostName.indexOf('redd.it') !== -1 ||
    window.parent !== window
  );
}

function init(): void {
  const dayId = getTodayUtcId();
  const { entry, dayNumber } = getCatalogMeta(dayId);
  const [topoRaw, par, mechFlags, layout] = entry;
  const topoNice = topoRaw.replace(/_/g, ' ');

  const metaLineEl = document.getElementById('card-meta-line');
  const gridWrap = document.getElementById('cube-preview-wrap');
  const pillsWrap = document.getElementById('mech-pills');
  const stateBannerEl = document.getElementById('state-banner');
  const statsEl = document.getElementById('community-stats-line');
  const countdownEl = document.getElementById('utc-countdown');
  const playBtn = document.getElementById('play-btn') as HTMLButtonElement | null;

  if (metaLineEl) metaLineEl.textContent = `Day #${dayNumber} · ${dayId} · ${topoNice} · Par ${par}`;
  if (gridWrap) gridWrap.innerHTML = renderMiniGridSvg(layout, mechFlags);
  if (pillsWrap) {
    pillsWrap.innerHTML = buildMechPills(mechFlags)
      .map((p) => `<span class="pill">${p}</span>`)
      .join('');
  }
  if (countdownEl) {
    countdownEl.textContent = formatUtcCountdown();
    window.setInterval(() => {
      countdownEl.textContent = formatUtcCountdown();
    }, 1000);
  }

  let prewarmed = false;
  const prewarmBootScripts = (): void => {
    if (prewarmed) return;
    prewarmed = true;
    try {
      // 仅在用户悬停/触碰 PLAY 意图瞬间轻预热极小启动脚本（绝不在 load 时偷跑 17MB WASM）
      for (const href of ['index.js', 'shell.js', 'shell.css']) {
        const link = document.createElement('link');
        link.rel = 'prefetch';
        link.href = href;
        document.head.appendChild(link);
      }
    } catch (_e) {}
  };

  if (playBtn) {
    playBtn.addEventListener('pointerenter', prewarmBootScripts, { passive: true, once: true });
    playBtn.addEventListener('touchstart', prewarmBootScripts, { passive: true, once: true });
    playBtn.addEventListener('click', (event) => {
      if (isDevvitHost()) {
        try {
          requestExpandedMode(event, 'game');
          return;
        } catch (err) {
          console.warn('[Splash] requestExpandedMode fallback:', err);
        }
      }
      window.location.href = `index.html?mode=daily&lang=en&dayId=${encodeURIComponent(dayId)}`;
    });
  }

  if (isDevvitHost()) {
    fetch('/api/init', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ dayId, par }),
      credentials: 'same-origin',
    })
      .then((r) => (r.ok ? r.json() : null))
      .then((data) => {
        if (!data) return;
        const serverDay = String(data.dayId || dayId);
        const serverMeta = getCatalogMeta(serverDay);
        const [sTopo, sPar, sFlags, sLayout] = serverMeta.entry;
        if (metaLineEl) {
          metaLineEl.textContent = `Day #${serverMeta.dayNumber} · ${serverDay} · ${sTopo.replace(/_/g, ' ')} · Par ${sPar}`;
        }
        if (gridWrap) gridWrap.innerHTML = renderMiniGridSvg(String(data.layout || sLayout), Number(data.mechFlags ?? sFlags));
        if (pillsWrap) {
          pillsWrap.innerHTML = buildMechPills(Number(data.mechFlags ?? sFlags))
            .map((p) => `<span class="pill">${p}</span>`)
            .join('');
        }
        if (stateBannerEl) {
          const totalPlayed = Math.max(0, Number(data.stats?.totalPlayers || 0) || 0);
          if (data.playerClear && typeof data.playerClear.moves === 'number') {
            stateBannerEl.className = data.playerClear.gold ? 'state-banner state-gold' : 'state-banner state-clear';
            stateBannerEl.textContent = data.playerClear.gold
              ? `★ GOLD SYNC ACHIEVED · ${data.playerClear.moves}/${sPar} Moves · Streak ${Math.max(1, Number(data.stats?.streak || 1))}d`
              : `✓ CLEARED · ${data.playerClear.moves}/${sPar} Moves · Tap Play to Chase Gold`;
          } else {
            stateBannerEl.className = 'state-banner state-new';
            stateBannerEl.textContent = totalPlayed > 0
              ? `✦ Daily 3D Challenge Ready · ${totalPlayed} Redditors Played`
              : `✦ Daily 3D Challenge Ready · Be First Today!`;
          }
        }
        if (statsEl) {
          const totalPlayed = Math.max(0, Number(data.stats?.totalPlayers || 0) || 0);
          const rawAvg = Number(data.stats?.avgMoves ?? 0);
          const avgStr = totalPlayed > 0 && Number.isFinite(rawAvg) && rawAvg > 0
            ? `${rawAvg.toFixed(1)} moves`
            : 'Be first!';
          const rawGhostUser = String(data.ghost?.username || '').trim();
          const lowerGhost = rawGhostUser.toLowerCase();
          const validGhost =
            rawGhostUser &&
            lowerGhost !== 'undefined' &&
            lowerGhost !== 'null' &&
            lowerGhost !== 'anon' &&
            Number.isFinite(Number(data.ghost?.moves));
          const ghostTxt = validGhost
            ? ` · 👻 Fastest: u/${rawGhostUser} (${Number(data.ghost.moves)})`
            : ' · 👻 Fastest: Open';
          statsEl.textContent = `Sub Avg: ${avgStr}${ghostTxt}`;
        }
      })
      .catch(() => {});
  }
}

init();

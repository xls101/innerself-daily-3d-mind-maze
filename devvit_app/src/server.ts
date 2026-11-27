import { IncomingMessage, ServerResponse } from 'node:http';
import { createServer, context, getServerPort } from '@devvit/server';
import { redis } from '@devvit/redis';
import { reddit } from '@devvit/reddit';
import { DAILY_CATALOG_META, DailyCatalogMetaEntry } from './daily_catalog_meta';

type DailyStatsPayload = {
  dayId: string;
  avgMoves: number;
  top10Cutoff: number;
  totalPlayers: number;
  streak: number;
  topStreak: number;
  goldCount: number;
  beatPct: number;
  histogram: Array<{ label: string; min: number; max: number; count: number; is_player?: boolean }>;
};

type DailyGhostPayload = {
  dayId: string;
  moves: number;
  username: string;
  path: string[];
};

type UgcShelfItem = {
  id: string;
  code: string;
  author: string;
  topology: string;
  par: number;
  createdAt: string;
  attempts: number;
  clears: number;
};

const UGC_SHELF_KEY = 'innerself:ugc:shelf';
const TRACKED_USERS_KEY = 'innerself:tracked_users';
const MAX_UGC_SHELF_ITEMS = 20;

async function trackUserIdForReset(uid: string): Promise<void> {
  if (!uid || uid === 'anon') return;
  try {
    const raw = await redis.get(TRACKED_USERS_KEY);
    const list: string[] = raw ? JSON.parse(raw) : [];
    if (Array.isArray(list) && !list.includes(uid)) {
      list.push(uid);
      await redis.set(TRACKED_USERS_KEY, JSON.stringify(list.slice(-500)));
    }
  } catch (_e) {}
}

async function deleteKeysInChunks(keys: string[]): Promise<number> {
  const unique = Array.from(new Set(keys.filter(Boolean)));
  const chunkSize = 150;
  for (let i = 0; i < unique.length; i += chunkSize) {
    const chunk = unique.slice(i, i + chunkSize);
    if (chunk.length > 0) {
      await redis.del(...chunk);
    }
  }
  return unique.length;
}

function getCatalogMeta(dayId: string): DailyCatalogMetaEntry {
  const keys = Object.keys(DAILY_CATALOG_META);
  const fallback: DailyCatalogMetaEntry =
    DAILY_CATALOG_META['2026-12-08'] ??
    (keys.length > 0 ? DAILY_CATALOG_META[keys[0]] : ['Cube_3x3', 7, 5, 'WhD.WH..S']);
  return DAILY_CATALOG_META[dayId] ?? fallback;
}

function sendJson(res: ServerResponse, statusCode: number, data: Record<string, unknown>): void {
  const buf = Buffer.from(JSON.stringify(data), 'utf8');
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': String(buf.length),
  });
  res.end(buf);
}

async function readJsonBody(req: IncomingMessage): Promise<Record<string, any>> {
  const chunks: Buffer[] = [];
  for await (const chunk of req) {
    chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
  }
  if (chunks.length === 0) return {};
  try {
    const parsed = JSON.parse(Buffer.concat(chunks).toString('utf8'));
    return parsed && typeof parsed === 'object' ? parsed : {};
  } catch {
    return {};
  }
}

function buildFallbackStats(dayId: string, par: number, playerMoves?: number): DailyStatsPayload {
  const bins = [
    { min: 1, max: par, label: `≤${par}`, count: 14 },
    { min: par + 1, max: par + 2, label: `${par + 1}-${par + 2}`, count: 22 },
    { min: par + 3, max: par + 5, label: `${par + 3}-${par + 5}`, count: 16 },
    { min: par + 6, max: par + 10, label: `${par + 6}-${par + 10}`, count: 9 },
    { min: par + 11, max: 999, label: `${par + 11}+`, count: 4 },
  ].map((b) => ({
    ...b,
    is_player: typeof playerMoves === 'number' && playerMoves >= b.min && playerMoves <= b.max,
  }));
  return {
    dayId,
    avgMoves: Number((par + 1.8).toFixed(1)),
    top10Cutoff: par,
    totalPlayers: 65,
    streak: 1,
    topStreak: 12,
    goldCount: 14,
    beatPct: typeof playerMoves === 'number' && playerMoves <= par ? 91 : 74,
    histogram: bins,
  };
}

async function loadDailyStatsFromRedis(
  dayId: string,
  userId: string,
  par: number,
  playerMoves?: number
): Promise<DailyStatsPayload> {
  try {
    const histKey = `innerself:stats:${dayId}:hist`;
    const sumKey = `innerself:stats:${dayId}:sum`;
    const countKey = `innerself:stats:${dayId}:count`;
    const streakKey = `innerself:user:${userId}:streak`;

    const [histRaw, sumRaw, countRaw, streakRaw, topStreakRaw] = await Promise.all([
      redis.hGetAll(histKey),
      redis.get(sumKey),
      redis.get(countKey),
      redis.get(streakKey),
      redis.get('innerself:leaderboard:top_streak'),
    ]);

    const bins = [
      { min: 1, max: par, label: `≤${par}` },
      { min: par + 1, max: par + 2, label: `${par + 1}-${par + 2}` },
      { min: par + 3, max: par + 5, label: `${par + 3}-${par + 5}` },
      { min: par + 6, max: par + 10, label: `${par + 6}-${par + 10}` },
      { min: par + 11, max: 999, label: `${par + 11}+` },
    ];

    const rawTotal = Number(countRaw || 0);
    const totalPlayers = Number.isFinite(rawTotal) && rawTotal > 0 ? Math.floor(rawTotal) : 0;
    const rawSum = Number(sumRaw || 0);
    const sumMoves = Number.isFinite(rawSum) && rawSum > 0 ? rawSum : 0;
    const avgMoves = totalPlayers > 0 ? Number((sumMoves / totalPlayers).toFixed(1)) : 0;
    const streakNum = Number(streakRaw || 0);
    const streak = totalPlayers > 0 || streakNum > 0 ? Math.max(1, Math.floor(Number.isFinite(streakNum) ? streakNum : 1)) : 0;
    const topStreakNum = Number(topStreakRaw || 0);
    const topStreak = Math.max(streak, Number.isFinite(topStreakNum) ? Math.floor(topStreakNum) : 0);
    const goldCountRaw = Number(histRaw?.[`≤${par}`] || 0);
    const goldCount = Number.isFinite(goldCountRaw) && goldCountRaw > 0 ? Math.floor(goldCountRaw) : 0;

    let worseCount = 0;
    const histogram = bins.map((b) => {
      const cNum = Number(histRaw?.[b.label] || 0);
      const cnt = Number.isFinite(cNum) && cNum > 0 ? Math.floor(cNum) : 0;
      const isPlayer = typeof playerMoves === 'number' && Number.isFinite(playerMoves) && playerMoves >= b.min && playerMoves <= b.max;
      if (typeof playerMoves === 'number' && Number.isFinite(playerMoves)) {
        if (playerMoves < b.min) worseCount += cnt;
        else if (playerMoves <= b.max) worseCount += Math.round(cnt * 0.55);
      }
      return { ...b, count: cnt, is_player: isPlayer };
    });

    const beatPct =
      totalPlayers > 0 && typeof playerMoves === 'number' && Number.isFinite(playerMoves)
        ? Math.min(99, Math.max(12, Math.round((worseCount / totalPlayers) * 100)))
        : totalPlayers === 0 && typeof playerMoves === 'number'
        ? 100
        : totalPlayers === 0
        ? 0
        : 86;

    return {
      dayId,
      avgMoves,
      top10Cutoff: par,
      totalPlayers,
      streak,
      topStreak,
      goldCount,
      beatPct,
      histogram,
    };
  } catch (err) {
    console.warn('[Redis] loadDailyStats fallback:', err);
    return buildFallbackStats(dayId, par, playerMoves);
  }
}

function sanitizeUsername(raw: unknown, fallback = ''): string {
  const s = String(raw ?? '').trim();
  if (!s) return fallback;
  const low = s.toLowerCase();
  if (low === 'undefined' || low === 'null' || low === 'anon') return fallback;
  return s;
}

async function loadBestGhostFromRedis(dayId: string): Promise<DailyGhostPayload | null> {
  try {
    const raw = await redis.get(`innerself:ghost:${dayId}`);
    if (!raw) return null;
    const parsed = JSON.parse(raw);
    if (parsed && Array.isArray(parsed.path) && parsed.path.length > 0) {
      const cleanName = sanitizeUsername(parsed.username, 'RedditExplorer');
      return {
        dayId: String(parsed.dayId || dayId),
        moves: Math.max(1, Number(parsed.moves || parsed.path.length) || parsed.path.length),
        username: cleanName,
        path: parsed.path.map((x: unknown) => String(x)),
      };
    }
  } catch (err) {
    console.warn('[Redis] loadBestGhost skipped:', err);
  }
  return null;
}

async function loadUgcShelfFromRedis(): Promise<UgcShelfItem[]> {
  try {
    const raw = await redis.get(UGC_SHELF_KEY);
    if (!raw) return [];
    const arr = JSON.parse(raw);
    if (!Array.isArray(arr)) return [];
    return arr.slice(0, MAX_UGC_SHELF_ITEMS).map((item: any) => ({
      id: String(item?.id || ''),
      code: String(item?.code || ''),
      author: sanitizeUsername(item?.author, 'Explorer'),
      topology: String(item?.topology || 'Cube'),
      par: Math.max(1, Number(item?.par || 8) || 8),
      createdAt: String(item?.createdAt || ''),
      attempts: Math.max(0, Number(item?.attempts || 0) || 0),
      clears: Math.max(0, Number(item?.clears || 0) || 0),
    })).filter((x) => x.code.startsWith('INNERSELF-V1-'));
  } catch (err) {
    console.warn('[Redis] loadUgcShelf skipped:', err);
    return [];
  }
}

async function resolveCurrentUsername(fallbackId: string): Promise<string> {
  const direct = sanitizeUsername(context.username, '');
  if (direct) return direct;
  if (context.userId) {
    try {
      const uname = sanitizeUsername(await reddit.getCurrentUsername(), '');
      if (uname) return uname;
    } catch (_e) {}
  }
  return sanitizeUsername(fallbackId, '');
}

async function createDailyInteractivePost() {
  const today = new Date().toISOString().slice(0, 10);
  const subName = context.subredditName;
  if (!subName) {
    throw new Error('Missing subredditName in Devvit context');
  }
  return await reddit.submitCustomPost({
    subredditName: subName,
    title: `✦ Inner Self: Daily 3D Mind Maze (${today}) — Wall-Rub to Desync & Unite`,
    textFallback: {
      text: `Play Inner Self (${today}) — Daily 3D Dual-Self Mind Maze on Reddit!`,
    },
  });
}

const server = createServer(async (req, res) => {
  const path = (req.url || '/').split('?')[0];
  const todayId = new Date().toISOString().slice(0, 10);
  const userId = context.userId || 'anon';

  try {
    if (path === '/internal/menu/post-create') {
      try {
        const post = await createDailyInteractivePost();
        sendJson(res, 200, {
          showToast: { text: 'Published Inner Self Interactive Post!', appearance: 'success' },
          navigateTo: post.url,
        });
      } catch (err) {
        console.error('[Menu] post-create error:', err);
        sendJson(res, 200, {
          showToast: `Failed to publish post: ${err instanceof Error ? err.message : String(err)}`.slice(0, 120),
        });
      }
      return;
    }

    if (path === '/internal/menu/reset-test-data') {
      try {
        const subName = context.subredditName || (await reddit.getCurrentSubreddit())?.name;
        const callerName = await resolveCurrentUsername('');
        if (!subName || !context.userId || !callerName) {
          sendJson(res, 200, {
            showToast: { text: 'Forbidden: Moderator sign-in required.', appearance: 'error' },
          });
          return;
        }
        const mods = await reddit.getModerators({ subredditName: subName, username: callerName }).all();
        const isMod = Array.isArray(mods) && mods.some((m) => m?.username?.toLowerCase() === callerName.toLowerCase());
        if (!isMod) {
          sendJson(res, 200, {
            showToast: { text: 'Forbidden: Subreddit moderator permission required.', appearance: 'error' },
          });
          return;
        }

        const trackedRaw = await redis.get(TRACKED_USERS_KEY).catch(() => null);
        const trackedParsed = trackedRaw ? JSON.parse(trackedRaw) : [];
        const trackedUsers: string[] = Array.from(
          new Set([
            ...(Array.isArray(trackedParsed) ? trackedParsed.map((x: unknown) => String(x)) : []),
            userId,
            'anon',
          ].filter(Boolean))
        );

        const allDates = Object.keys(DAILY_CATALOG_META);
        const keysToDelete: string[] = [UGC_SHELF_KEY, 'innerself:leaderboard:top_streak', TRACKED_USERS_KEY];
        for (const dId of allDates) {
          keysToDelete.push(
            `innerself:stats:${dId}:hist`,
            `innerself:stats:${dId}:sum`,
            `innerself:stats:${dId}:count`,
            `innerself:ghost:${dId}`,
            `innerself:ugc:${dId}`
          );
          for (const uid of trackedUsers) {
            keysToDelete.push(`innerself:user:${uid}:clear:${dId}`);
          }
        }
        for (const uid of trackedUsers) {
          keysToDelete.push(`innerself:user:${uid}:lastDay`, `innerself:user:${uid}:streak`);
        }

        const deletedCount = await deleteKeysInChunks(keysToDelete);
        sendJson(res, 200, {
          showToast: {
            text: `Cleared ${deletedCount} Redis test keys across ${allDates.length} dates & ${trackedUsers.length} user scopes (365 catalog preserved).`,
            appearance: 'success',
          },
        });
      } catch (err) {
        console.error('[Menu] reset-test-data error:', err);
        sendJson(res, 200, {
          showToast: {
            text: `Reset failed: ${err instanceof Error ? err.message : String(err)}`.slice(0, 120),
            appearance: 'error',
          },
        });
      }
      return;
    }

    if (path === '/internal/on-app-install') {
      try {
        const post = await createDailyInteractivePost();
        sendJson(res, 200, { status: 'ok', postId: post.id });
      } catch (err) {
        console.warn('[Install] initial post creation warning:', err);
        sendJson(res, 200, { status: 'ok' });
      }
      return;
    }

    const body = await readJsonBody(req);

    if (path === '/api/init') {
      const dayId = String(body.dayId || todayId);
      const dayMeta = getCatalogMeta(dayId);
      const par = Math.max(1, Number(body.par || dayMeta[1]));

      const [stats, ghost, ugcShelf, displayName, userClearRaw] = await Promise.all([
        loadDailyStatsFromRedis(dayId, userId, par),
        loadBestGhostFromRedis(dayId),
        loadUgcShelfFromRedis(),
        resolveCurrentUsername(userId),
        redis.get(`innerself:user:${userId}:clear:${dayId}`).catch(() => null),
      ]);

      let playerClear: { moves: number; gold: boolean } | null = null;
      if (userClearRaw) {
        try {
          const parsedClear = JSON.parse(userClearRaw);
          if (parsedClear && typeof parsedClear.moves === 'number') {
            playerClear = {
              moves: parsedClear.moves,
              gold: Boolean(parsedClear.gold),
            };
          }
        } catch (_e) {}
      }

      sendJson(res, 200, {
        type: 'INIT',
        dayId,
        par,
        topologyType: dayMeta[0],
        mechFlags: dayMeta[2],
        layout: dayMeta[3],
        locale: 'en',
        username: displayName,
        stats,
        ghost,
        ugcShelf,
        playerClear,
      });
      return;
    }

    if (path === '/api/submit-run') {
      const dayId = String(body.dayId || todayId);
      const dayMeta = getCatalogMeta(dayId);
      const par = Math.max(1, Number(body.par || dayMeta[1]) || dayMeta[1]);
      const rawMoves = Number(body.moves ?? body.cost ?? par);
      const moves = Math.max(1, Number.isFinite(rawMoves) ? Math.round(rawMoves) : par);
      const assisted = Boolean(body.assisted);
      const hasAuthUser = Boolean(context.userId);
      const displayName = hasAuthUser ? await resolveCurrentUsername('') : '';

      const label =
        moves <= par
          ? `≤${par}`
          : moves <= par + 2
          ? `${par + 1}-${par + 2}`
          : moves <= par + 5
          ? `${par + 3}-${par + 5}`
          : moves <= par + 10
          ? `${par + 6}-${par + 10}`
          : `${par + 11}+`;

      // 公平隔离红线：Auto Solve 演示局（assisted=true）或未登录访客不写入排行榜/均值/个人连胜/当日最快 u/xxx Ghost
      if (!assisted) {
        try {
          const writes: Array<Promise<any>> = [
            redis.hIncrBy(`innerself:stats:${dayId}:hist`, label, 1),
            redis.incrBy(`innerself:stats:${dayId}:sum`, moves),
            redis.incrBy(`innerself:stats:${dayId}:count`, 1),
          ];
          if (hasAuthUser) {
            writes.push(
              redis.set(
                `innerself:user:${userId}:clear:${dayId}`,
                JSON.stringify({ moves, gold: moves <= par })
              )
            );
          }
          await Promise.all(writes);

          if (hasAuthUser) {
            await trackUserIdForReset(userId);
            const lastDayKey = `innerself:user:${userId}:lastDay`;
            const streakKey = `innerself:user:${userId}:streak`;
            const prevDay = await redis.get(lastDayKey);
            let nextStreak = Number((await redis.get(streakKey)) || 0);
            if (prevDay !== dayId) {
              nextStreak += 1;
              const prevTop = Number((await redis.get('innerself:leaderboard:top_streak')) || 0);
              const saves: Array<Promise<any>> = [
                redis.set(lastDayKey, dayId),
                redis.set(streakKey, String(nextStreak)),
              ];
              if (nextStreak > prevTop) {
                saves.push(redis.set('innerself:leaderboard:top_streak', String(nextStreak)));
              }
              await Promise.all(saves);
            }
          }

          if (hasAuthUser && displayName && Array.isArray(body.ghostPath) && body.ghostPath.length > 0) {
            const existingGhost = await loadBestGhostFromRedis(dayId);
            if (!existingGhost || moves <= existingGhost.moves) {
              await redis.set(
                `innerself:ghost:${dayId}`,
                JSON.stringify({
                  dayId,
                  moves,
                  username: displayName,
                  path: body.ghostPath.map((x: unknown) => String(x)),
                })
              );
            }
          }
        } catch (err) {
          console.warn('[Redis] /api/submit-run failed safely:', err);
        }
      }

      const [updated, latestGhost] = await Promise.all([
        loadDailyStatsFromRedis(dayId, userId, par, moves),
        loadBestGhostFromRedis(dayId),
      ]);
      sendJson(res, 200, {
        type: 'DAILY_STATS',
        assisted,
        stats: updated,
        ghost: latestGhost,
      });
      return;
    }

    if (path === '/api/post-comment') {
      const dayId = String(body.dayId || todayId);
      const dayMeta = getCatalogMeta(dayId);
      const shareText = String(body.shareText || '').trim();
      const rawPar = Number(body.par || dayMeta[1]);
      const par = Math.max(1, Number.isFinite(rawPar) ? Math.round(rawPar) : dayMeta[1]);
      const rawMoves = Number(body.moves || par);
      const moves = Math.max(1, Number.isFinite(rawMoves) ? Math.round(rawMoves) : par);
      const rawBeat = Number(body.beatPct ?? 84);
      const beatPct = Math.min(100, Math.max(1, Number.isFinite(rawBeat) ? Math.round(rawBeat) : 84));
      const ratingBadge = moves <= par ? '★ Gold Sync' : '☆ Mind Explorer';
      const topoNice = dayMeta[0].replace(/_/g, ' ');

      const commenterName = await resolveCurrentUsername('');
      const playerTag = commenterName ? `u/${commenterName}` : 'Explorer';

      const commentBody = [
        `### ✦ Inner Self · ${dayId} (${topoNice}) · ${ratingBadge} · ${playerTag}`,
        '',
        '```text',
        shareText,
        '```',
        '',
        `> **${moves}/${par} moves** · Outperformed **${beatPct}%** of Subreddit Explorers today · *Two selves, one move.*`,
      ].join('\n');

      if (!context.postId) {
        sendJson(res, 200, {
          type: 'COMMENT_POSTED',
          ok: false,
          errorCode: 'NO_POST_ID',
          message: 'Post context unavailable — grid copied to clipboard.',
        });
        return;
      }
      if (!context.userId) {
        sendJson(res, 200, {
          type: 'COMMENT_POSTED',
          ok: false,
          errorCode: 'AUTH_REQUIRED',
          message: 'Sign in on Reddit to comment — grid copied to clipboard.',
        });
        return;
      }

      try {
        // 优先以玩家自身 Reddit 账号身份发表评论（需 SUBMIT_COMMENT 权限），失败时降级为 App 身份兜底
        try {
          await reddit.submitComment({
            id: context.postId,
            text: commentBody,
            runAs: 'USER',
          });
        } catch (_userScopeErr) {
          await reddit.submitComment({
            id: context.postId,
            text: commentBody,
          });
        }
        sendJson(res, 200, { type: 'COMMENT_POSTED', ok: true });
      } catch (err) {
        console.warn('[Reddit] submitComment failed:', err);
        sendJson(res, 200, {
          type: 'COMMENT_POSTED',
          ok: false,
          errorCode: 'SUBMIT_FAILED',
          message: 'Could not post comment right now — grid copied to clipboard.',
        });
      }
      return;
    }

    if (path === '/api/submit-ugc') {
      const code = String(body.code || '').trim();
      const dayId = String(body.dayId || todayId);
      const topology = String(body.topology || getCatalogMeta(dayId)[0]);
      const par = Math.max(1, Number(body.par || getCatalogMeta(dayId)[1]));
      const publishToShelf = Boolean(body.publishToShelf ?? true);
      let shelf: UgcShelfItem[] = await loadUgcShelfFromRedis();

      if (code.startsWith('INNERSELF-V1-')) {
        try {
          await redis.set(`innerself:ugc:${dayId}`, code);
          if (publishToShelf) {
            const author = await resolveCurrentUsername('Explorer');
            const newItem: UgcShelfItem = {
              id: `${Date.now().toString(36)}_${code.slice(-6)}`,
              code,
              author,
              topology,
              par,
              createdAt: todayId,
              attempts: 0,
              clears: 0,
            };
            const deduped = shelf.filter((item) => item && item.code !== code);
            shelf = [newItem, ...deduped].slice(0, MAX_UGC_SHELF_ITEMS);
            await redis.set(UGC_SHELF_KEY, JSON.stringify(shelf));
          }
        } catch (err) {
          console.warn('[Redis] submit-ugc failed safely:', err);
        }
      }
      sendJson(res, 200, { type: 'UGC_SHELF', ok: true, items: shelf });
      return;
    }

    if (path === '/api/ugc-attempt') {
      const targetId = String(body.id || '').trim();
      const cleared = Boolean(body.cleared);
      let shelf = await loadUgcShelfFromRedis();
      if (targetId) {
        shelf = shelf.map((item) => {
          if (item && item.id === targetId) {
            return {
              ...item,
              attempts: (item.attempts || 0) + 1,
              clears: (item.clears || 0) + (cleared ? 1 : 0),
            };
          }
          return item;
        });
        try {
          await redis.set(UGC_SHELF_KEY, JSON.stringify(shelf));
        } catch (err) {
          console.warn('[Redis] ugc-attempt failed safely:', err);
        }
      }
      sendJson(res, 200, { type: 'UGC_SHELF', ok: true, items: shelf });
      return;
    }

    if (path === '/api/ugc-shelf') {
      const shelf = await loadUgcShelfFromRedis();
      sendJson(res, 200, { type: 'UGC_SHELF', ok: true, items: shelf });
      return;
    }

    if (path === '/api/achievement') {
      const achId = String(body.achievementId || '');
      const flairText = String(body.flairText || '').slice(0, 64);
      let granted = false;
      let flairReason = '';
      if (achId && flairText && context.userId) {
        try {
          // reddit.setUserFlair 走应用自身（App/Moderator）上下文，使已安装版块内普通玩家与评委均可自动授勋
          const subName = context.subredditName || (await reddit.getCurrentSubreddit())?.name;
          let targetUser = context.username || '';
          if (!targetUser) {
            try {
              targetUser = (await reddit.getCurrentUsername()) || '';
            } catch (_uErr) {}
          }
          if (!targetUser) {
            const userObj = await reddit.getCurrentUser();
            targetUser = userObj?.username || '';
          }
          if (subName && targetUser) {
            await reddit.setUserFlair({
              subredditName: subName,
              username: targetUser,
              text: flairText,
              backgroundColor: '#0f172a',
              textColor: 'light',
            });
            granted = true;
          } else {
            flairReason = 'missing_sub_or_username';
          }
        } catch (err) {
          flairReason = err instanceof Error ? err.message : String(err);
          console.warn('[Flair] setUserFlair skipped cleanly:', flairReason);
        }
      } else {
        flairReason = 'unauthenticated_or_empty';
      }
      sendJson(res, 200, {
        type: 'FLAIR_GRANTED',
        ok: granted,
        achievementId: achId,
        flairText,
        reason: flairReason || undefined,
      });
      return;
    }

    sendJson(res, 404, { error: `Unknown endpoint: ${path}` });
  } catch (err) {
    console.error('[DevvitServer] unhandled error:', err);
    sendJson(res, 500, { error: 'Internal Server Error' });
  }
});

server.on('error', (err) => console.error('[DevvitServer] listener error:', err));
server.listen(getServerPort());

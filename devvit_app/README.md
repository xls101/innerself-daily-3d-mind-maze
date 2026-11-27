# Inner Self · Devvit Web integration

This package supplies the two Reddit entrypoints and the TypeScript Reddit/Redis server for the Godot game. See the [root overview](../README.md) for gameplay, local verification, export controls, and rights gates.

## Current test baseline

Read-only verification on 2026-11-27 confirmed earlier baseline checks; this copy is now deployed at **v0.0.9 READY/PRIVATE** on **r/innerself_cube_20_dev** (SIL OFL 1.1 Noto subsets, Level-1 Warm-Up continuous BGM + Web Audio unlock guard, and moderator-only `/internal/menu/reset-test-data` Redis cleanup menu).

## Dual entrypoints

- **default → splash.html**: DOM/SVG feed preview with topology, daily clock, Ghost/average/streak data, and explicit expansion into the game.
- **game → index.html**: single-threaded Godot 4.7.2 WebAssembly plus shell.js/shell.css.
- **Server → dist/server/index.cjs**: API routes, Redis persistence, scorecard comments, UGC shelf, and flair integration.

The splash HTML/CSS/JS total **34.36 KiB raw / 7.15 KiB local Brotli-q11**. The complete 14-file Web directory is **18.16 MiB raw / 4.46 MiB local Brotli-q11**. These are artifact calculations, not measured CDN transfers. The current minified server is **1,426,284 bytes**.

## Build and local checks

```bash
npm ci
npm run build
npm run typecheck
npx devvit bundle actor
```

Keep build-server.mjs at minify: true, sourcemap: false. Do not put compressed .br copies, maps, service.worker.js, manifest.json, or Markdown in webroot. Preserve the 14-file production contract.

## Approved test deployment

```bash
npx devvit login       # interactive account authorization: owner action/confirmation first
npm run upload        # applies HTTP gzip to version-upload JSON
npx devvit install r/innerself_cube_20_dev innerself-cube-2026@latest
```

Do not run these deployment commands merely for documentation cleanup. Plain npx devvit upload does not load the project compression preloader. The transport workaround preserves authentication and JSON contents; it is not an authentication bypass.

The moderator menu action is **Post Inner Self: Daily Mind Maze**. Clicking it creates a public interactive post, so obtain explicit owner confirmation before using it.

## Real acceptance checks still required

- Chrome DevTools on a verified North American/European network exit: actual index.wasm transfer size/content-encoding and BootMetrics T1/T2/T3.
- Ordinary, non-moderator identity: manual clear, scorecard comment/clipboard, shelf attempts/clears, and flair settings.
- Native iOS/Android Reddit App: orbit/D-Pad isolation and real long-press postcard saving.
- Auto Solve: Assisted Clear must not overwrite manual histogram, streaks, flair, or Ghost state.

A headless Chromium iOS user-agent is not a WKWebView or a physical iPhone. Keep those evidence categories separate.

## Publishing and rights

The [official event FAQ](https://redditgameofday2026.devpost.com/) explicitly says the app does not need to be published and recommends waiting until after the hackathon. Keep the test app private; do not run devvit publish automatically.

Open-source font subsets (`assets/fonts/*.ttf`) are cleared under SIL Open Font License 1.1 (`assets/fonts/OFL.txt`) and repository code under BSD-3-Clause (`LICENSE`). See [PUBLIC_RELEASE_GATE.md](../PUBLIC_RELEASE_GATE.md) for remaining external device/CDN acceptance checks before public submission.

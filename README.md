# Inner Self · Daily 3D Dual-Self Mind Maze

One move, two minds. Use walls to break symmetry and solve a fresh 3D cube puzzle every day.

A Reddit-native spatial puzzle built with **Godot 4.7.2** and **Devvit Web 0.15.6**. One directional input guides two mirrored selves; using a wall to stop one while the other advances creates the signature **Wall-Rub Phase Shift**.

## Current release status

- Read-only preflight on 2026-11-27 flagged proprietary font metadata in the inherited font subsets; this copy now replaces all three bundled `.ttf` files with verified **SIL Open Font License 1.1** subsets derived from upstream Google Noto fonts (see [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt), [`LICENSE`](LICENSE), and [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md)).
- The installed app is **v0.0.9** and remains **PRIVATE** in [r/innerself_cube_20_dev](https://www.reddit.com/r/innerself_cube_20_dev/). The [official hackathon FAQ](https://redditgameofday2026.devpost.com/) says publishing is not required and recommends waiting until after the event.
- Community visibility was checked in Microsoft Edge on **2026-11-27**: the initial state was **Private**, **2 members**. The public-change request was submitted successfully and the signed-in live page subsequently displayed **Public**. InPrivate visitor validation is still blocked by Reddit's **Too Many Requests** response; no guest-play pass or final contest submission is claimed.
- The clean **2026-11-27 / v0.0.9** interactive post is live: [Play today's cube](https://www.reddit.com/r/innerself_cube_20_dev/comments/1y6qjy3/inner_self_daily_3d_mind_maze_20261127_wallrub_to/). Before creating it, the approved moderator cleanup cleared **2562 Redis test keys across 365 dates and 2 user scopes** while preserving the frozen daily catalog; the historical 2026-11-26 test post was moderator-removed, not author-deleted.
- The public source repository is [xls101/innerself-daily-3d-mind-maze](https://github.com/xls101/innerself-daily-3d-mind-maze); source push is pending in this continuation.
- Non-moderator testing, native iOS/Android verification, production CDN measurements, demo recording/upload, and formal contest submission remain pending.
- See [PUBLIC_RELEASE_GATE.md](PUBLIC_RELEASE_GATE.md) for the exact remaining external acceptance gates before public push or Devpost submission.

## The daily game

- **Shared daily challenge:** a frozen 365-entry calendar catalog, from 2026-11-24 through 2027-11-23, covering 15 solid cube, tower, and cuboid topologies. Daily rollover is at **00:00 UTC**.
- **Clear input separation:** dragging/pinching orbits the 3D view; the four-button D-Pad drives movement.
- **Fast onboarding:** a three-move warm-up, an explicit skip button, unlimited undo, and a visible Phase Shift response.
- **Mixed mechanics:** gravity plates, latched switches, laser gates, and pushable crates.
- **Reddit social loops:** fastest manual Ghost paths, move histograms, spoiler-free scorecard comments, community challenge seeds/shelf, and achievement flair.
- **Assisted demos:** Auto Solve is labeled Assisted Clear and is designed to stay out of manual rankings, streaks, achievements, and Ghost records.
- **Sharing:** portrait 1080×1440 Mind Postcards, desktop PNG download, and a mobile long-press preview. Native Reddit-app saving still needs device verification.

## Architecture

```text
Reddit feed post
  └─ default entrypoint: splash.html / splash.css / splash.js
       ├─ lightweight DOM/SVG preview + live API data
       └─ requestExpandedMode(event, "game")
            └─ game entrypoint: index.html
                 ├─ single-threaded Godot WebAssembly + WebGL2
                 ├─ shell.js / shell.css bridge + boot telemetry
                 └─ TypeScript server → Devvit Redis + Reddit APIs
```

The Web export uses the supplied **single-threaded custom template** with thread support and PWA disabled. The game avoids a SharedArrayBuffer requirement, uses direct JavaScriptBridge interfaces, and keeps Web MSAA disabled. The server build retains **minify: true** and **sourcemap: false**.

## Measured artifact budget

These are **offline Brotli quality-11 calculations**, not production CDN transferred-byte measurements. The native-client checks must verify content-encoding and actual cold/warm loads separately.

| Artifact | Raw | Local Brotli-q11 |
|---|---:|---:|
| All 14 production Web files | 18.16 MiB | 4.46 MiB |
| Three splash files | 34.36 KiB | 7.15 KiB |
| index.wasm | 16.34 MiB | 3.35 MiB |
| Minified server | 1,426,284 bytes / 1.36 MiB | Not a client asset |

Do not add .br files, source maps, service.worker.js, manifest.json, or documentation to devvit_app/webroot. The approved runtime directory has exactly 14 files.

## Prerequisites and quick start

- Godot **4.7.2** with the included single-threaded Web export template.
- Node.js **24+**; the current environment was checked with Node 26.13.1.
- Devvit CLI **0.15.6**; the lockfile pins the current JavaScript dependencies.

```bash
npm install --global devvit@0.15.6
cd devvit_app
npm ci
npm run typecheck
```

Open project.godot in Godot 4.7.2 to inspect or run the source. Do not regenerate the sealed catalog or replace the production Web export just to update documentation.

## Local checks

```bash
# Run from the repository root; this is a local regression suite, not phone/CDN proof.
godot --headless --path . --script res://tests/verify_hackathon_e2e.gd

cd devvit_app
npm run typecheck
```

The supplied baseline reports 365/365 catalog/geometry verification, seven E2E checks, font-coverage checks, and API guest/assisted cases. Current preflight independently checked catalog count, topology names, artifact sizes, configuration, and deployed installation metadata. This continuation also ran the Godot 4.7.2 local/headless regression suite: all **8** checks passed in the local Devvit protocol simulator. These are not native-device or overseas-CDN checks.

The design_and_verify_hackathon test is a **catalog-writing tool**. Do not run it against the sealed data without an explicitly approved regeneration. Historical migration generators are excluded from the public candidate because they depend on external private projects and can write to reference directories.

## Controlled export and deployment

Raw exports stay in ignored builds/ directories. Only replace production assets after an approved bug/asset change and a complete regression run.

```bash
mkdir -p builds/web
touch builds/.gdignore
godot --headless --path . --export-release Web builds/web/index.html
# Review the raw export. Copy only the approved runtime files; never copy the folder blindly.

cd devvit_app
npm run build
npm run typecheck
npx devvit bundle actor
npm run upload
npx devvit install r/innerself_cube_20_dev innerself-cube-2026@latest
```

**Use npm run upload, not plain npx devvit upload.** The project upload command loads a transport-only gzip preloader for AppVersion/Create. In a measured deployment test, the JSON request shrank from 7,751,632 to 833,310 bytes and succeeded without changing authentication. Minifying the server remains important, but minification alone was not the verified transport fix.

Every upload normally advances the Devvit version; the package.json version is a separate npm metadata value. Commands above are workflow references, not new upload/install actions taken during this preflight.

Do not run devvit publish for hackathon eligibility. Obtain owner approval before account login, a new public test post, source push, scorecard/UGC publication, or formal submission.

## Core source navigation

| Path | Purpose |
|---|---|
| project.godot / export_presets.cfg | Godot startup, renderer, portable export presets |
| scenes/daily_mind_maze.tscn | Daily-game scene |
| scripts/puzzle_core.gd | Movement, undo, solver and win rules |
| scripts/cube_mesh_builder.gd | 3D geometry |
| scripts/web_bridge.gd | Typed JavaScript/host bridge |
| scripts/postcard_generator.gd | Portrait result card |
| data/daily_365_catalog.json | Sealed daily calendar data |
| devvit_app/src/server.ts | Reddit/Redis API routes |
| devvit_app/src/splash.ts | Feed-preview client |
| devvit_app/devvit-upload-gzip.mjs | Version-upload compression only |
| tools/custom_web_nothreads_release.zip | Single-threaded export template |
| tests/verify_hackathon_e2e.gd | Seven local regression scenarios |

## Rights and release gates

The repository includes a root **BSD-3-Clause** [`LICENSE`](LICENSE), font attribution in [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md), and **SIL OFL 1.1** font license notices in [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt). This source-license documentation does not replace the external runtime and submission checks in [PUBLIC_RELEASE_GATE.md](PUBLIC_RELEASE_GATE.md).

Hackathon submission materials remain private working documents and are intentionally excluded from the public source candidate.

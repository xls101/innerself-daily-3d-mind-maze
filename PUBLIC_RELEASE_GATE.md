# Public release gate — open-source assets cleared; external runtime checks pending

This file tracks release gates for the Hackathon repository (`InnerSelf_Hackathon_2026`). No public source push, Reddit announcement, or Devpost final submit has been executed here.

## Resolved: Font and repository license clearance

All three previously embedded desktop system font subsets (`Hiragino Sans GB W3`, `Arial Unicode MS`, `Apple Symbols`) have been replaced inside this Hackathon copy with redistributable **SIL Open Font License 1.1** subsets derived from upstream Google Noto fonts:

| Asset | New Open-Source Upstream | Copyright Notice | Local License File |
|---|---|---|---|
| `assets/fonts/ui_font.ttf` | `Noto Sans SC` (SIL OFL 1.1) | Copyright 2014-2021 Adobe | `assets/fonts/OFL.txt` |
| `assets/fonts/ui_symbols.ttf` | `Noto Sans Symbols` / `Symbols 2` (SIL OFL 1.1) | Copyright 2022 The Noto Project Authors | `assets/fonts/OFL.txt` |
| `assets/fonts/ui_gear_sym.ttf` | `Noto Emoji` (SIL OFL 1.1) | Copyright 2013 Google LLC | `assets/fonts/OFL.txt` |

- Modified font `name` tables preserve attribution & SIL OFL 1.1 URL (`https://scripts.sil.org/OFL`) without using any Reserved Font Name.
- Root [`LICENSE`](LICENSE) (`BSD-3-Clause`) and [`THIRD_PARTY_LICENSES.md`](THIRD_PARTY_LICENSES.md) have been added cleanly, keeping `devvit_app/webroot/` untouched (`*.md` excluded by `export_presets.cfg`, while `assets/fonts/OFL.txt` travels cleanly inside the exported `.pck` to satisfy OFL Condition 2).
- The three protected reference directories (`InnerSelf_V7_Cube3D`, `InnerSelf_可修改完整工程`, `/Applications/内心深处的我终版.app`) remain completely unmodified.

## Latest verified continuation state — 2026-11-27

- The installed app listing shows **0.0.9** in `r/innerself_cube_20_dev`; this continuation has not rebuilt, uploaded, installed, or published a new app version.
- Community insights show **2 members**. The request to change to Public was submitted successfully; Reddit displayed “We will contact you” and said most reviews are completed within 24 hours via moderator mail. The signed-in live post subsequently displayed **Public** in the community panel. InPrivate guest validation hit reCAPTCHA and subsequently **Too Many Requests**; guest access is not claimed as passed.
- Local TypeScript typecheck passes. The Godot 4.7.2 local/headless regression suite independently passes **all 8 checks** (local protocol simulator only, not production CDN or native-device proof). The three protected reference directories and all **14** `devvit_app/webroot/` files match the saved SHA-256 baseline without changes.
- Existing English voiceover is verified at **55.2 seconds**, MP3, 48 kHz, stereo. It is an audio track only, not a completed or uploaded demo video.

## Remaining external acceptance & submission gates (require owner accounts / real phones)

- New interactive post under **v0.0.9**: [2026-11-27 clean daily post](https://www.reddit.com/r/innerself_cube_20_dev/comments/1y6qjy3/inner_self_daily_3d_mind_maze_20261127_wallrub_to/) is published. Approved Redis reset succeeded (2562 keys, 365 dates, 2 user scopes; catalog preserved), and the old test post was moderator-removed.
- Overseas Chrome CDN timing/encoding: pending real measurement (`T1`/`T2`/`T3` + `index.wasm` `Transferred` bytes).
- Non-moderator Redditor account and native iOS/Android Reddit App checks: pending real device verification (`post-comment`, `setUserFlair` / mod flair settings, `UGC Shelf`, iOS long-press save).
- GitHub repository: [xls101/innerself-daily-3d-mind-maze](https://github.com/xls101/innerself-daily-3d-mind-maze) created Public and empty. Push is in progress; do not claim source availability until verified.
- Demo video (`<= 60s` on YouTube / Vimeo / supported host): pending live recording & upload.
- Devpost form, official Feedback form, and `r/Devvit` Helpers post: pending owner submission.
- `Best Ported Daily Game` claim: excluded unless owner supplies verifiable public pre-release proof.

## Publishing note

Per the official event FAQ (`https://redditgameofday2026.devpost.com/`), publishing the Devvit app (`devvit publish`) is **not** required for judging and is recommended after the event ends. Keep the app in `READY / PRIVATE` test installation state until after judging.

# Public release gate — open-source assets & live deliverables synced; external device caveats noted

This file tracks release gates for the Hackathon repository (`InnerSelf_Hackathon_2026`). Source code, documentation, live interactive Reddit post (`v0.0.9`, kept `PRIVATE` per Hackathon FAQ), YouTube demo (`58s`, `Public`), official Feedback response, and `r/Devvit` Helpers guide are published and verified below.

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
- Existing English voiceover (**55.2 seconds**, MP3, 48 kHz, stereo) is muxed with a clean-window live capture and burned-in SIL OFL Noto subtitles into the **58.17s** `1920×1080` demo video published **Public** at [https://youtu.be/mtLloEvrQAE](https://youtu.be/mtLloEvrQAE).

## Release status & remaining external device caveats

- Clean interactive post under **v0.0.9** (kept **PRIVATE** per Hackathon FAQ): [Play today's cube](https://www.reddit.com/r/innerself_cube_20_dev/comments/1y6qjy3/inner_self_daily_3d_mind_maze_20261127_wallrub_to/) is live. Approved Redis reset succeeded (`2562` keys, `365` dates, `2` user scopes; catalog preserved), and the historical 2026-11-26 test post was moderator-removed.
- Live runtime verification (2026-11-30 desktop Edge session): cold boot `T1 = 47,316 ms`, `T2 = 5,844 ms`, `T3 = 0 ms`, `Total = 53,160 ms`; `index.wasm` `17,148,395` transferred / `17,138,600` resource bytes (`HTTP 200`, `contentEncodingHeaderPresent: false`); `Console count: 0` (`1` page error logged). Live `2026-11-30` (`Tower_3x3x7 · Par 14`) manual Gold Clear (`14/14` moves, `0` undos), scorecard comment + flair (`★ Zero-Undo Gold Resonance`), and 3-move UGC shelf entry (`Cube_3x3 · Par 3`) verified.
- GitHub repository: [xls101/innerself-daily-3d-mind-maze](https://github.com/xls101/innerself-daily-3d-mind-maze) is **Public** on `main` (`BSD-3-Clause` + `SIL OFL 1.1` font licenses).
- Demo video (`<= 60s`, **Public**): [https://youtu.be/mtLloEvrQAE](https://youtu.be/mtLloEvrQAE) (`58.17s`, `1920×1080`, English narration & subtitles).
- Official Feedback form & `r/Devvit` Helpers guide: Feedback receipt captured and [r/Devvit Godot 4.7.2 Web guide](https://www.reddit.com/r/Devvit/comments/1y6tr64/guide_shipping_a_godot_472_3d_game_on_devvit_web/) published; Devpost submission page (`Inner Self: Daily 3D Mind Maze`) updated for final submission.
- **Unverified external environments (kept transparent)**: non-moderator Redditor account runtime checks, native iOS/Android Reddit App device checks, and overseas CDN edge encoding measurements have not been independently exercised outside the developer desktop environment; unauthenticated InPrivate Reddit requests hit Reddit's anti-bot gate (`Too Many Requests` / `Prove your humanity`).
- `Best Ported Daily Game` claim: excluded (`No`), because this is an original Devvit Hackathon build.

## Publishing note

Per the official event FAQ (`https://redditgameofday2026.devpost.com/`), publishing the Devvit app (`devvit publish`) is **not** required for judging and is recommended after the event ends. Keep the app in `READY / PRIVATE` test installation state until after judging.

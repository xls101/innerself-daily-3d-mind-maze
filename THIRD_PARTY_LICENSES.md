# Third-Party Licenses & Font Attributions

All source code authored for **Inner Self · Daily 3D Dual-Self Mind Maze** in this repository is licensed under the repository [LICENSE](LICENSE) (`BSD-3-Clause`, aligned with `devvit_app/package.json`). Third-party fonts, runtime engines, and SDK packages remain under their respective open-source licenses:

## 1. Bundled UI Font Subsets (`assets/fonts/`) — SIL Open Font License 1.1
Previously inherited proprietary desktop font subsets were replaced in the Hackathon copy (`InnerSelf_Hackathon_2026`) with redistributable open-source subsets derived from Google Noto fonts. Full copyright statements and the complete SIL OFL 1.1 text are bundled directly at [`assets/fonts/OFL.txt`](assets/fonts/OFL.txt):

| Local Subset Asset | Upstream SIL OFL 1.1 Source | Copyright Notice | Modified Family Name |
|---|---|---|---|
| `assets/fonts/ui_font.ttf` | `Noto Sans SC` | Copyright 2014-2021 Adobe (with Reserved Font Name 'Source') | `InnerSelf Sans Subset (Noto Sans SC)` |
| `assets/fonts/ui_symbols.ttf` | `Noto Sans Symbols` / `Noto Sans Symbols 2` | Copyright 2022 The Noto Project Authors | `InnerSelf Symbols Subset (Noto Symbols)` |
| `assets/fonts/ui_gear_sym.ttf` | `Noto Emoji` | Copyright 2013 Google LLC | `InnerSelf UI Icons Subset (Noto Emoji)` |

## 2. Game Engine & Export Template
- **Godot Engine `4.7.2`** (`tools/custom_web_nothreads_release.zip` single-threaded Web export template): MIT License (`https://godotengine.org/license/`).

## 3. Reddit Devvit Web SDK
- **`@devvit/public-api@0.15.6`**, **`@devvit/client@0.15.6`**: BSD-3-Clause License (installed via `devvit_app/package-lock.json`).

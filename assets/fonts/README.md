# Fonts

Both fonts are under the SIL Open Font License 1.1 (OFL.txt), which allows bundling them in the game.

| File | Font | Copyright | Used for |
|---|---|---|---|
| `jacquard12.ttf` | Jacquard 12 | Copyright 2023 The Soft Type Project Authors (https://github.com/scfried/soft-type-jacquard) | Titles, tabs and banners (pixel blackletter) |
| `dotgothic16.ttf` | DotGothic16 | Copyright 2020 The DotGothic16 Project Authors (https://github.com/fontworks-fonts/DotGothic16/) | Source of the bold cut below (not used directly). Cut down to Latin, punctuation, arrows and symbols with `pyftsubset` to keep the APK small. |
| `dotgothic16_bold.ttf` | DotGothic16, bold cut (renamed "DotGothic16 Knightly Bold") | Same as DotGothic16; a Modified Version under the same license | Everything else. Made from `dotgothic16.ttf` by `tools/art/bold_font.py`: dots joined, strokes thickened. |

Downloaded from Google Fonts.

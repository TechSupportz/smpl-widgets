# App Store Creative Assets Source

HTML generator and assets for Apple's App Store creative placements:

- `../product-page-header.png` — **Product Page Header** (`21:9`, `3840×1646`, RGB PNG without alpha; Art Safe Area `1646×661` at `x: 1097, y: 493`)
- `../search-results.png` — **Search Results** (`3:2`, `3840×2560`, RGB PNG without alpha; Art Safe Area `2168×1030` at `x: 836, y: 765`)

## Files

- `extract-widgets.py` — Extracts crisp rounded widget tiles from `appstore/screenshots/source/assets/raw/` into `assets/widgets/`.
- `gen-creative.py` — Generates standalone HTML files in `html/`, renders at native resolution via headless Google Chrome, and saves RGB-only (alpha-free) PNGs.
- `html/` — Generated slide HTML files using relative paths (`../assets/...` and `../../../screenshots/source/assets/dev/...`).

## Re-rendering

```bash
python3 extract-widgets.py
python3 gen-creative.py
# Optional safe-area verification previews:
python3 gen-creative.py --debug-dir /tmp/creative-debug
```

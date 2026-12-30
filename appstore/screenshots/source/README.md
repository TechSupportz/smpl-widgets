# App Store Screenshot Source

HTML generator and assets for the `smpl. widgets` App Store screenshots (`iphone-6.3/` at `1206×2622` and `ipad-13/` at `2064×2752`).

## Files

- `gen.py` — Generates the slide HTML files in `html/` and renders PNGs via headless Google Chrome.
- `prep.py` — Composites raw device captures from `assets/raw/` into Apple's official iPhone 17 Pro Silver and iPad Pro 13" (M5) Silver bezels in `assets/bezel/`, writing composited PNGs to `assets/dev/`.
- `export-symbols.swift` — Exports the filled SF Symbol PNGs used above each slide's heading into `assets/sym/`.
- `html/` — Generated slide HTML files using relative paths (`../assets/...`), ready to open directly in a browser.

## Re-rendering

Requires Python 3 with `pillow` and `numpy`, Google Chrome, and `/Library/Fonts/SF-Pro.ttf`.

```bash
# Composite raw captures into Apple device bezels
python3 prep.py

# Render all iPhone 6.3" screenshots (1206x2622)
python3 gen.py --device iphone

# Render specific slides for iPhone and iPad
python3 gen.py --device all 06-photos 07-appearance
```

## No pricing in screenshots

App Review rejects any price reference in screenshots (Guideline 2.3.7), including "free", "pay once" and "no subscription", and including text inside the device captures. The old `08-unlock` slide is kept in `retired/` for this reason; do not upload it.

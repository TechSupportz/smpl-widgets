#!/usr/bin/env python3
"""Generate App Store Product Page Header (21:9) and Search Results (3:2) creative assets.

Follows Apple's official App Store creative assets specifications:
- Product page header: 3840x1646 PNG (RGB, no alpha), safe area 1646x661 at (1097, 493)
- Search results:      3840x2560 PNG (RGB, no alpha), safe area 2168x1030 at (836, 765)
"""

import argparse
import os
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parent
CREATIVE_DIR = ROOT.parent
HTML_DIR = ROOT / "html"
BG_DIR = ROOT / "assets" / "bg"
WIDGETS_REL = "../assets/widgets"
DEV_REL = "../../../screenshots/source/assets/dev"

CH = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
IRI = Path(os.path.expanduser("~/Pictures/Wallpapers/Halogen-wallpapers-named"))

HEADER_SPEC = {
	"name": "product-page-header",
	"size": (3840, 1646),
	"safe": (1097, 493, 1646, 661),
	"bg": ("iri1", 0.42, 0.46, 1.0, False, False),
}

SEARCH_SPEC = {
	"name": "search-results",
	"size": (3840, 2560),
	"safe": (836, 765, 2168, 1030),
	"bg": ("iri1", 0.50, 0.48, 1.0, False, True),
}


def make_bg(spec):
	BG_DIR.mkdir(parents=True, exist_ok=True)
	W, H = spec["size"]
	out = BG_DIR / f"{spec['name']}-bg.jpg"
	f, cx, cy, z, rot, flip = spec["bg"]
	src = IRI / f"{f}.jpg"
	if src.exists():
		im = Image.open(src).convert("RGB")
		if rot:
			im = im.transpose(Image.Transpose.ROTATE_90)
		if flip:
			im = ImageOps.mirror(im)
		iw, ih = im.size
		ch = ih / z
		cw = ch * W / H
		if cw > iw:
			cw = iw
			ch = cw * H / W
		x = min(max(cx * iw - cw / 2, 0), iw - cw)
		y = min(max(cy * ih - ch / 2, 0), ih - ch)
		im.crop((round(x), round(y), round(x + cw), round(y + ch))).resize(
			(W, H), Image.Resampling.LANCZOS
		).save(out, quality=95)
	elif not out.exists():
		raise FileNotFoundError(f"Missing wallpaper source {src} and cached {out}")
	return f"../assets/bg/{out.name}"


def widget_tile(src, cx, cy, w, h=None, rot=0, z=10, cls="w-hero", opacity=1.0):
	if h is None:
		h = w
	op = f"opacity:{opacity};" if opacity < 1.0 else ""
	return (
		f'<img class="{cls}" src="{WIDGETS_REL}/{src}" '
		f'style="left:{cx - w / 2:.0f}px;top:{cy - h / 2:.0f}px;width:{w}px;height:{h}px;'
		f'transform:rotate({rot}deg);z-index:{z};{op}">'
	)


def phone(src, cx, top, w, rot=0, z=10):
	h = round(w * 2760 / 1350)
	return (
		f'<img class="ph" src="{DEV_REL}/{src}" '
		f'style="left:{cx - w / 2:.0f}px;top:{top}px;width:{w}px;height:{h}px;'
		f'transform:rotate({rot}deg);z-index:{z}">'
	)


def build_header_html(bg_rel):
	W, H = HEADER_SPEC["size"]

	# Single disciplined horizontal strip of real widgets (all 0 deg, uniform 360px height, 36px gaps).
	# Central 4 hero widgets sit strictly inside the 1646x661 Art Safe Area (x: 1097..2743, y: 493..1154).
	# Flanking auxiliary widgets extend along the exact same baseline and fade softly toward the 21:9 edges,
	# leaving the top and bottom pure, calm iridescent space for Apple's overlaid title/icon/Get UI.
	h = 360
	gap = 36
	top = 716  # headline ~526..618, widgets 716..1076 (all strictly within y: 493..1154)

	def row_tile(src, x, w, cls="w-hero", z=20):
		return (
			f'<img class="{cls}" src="{WIDGETS_REL}/{src}" '
			f'style="left:{x}px;top:{top}px;width:{w}px;height:{h}px;z-index:{z}">'
		)

	# Center 4 widgets: total width = 4*360 + 3*36 = 1548px -> x0 = (3840 - 1548) / 2 = 1146
	x_c0 = 1146
	x_c1 = x_c0 + h + gap  # 1542
	x_c2 = x_c1 + h + gap  # 1938
	x_c3 = x_c2 + h + gap  # 2334  (ends at 2694, strictly inside 1097..2743)

	hero = "".join([
		row_tile("cal-light.png", x_c0, h),
		row_tile("weather-light.png", x_c1, h),
		row_tile("countdown-67-dark.png", x_c2, h),
		row_tile("month-light.png", x_c3, h),
	])

	# Left flank on exact same baseline & gutter, softly masked toward left edge
	med_w = round(h * 1041 / 486)  # 771
	x_l1 = x_c0 - gap - med_w      # 339
	x_l0 = x_l1 - gap - h          # -57 (bleeds cleanly off left edge)

	# Right flank on exact same baseline & gutter, softly masked toward right edge
	x_r1 = x_c3 + h + gap          # 2730
	x_r2 = x_r1 + h + gap          # 3126
	x_r3 = x_r2 + h + gap          # 3522 (bleeds cleanly off right edge)

	flanks = "".join([
		row_tile("photo-ferrari.png", x_l0, h, cls="w-flank", z=10),
		row_tile("events-med-light.png", x_l1, med_w, cls="w-flank", z=10),
		row_tile("events-small-dark.png", x_r1, h, cls="w-flank", z=10),
		row_tile("quote-light.png", x_r2, h, cls="w-flank", z=10),
		row_tile("countdown-12-light.png", x_r3, h, cls="w-flank", z=10),
	])

	return f"""<!doctype html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:SFX;src:url(file:///Library/Fonts/SF-Pro.ttf);font-stretch:30% 150%;font-weight:1 1000}}
*{{margin:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;overflow:hidden;position:relative;font-family:SFX;color:#141414;
background:
  radial-gradient(58% 76% at 50% 48%,rgba(255,255,255,.80) 0%,rgba(255,255,255,.48) 54%,rgba(255,255,255,.18) 100%),
  linear-gradient(180deg,rgba(255,255,255,.42) 0%,rgba(255,255,255,0) 44%,rgba(255,255,255,.38) 100%),
  url({bg_rel}) center/cover,#ECECEC}}
.head{{position:absolute;left:1097px;width:1646px;top:542px;text-align:center;z-index:50}}
.head h1{{font-size:84px;font-weight:620;font-stretch:150%;line-height:1.08;letter-spacing:-0.015em;color:#141414}}
.flanks{{position:absolute;inset:0;z-index:10;
  -webkit-mask-image:linear-gradient(90deg,rgba(0,0,0,0) 0%,rgba(0,0,0,.48) 14%,rgba(0,0,0,.78) 28%,rgba(0,0,0,.78) 72%,rgba(0,0,0,.48) 86%,rgba(0,0,0,0) 100%);
  mask-image:linear-gradient(90deg,rgba(0,0,0,0) 0%,rgba(0,0,0,.48) 14%,rgba(0,0,0,.78) 28%,rgba(0,0,0,.78) 72%,rgba(0,0,0,.48) 86%,rgba(0,0,0,0) 100%)}}
.w-hero{{position:absolute;filter:drop-shadow(0 24px 44px rgba(20,30,60,.16)) drop-shadow(0 4px 12px rgba(20,30,60,.08))}}
.w-flank{{position:absolute;filter:drop-shadow(0 18px 34px rgba(20,30,60,.11)) drop-shadow(0 4px 10px rgba(20,30,60,.06))}}
</style></head><body>
<div class="flanks">{flanks}</div>
<div class="head"><h1>Widgets without the work.</h1></div>
{hero}
</body></html>"""


def build_search_html(bg_rel):
	W, H = SEARCH_SPEC["size"]

	# Art Safe Area: x 836..3004 (2168px), y 765..1795 (1030px)
	# Two-line headline fills the top of the safe area (glyphs y: 766..1099, the highest it can go), clear of the phones below.
	# 3 hero phones start at y: 1255 and bleed off the bottom edge, showcasing real home screens.
	# 2 flanking phones extend gracefully into left/right auxiliary areas for full 3:2 card presentation.
	phones = "".join([
		phone("countdown-dark.png", 580, 1430, 585, rot=-10, z=1),
		phone("orange.png", 3260, 1430, 585, rot=10, z=1),
		phone("pink.png", 1235, 1310, 645, rot=-4.5, z=2),
		phone("navy.png", 2605, 1310, 645, rot=4.5, z=2),
		phone("blue.png", 1920, 1255, 695, rot=0, z=4),
	])

	# Subtle oversized tonal widget backdrop along top auxiliary edge (echoing .github/banner.png)
	top_aux = "".join([
		widget_tile("quote-light.png", 440, 150, 740, 740, rot=0, z=1, cls="w-veil", opacity=0.34),
		widget_tile("month-light.png", 1320, 110, 740, 740, rot=0, z=1, cls="w-veil", opacity=0.30),
		widget_tile("events-med-light.png", 2520, 110, 1480, 690, rot=0, z=1, cls="w-veil", opacity=0.30),
		widget_tile("weather-light.png", 3580, 230, 720, 720, rot=0, z=1, cls="w-veil", opacity=0.34),
	])

	return f"""<!doctype html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:SFX;src:url(file:///Library/Fonts/SF-Pro.ttf);font-stretch:30% 150%;font-weight:1 1000}}
*{{margin:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;overflow:hidden;position:relative;font-family:SFX;color:#141414;
background:
  linear-gradient(180deg,rgba(255,255,255,.72) 0%,rgba(255,255,255,.46) 36%,rgba(255,255,255,.08) 66%,rgba(255,255,255,0) 88%),
  url({bg_rel}) center/cover,#ECECEC}}
.veil-wrap{{position:absolute;inset:0;z-index:1;-webkit-mask-image:linear-gradient(180deg,rgba(0,0,0,.95) 0%,rgba(0,0,0,.45) 18%,rgba(0,0,0,0) 34%);mask-image:linear-gradient(180deg,rgba(0,0,0,.95) 0%,rgba(0,0,0,.45) 18%,rgba(0,0,0,0) 34%)}}
.w-veil{{position:absolute;filter:drop-shadow(0 16px 36px rgba(20,30,60,.08))}}
.head{{position:absolute;left:836px;width:2168px;top:742px;text-align:center;z-index:50}}
.head h1{{font-size:168px;font-weight:620;font-stretch:150%;line-height:1.06;letter-spacing:-0.015em;color:#141414}}
.ph{{position:absolute;filter:drop-shadow(0 46px 68px rgba(20,30,60,.24)) drop-shadow(0 10px 22px rgba(20,30,60,.12))}}
</style></head><body>
<div class="veil-wrap">{top_aux}</div>
<div class="head"><h1>Minimal home<br>screen widgets.</h1></div>
{phones}
</body></html>"""


def render_asset(spec, html, debug_dir=None):
	W, H = spec["size"]
	HTML_DIR.mkdir(parents=True, exist_ok=True)
	CREATIVE_DIR.mkdir(parents=True, exist_ok=True)

	html_path = HTML_DIR / f"{spec['name']}.html"
	html_path.write_text(html, encoding="utf-8")

	raw_png = Path(f"/tmp/{spec['name']}-raw.png")
	subprocess.run(
		[
			CH,
			"--headless=new",
			"--allow-file-access-from-files",
			"--hide-scrollbars",
			"--force-device-scale-factor=1",
			f"--window-size={W},{H}",
			f"--screenshot={raw_png}",
			html_path.as_uri(),
		],
		check=True,
		stderr=subprocess.DEVNULL,
		stdout=subprocess.DEVNULL,
	)

	# Apple creative asset spec: PNG MUST have NO alpha channel / transparency (RGB only).
	im = Image.open(raw_png).convert("RGB")
	assert im.size == (W, H), f"Expected {(W, H)}, got {im.size}"
	out_png = CREATIVE_DIR / f"{spec['name']}.png"
	im.save(out_png, format="PNG", optimize=True)
	raw_png.unlink(missing_ok=True)
	print(f"rendered {out_png} ({im.size}, mode={im.mode})")

	if debug_dir is not None:
		debug_dir = Path(debug_dir)
		debug_dir.mkdir(parents=True, exist_ok=True)
		dbg = im.copy()
		draw = ImageDraw.Draw(dbg)
		sx, sy, sw, sh = spec["safe"]
		draw.rectangle((sx, sy, sx + sw - 1, sy + sh - 1), outline=(255, 45, 85), width=8)
		dbg.thumbnail((1600, 1600), Image.Resampling.LANCZOS)
		dbg_path = debug_dir / f"{spec['name']}-safezone.png"
		dbg.save(dbg_path)
		print(f"debug safe-area overlay: {dbg_path}")


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--debug-dir", default=None, help="Optional dir for safe-zone overlay previews")
	parser.add_argument("--only", choices=[HEADER_SPEC["name"], SEARCH_SPEC["name"]], default=None)
	args = parser.parse_args()

	for spec, build in ((HEADER_SPEC, build_header_html), (SEARCH_SPEC, build_search_html)):
		if args.only in (None, spec["name"]):
			render_asset(spec, build(make_bg(spec)), args.debug_dir)


if __name__ == "__main__":
	main()

#!/usr/bin/env python3
"""Generate App Store screenshot HTML pages and render PNGs via headless Chrome.

Usage:
    python gen.py [--device iphone|ipad|all] [slide-name ...]
"""

import argparse
import os
import subprocess
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent
ASSETS = ROOT / "assets"
DEV = ASSETS / "dev"
BG_DIR = ASSETS / "bg"
HTML_DIR = ROOT / "html"
SCREENSHOTS_DIR = ROOT.parent

CH = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
IRI = Path(os.path.expanduser("~/Pictures/Wallpapers/Halogen-wallpapers-named"))

IPHONE_SIZE = (1206, 2622)
IPHONE_OUT = SCREENSHOTS_DIR / "iphone-6.3"
IPAD_SIZE = (2064, 2752)
IPAD_OUT = SCREENSHOTS_DIR / "ipad-13"


def phone(src, cx, top, w, rot=0, z=1, shadow=True, origin="50% 50%"):
	h = round(w * 2760 / 1350)
	return (
		f'<img class="ph" src="../assets/dev/{src}" '
		f'style="left:{cx - w / 2:.0f}px;top:{top}px;width:{w}px;height:{h}px;'
		f'transform-origin:{origin};transform:rotate({rot}deg);z-index:{z}">'
	)


def tabletL(src, cx, top, w, rot=0, z=1):
	h = round(w * 2300 / 3000)
	return (
		f'<img class="ph" src="../assets/dev/{src}" '
		f'style="left:{cx - w / 2:.0f}px;top:{top}px;width:{w}px;height:{h}px;'
		f'transform:rotate({rot}deg);z-index:{z}">'
	)


def page(W, H, inner, head, sub=None, icon=False, htop=None, bg=None, sym=None):
	s = W / 1320 if W < H * 0.6 else W / 1900
	hs = round(104 * s)
	ss = round(44 * s)
	htop = htop if htop is not None else round((150 if sym else 230) * s)
	ic = (
		f'<img class="icon" src="../assets/icon.png" '
		f'style="width:{round(300 * s)}px;height:{round(300 * s)}px;border-radius:{round(68 * s)}px">'
		if icon
		else ""
	)
	sy = (
		f'<img class="sym" src="../assets/sym/{sym}.png" '
		f'style="height:{round(118 * s)}px;margin:0 auto {round(34 * s)}px">'
		if sym
		else ""
	)
	sb = f'<p style="font-size:{ss}px;margin-top:{round(30 * s)}px">{sub}</p>' if sub else ""
	return f"""<!doctype html><html><head><meta charset="utf-8"><style>
@font-face{{font-family:SFX;src:url(file:///Library/Fonts/SF-Pro.ttf);font-stretch:30% 150%;font-weight:1 1000}}
*{{margin:0;box-sizing:border-box}}
body{{width:{W}px;height:{H}px;overflow:hidden;position:relative;font-family:SFX;color:#141414;
background:linear-gradient(180deg,rgba(255,255,255,.62) 0%,rgba(255,255,255,.38) 22%,rgba(255,255,255,.08) 45%,rgba(255,255,255,0) 60%),url({bg}) center/cover,#ECECEC}}
.head{{position:absolute;left:0;right:0;top:{htop}px;text-align:center;z-index:50;padding:0 {round(60 * s)}px}}
.head h1{{font-size:{hs}px;font-weight:620;font-stretch:150%;line-height:1.06;letter-spacing:-0.01em}}
.head p{{font-weight:500;color:#4A4F5C;line-height:1.3}}
.sym{{display:block}}
.icon{{display:block;margin:0 auto {round(56 * s)}px;box-shadow:0 {round(20 * s)}px {round(50 * s)}px rgba(0,0,0,.12)}}
.ph{{position:absolute;filter:drop-shadow(0 {round(36 * s)}px {round(50 * s)}px rgba(20,30,60,.22)) drop-shadow(0 {round(6 * s)}px {round(12 * s)}px rgba(20,30,60,.12))}}
</style></head><body><div class="head">{ic}{sy}<h1>{head}</h1>{sb}</div>{inner}</body></html>"""


def render(html_name, out_png, W, H, html):
	HTML_DIR.mkdir(parents=True, exist_ok=True)
	out_png.parent.mkdir(parents=True, exist_ok=True)
	html_path = HTML_DIR / f"{html_name}.html"
	html_path.write_text(html, encoding="utf-8")
	subprocess.run(
		[
			CH,
			"--headless=new",
			"--allow-file-access-from-files",
			"--hide-scrollbars",
			"--force-device-scale-factor=1",
			f"--window-size={W},{H}",
			f"--screenshot={out_png}",
			html_path.as_uri(),
		],
		check=True,
		stderr=subprocess.DEVNULL,
		stdout=subprocess.DEVNULL,
	)


# ---------- iPhone layouts ----------
def L_single(W, H, shots, rot=0):
	w = round(W * 0.74)
	return phone(shots[0], W / 2 + (rot * W * 0.004), round(H * 0.265), w, rot)


def Lr(rot):
	return lambda W, H, shots: L_single(W, H, shots, rot)


def L_pair(W, H, shots):
	w = round(W * 0.72)
	return phone(shots[0], W * 0.26, round(H * 0.27), w, -6, 1) + phone(
		shots[1], W * 0.70, round(H * 0.22), w, 5, 2
	)


def L_trio(W, H, shots):
	w = round(W * 0.62)
	return (
		phone(shots[2], W * 0.08, round(H * 0.45), w, -8, 1)
		+ phone(shots[0], W * 0.45, round(H * 0.37), w, 3, 2)
		+ phone(shots[1], W * 0.89, round(H * 0.30), w, 7, 3)
	)


def L_hero(W, H, shots):
	w = round(W * 0.64)
	y = round(H * 0.37)
	return (
		phone(shots[0], W * 0.12, y + round(H * 0.06), w, -12, 1)
		+ phone(shots[2], W * 0.88, y + round(H * 0.06), w, 12, 1)
		+ phone(shots[1], W * 0.5, y, round(w * 1.08), 0, 3)
	)


# ---------- iPad layouts ----------
def LS_single(W, H, shots):
	return tabletL(shots[0], W / 2, round(H * 0.36), round(W * 0.94))


def L_withphone(W, H, shots):
	return tabletL(shots[0], W * 0.46, round(H * 0.40), round(W * 0.90), 0, 1) + phone(
		shots[1], W * 0.84, round(H * 0.50), round(W * 0.27), 6, 2
	)


def L_two(W, H, shots):
	w = round(W * 0.84)
	return tabletL(shots[0], W * 0.44, round(H * 0.30), w, -3, 1) + tabletL(
		shots[1], W * 0.56, round(H * 0.52), w, 3, 2
	)


def P_pair(W, H, shots):
	w = round(W * 0.42)
	return phone(shots[0], W * 0.30, round(H * 0.27), w, -5, 1) + phone(
		shots[1], W * 0.70, round(H * 0.24), w, 5, 2
	)


# Backgrounds: (image, centre x, centre y, zoom, rotate90, flip)
BG = {
	"01-hero": ("iri1", 0.30, 0.45, 1.0, False, False),
	"02-today": ("iri1", 0.78, 0.55, 1.25, False, True),
	"03-events": ("iri9", 0.35, 0.5, 1.1, False, False),
	"04-countdown": ("iri1", 0.55, 0.5, 1.0, True, False),
	"05-quote": ("iri8", 0.70, 0.45, 1.15, False, False),
	"06-photos": ("iri9", 0.75, 0.45, 1.2, False, True),
	"07-appearance": ("iri1", 0.12, 0.5, 1.35, False, True),
}

SYM = {
	"02-today": "sun.max.fill",
	"03-events": "list.bullet.rectangle.fill",
	"04-countdown": "hourglass.bottomhalf.filled",
	"05-quote": "quote.bubble.fill",
	"06-photos": "photo.fill",
	"07-appearance": "circle.lefthalf.filled",
}

SLIDES = [
	(
		"01-hero",
		"Widgets without the work.",
		None,
		True,
		(L_hero, ["pink.png", "blue.png", "navy.png"]),
		(L_withphone, ["ipadl-light.png", "navy.png"]),
	),
	(
		"02-today",
		"Today,<br>at a glance.",
		"Date and weather, right where you look.",
		False,
		(Lr(-4), ["pink.png"]),
		(LS_single, ["ipadl-dark.png"]),
	),
	(
		"03-events",
		"Know<br>what's next.",
		"Events and the month, from the calendars you choose.",
		False,
		(Lr(4), ["blue.png"]),
		(P_pair, ["blue.png", "pink.png"]),
	),
	(
		"04-countdown",
		"Who's<br>counting?",
		"Trips, exams, birthdays. Pick a colour for each.",
		False,
		(Lr(-4), ["countdown-dark.png"]),
		(P_pair, ["countdown-dark.png", "countdown-light.png"]),
	),
	(
		"05-quote",
		"Put a quote<br>on it.",
		"Your own words, in three sizes.",
		False,
		(Lr(4), ["navy.png"]),
		(P_pair, ["navy.png", "pink.png"]),
	),
	(
		"06-photos",
		"Photos,<br>framed your way.",
		"Choose the crop for each widget size.",
		False,
		(L_pair, ["crop.png", "orange.png"]),
		(P_pair, ["crop.png", "orange.png"]),
	),
	(
		"07-appearance",
		"Light, dark<br>or tinted.",
		"Widgets fit however your home screen looks.",
		False,
		(L_trio, ["orange.png", "navy.png", "tinted.png"]),
		(L_two, ["ipadl-light.png", "ipadl-dark.png"]),
	),
]


def bgimg(name, W, H, tag):
	BG_DIR.mkdir(parents=True, exist_ok=True)
	out = BG_DIR / f"{tag}-{name}.jpg"
	f, cx, cy, z, rot, flip = BG[name]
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
		raise FileNotFoundError(f"Missing background source {src} and cached {out}")
	return f"../assets/bg/{out.name}"


def main():
	parser = argparse.ArgumentParser()
	parser.add_argument("--device", choices=["iphone", "ipad", "all"], default="all")
	parser.add_argument("slides", nargs="*")
	args = parser.parse_args()

	only = set(args.slides)
	for name, head, sub, icon, (lf, ls), (pf, ps) in SLIDES:
		if only and name not in only:
			continue
		if args.device in ("iphone", "all"):
			W, H = IPHONE_SIZE
			html = page(W, H, lf(W, H, ls), head, sub, icon, bg=bgimg(name, W, H, "iphone"), sym=SYM.get(name))
			render(f"iphone-{name}", IPHONE_OUT / f"{name}.png", W, H, html)
			print(f"rendered iphone-6.3/{name}.png")
		if args.device in ("ipad", "all"):
			W, H = IPAD_SIZE
			inner = (
				f'<div style="position:absolute;inset:0;transform:translateY({round(H * 0.055)}px)">'
				+ pf(W, H, ps)
				+ "</div>"
			)
			html = page(W, H, inner, head, sub, icon, bg=bgimg(name, W, H, "ipad"), sym=SYM.get(name))
			render(f"ipad-{name}", IPAD_OUT / f"{name}.png", W, H, html)
			print(f"rendered ipad-13/{name}.png")


if __name__ == "__main__":
	main()

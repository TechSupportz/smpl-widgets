#!/usr/bin/env python3
"""Extract crisp, halo-free SwiftUI widget tiles from raw 1206x2622 simulator captures."""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent
RAW = ROOT.parent.parent / "screenshots" / "source" / "assets" / "raw"
OUT = ROOT / "assets" / "widgets"


def rounded_mask(size, radius):
	"""High-resolution antialiased rounded-rectangle mask."""
	scale = 4
	w, h = size
	big = Image.new("L", (w * scale, h * scale), 0)
	draw = ImageDraw.Draw(big)
	draw.rounded_rectangle(
		(0, 0, w * scale - 1, h * scale - 1),
		radius=radius * scale,
		fill=255,
	)
	return big.resize((w, h), Image.Resampling.LANCZOS)


# (output_name, source_file, (x0, y0, x1, y1), corner_radius)
# Inset slightly by 3-4px from the raw home screen border to eliminate wallpaper fringe.
WIDGETS = [
	("cal-light.png", "pink.png", (83, 273, 569, 759), 88),
	("weather-light.png", "pink.png", (638, 273, 1124, 759), 88),
	("events-med-light.png", "pink.png", (83, 875, 1124, 1361), 88),
	("quote-light.png", "pink.png", (638, 1477, 1124, 1963), 88),
	("photo-ferrari.png", "pink.png", (83, 1477, 569, 1963), 88),
	("month-light.png", "blue.png", (83, 1477, 569, 1963), 88),
	("events-large-light.png", "blue.png", (83, 273, 1124, 1361), 88),
	("cal-dark.png", "navy.png", (83, 273, 569, 756), 88),
	("events-small-dark.png", "navy.png", (638, 273, 1124, 756), 88),
	("quote-dark.png", "navy.png", (638, 875, 1124, 1358), 88),
	("photo-med-dark.png", "navy.png", (83, 1477, 1124, 1948), 88),
	("countdown-67-dark.png", "countdown-dark.png", (90, 264, 564, 738), 86),
	("countdown-26-dark.png", "countdown-dark.png", (642, 264, 1116, 738), 86),
	("countdown-12-light.png", "countdown-light.png", (90, 264, 564, 738), 86),
	("countdown-41-light.png", "countdown-light.png", (642, 264, 1116, 738), 86),
]


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for out_name, src_name, box, radius in WIDGETS:
		im = Image.open(RAW / src_name).convert("RGBA")
		crop = im.crop(box)
		crop.putalpha(rounded_mask(crop.size, radius))
		crop.save(OUT / out_name)
		print(f"extracted {out_name} {crop.size}")


if __name__ == "__main__":
	main()

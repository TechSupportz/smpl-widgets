#!/usr/bin/env python3
"""Composite raw simulator screenshots into Apple iPhone 17 Pro and iPad Pro 13" bezels."""

import glob
import os
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent
ASSETS = ROOT / "assets"
RAW = ASSETS / "raw"
DEV = ASSETS / "dev"
BEZEL = ASSETS / "bezel"


def composite_iphone():
	bezel_path = BEZEL / "iphone17pro-silver.png"
	if not bezel_path.exists():
		raise FileNotFoundError(f"Missing bezel: {bezel_path}")

	bz = Image.open(bezel_path).convert("RGBA")
	alpha = bz.getchannel("A")
	mask = alpha.point(lambda v: 255 if v < 250 else 0).copy()
	ImageDraw.floodfill(mask, (bz.width // 2, bz.height // 2), 128)
	hole = mask.point(lambda v: 255 if v == 128 else 0).filter(ImageFilter.MaxFilter(5))
	hole_arr = np.array(hole)

	DEV.mkdir(parents=True, exist_ok=True)
	for path in sorted(glob.glob(str(RAW / "*.png"))):
		name = os.path.basename(path)
		if name.startswith("ipadl-"):
			continue
		shot = Image.open(path).convert("RGBA").resize((1206, 2622), Image.Resampling.LANCZOS)
		screen = Image.new("RGBA", bz.size, (0, 0, 0, 0))
		screen.paste(shot, (72, 69))
		screen.putalpha(Image.fromarray(np.minimum(np.array(screen.getchannel("A")), hole_arr)))
		out = Image.alpha_composite(screen, bz)
		out.save(DEV / name)
		print("iphone:", name)


def composite_ipad_landscape():
	bezel_path = BEZEL / "ipadpro13-silver-land.png"
	if not bezel_path.exists():
		return

	bz = Image.open(bezel_path).convert("RGBA")
	alpha = np.asarray(bz)[..., 3]
	mask = Image.fromarray(((alpha < 250) * 255).astype("uint8")).copy()
	ImageDraw.floodfill(mask, (bz.width // 2, bz.height // 2), 128)
	hole = (np.asarray(mask) == 128)
	hole_mask = Image.fromarray((hole * 255).astype("uint8"))

	for path in sorted(glob.glob(str(RAW / "ipadl-*.png"))):
		name = os.path.basename(path)
		shot = Image.open(path).convert("RGBA").resize((2752, 2064), Image.Resampling.LANCZOS)
		canvas = Image.new("RGBA", bz.size, (0, 0, 0, 0))
		screen = Image.new("RGBA", bz.size, (0, 0, 0, 0))
		screen.paste(shot, (124, 118))
		canvas.paste(screen, (0, 0), hole_mask)
		out = Image.alpha_composite(canvas, bz)
		out.save(DEV / name)
		print("ipadl:", name)


if __name__ == "__main__":
	composite_iphone()
	composite_ipad_landscape()
	print("devices ok")

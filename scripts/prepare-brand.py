#!/usr/bin/env python3
"""Build icons from the user-supplied source; requires the existing Pillow installation."""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
source = Image.open(ROOT / "assets/brand/logo-source.jpeg").convert("RGB")
assert abs(source.width / source.height - 2000 / 1116) < 0.01, "Review crop coordinates for a different source image"
crop = tuple(round(n * source.width / 2000) for n in (553, 109, 1449, 1005))
icon = source.crop(crop).resize((1024, 1024), Image.Resampling.LANCZOS).convert("RGBA")
mask = Image.new("L", (4096, 4096))
ImageDraw.Draw(mask).rounded_rectangle((28, 16, 4040, 4036), radius=980, fill=255)
icon.putalpha(mask.resize(icon.size, Image.Resampling.LANCZOS))
icon.save(ROOT / "assets/brand/app-icon.png", optimize=True)
icon.save(ROOT / "windows/JustTypeIt/AppIcon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("Brand icon and Windows ICO created from supplied artwork")

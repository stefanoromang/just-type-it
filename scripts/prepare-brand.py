#!/usr/bin/env python3
"""Build icons from the user-supplied source; requires the existing Pillow installation."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
icon = Image.open(ROOT / "assets/brand/notebook-keyboard-transparent.png")
assert icon.size == (1024, 1024) and icon.mode == "RGBA"
assert icon.getchannel("A").getextrema() == (0, 255), "Icon needs a transparent background"
icon.save(ROOT / "assets/brand/app-icon.png", optimize=True)
icon.save(ROOT / "windows/JustTypeIt/AppIcon.ico", sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("Brand icon and Windows ICO created from supplied artwork")

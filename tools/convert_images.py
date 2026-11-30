"""Convert assets/images/scrappie-*.png into 512x512 32-bit TGA textures for WoW.

WoW only loads power-of-two .tga/.blp textures, so the source PNGs are resized
and written to ScrapTracker/Media/. Run from the repo root:
    python tools/convert_images.py
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets" / "images"
DST = ROOT / "ScrapTracker" / "Media"
SIZE = 512

DST.mkdir(parents=True, exist_ok=True)
for png in sorted(SRC.glob("scrappie-*.png")):
    img = Image.open(png).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    out = DST / (png.stem + ".tga")
    img.save(out, compression=None)
    print(f"{png.name} -> {out.relative_to(ROOT)}")

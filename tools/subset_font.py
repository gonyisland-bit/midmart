"""Make the in-game font small: keep only the glyphs the game actually shows.

The full NanumSquare Neo Heavy (OFL) is several MB, almost all of it Hangul the game never uses. This keeps
ASCII + every character that appears in the game scripts and the web loading page, so the
web download shrinks by ~3.5 MB.

Run again after adding or changing any Korean text:
    pip install fonttools
    python3 tools/subset_font.py
"""
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src/fonts/NanumSquareNeo-Heavy.ttf"
DST = ROOT / "assets/fonts/NanumSquareNeo-Heavy.ttf"

chars = set(chr(c) for c in range(0x20, 0x7F))
chars |= set("★☆✓♥♡♛·▶◀…“”‘’—–•×%$₩")
for pattern in ("scenes/**/*.gd", "autoload/**/*.gd", "web/*.html"):
    for f in ROOT.glob(pattern):
        chars |= set(f.read_text(encoding="utf-8"))
chars = {c for c in chars if c.isprintable() and not c.isspace() or c == " "}

opts = subset.Options()
opts.layout_features = ["*"]
opts.name_IDs = ["*"]
opts.hinting = False
opts.desubroutinize = True
font = subset.load_font(str(SRC), opts)
sub = subset.Subsetter(opts)
sub.populate(unicodes=[ord(c) for c in chars])
sub.subset(font)
DST.parent.mkdir(parents=True, exist_ok=True)
subset.save_font(font, str(DST), opts)
print(f"{len(chars)} chars -> {DST.relative_to(ROOT)} ({DST.stat().st_size // 1024} KB)")

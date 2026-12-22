"""Draws the customers' expressions into one texture (2 x 4 cells) for assets/shaders/face.gdshader.

    python tools/make_faces.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets/faces.png"
W, H, Q = 512, 256, 3
INK, BROW, LIP, MOUTH = (28, 16, 18), (74, 40, 34), (196, 70, 74), (120, 26, 44)
CELLS = ["soft", "happy", "ouch", "angry", "wow", "calm", "sad", "blink"]   # same order as Person.CELL

atlas = Image.new("RGBA", (W * 2, H * 4), (0, 0, 0, 0))
for i, kind in enumerate(CELLS):
    im = Image.new("RGBA", (W * Q, H * Q), INK + (0,))
    d = ImageDraw.Draw(im)

    def dot(x, y, rx, ry, c=INK):
        d.ellipse(((x - rx) * Q, (y - ry) * Q, (x + rx) * Q, (y + ry) * Q), fill=c + (255,))

    def line(pts, w, c=INK):
        d.line([(x * Q, y * Q) for x, y in pts], fill=c + (255,), width=int(w * Q), joint="curve")
        for x, y in (pts[0], pts[-1]):
            dot(x, y, w / 2, w / 2, c)

    def arc(x, y, rx, ry, a0, a1, w, c=INK):
        line([(x + rx * math.cos(math.radians(a0 + (a1 - a0) * t / 23)), y + ry * math.sin(math.radians(a0 + (a1 - a0) * t / 23))) for t in range(24)], w, c)

    eye = 104
    for s in (-1, 1):
        x = 256 + s * 112
        if kind in ("soft", "calm"):
            dot(x, eye, 19, 36)
        if kind == "wow":
            dot(x, eye, 23, 42)
        if kind in ("angry", "sad"):
            dot(x, eye + 5, 19, 30)
        if kind == "happy":
            arc(x, eye + 14, 28, 27, 200, 340, 17)
        if kind == "ouch":
            line([(x + s * 27, eye - 22), (x - s * 20, eye + 2), (x + s * 27, eye + 24)], 17)
        if kind == "blink":
            line([(x - 25, eye + 4), (x + 25, eye + 4)], 16)
        b = eye - 60
        if kind == "angry":
            line([(x + s * 36, b - 6), (x - s * 32, b + 26)], 29, BROW)
        elif kind == "sad":
            line([(x + s * 36, b + 14), (x - s * 28, b - 8)], 25, BROW)
        else:
            up = -10 if kind in ("wow", "happy") else 0
            line([(x + s * 36, b + 8 + up), (x + s * 4, b - 2 + up), (x - s * 28, b + 2 + up)], 25, BROW)
    y = 196
    if kind == "soft":
        arc(256, y - 16, 28, 18, 25, 155, 13, LIP)
    if kind in ("calm", "blink"):
        line([(238, y), (276, y)], 13, LIP)
    if kind == "sad":
        arc(256, y + 18, 24, 18, 205, 335, 13, LIP)
    if kind == "angry":
        line([(226, y + 8), (241, y - 5), (256, y + 5), (271, y - 6), (288, y + 7)], 14)
    if kind == "ouch":
        line([(220, y + 4), (238, y - 7), (256, y + 4), (274, y - 7), (292, y + 4)], 14)
    if kind == "happy":
        d.pieslice(((256 - 44) * Q, (y - 46) * Q, (256 + 44) * Q, (y + 38) * Q), 0, 180, fill=MOUTH + (255,))
        d.rectangle(((256 - 34) * Q, (y - 4) * Q, (256 + 34) * Q, (y + 6) * Q), fill=(255, 250, 244, 255))
        dot(256, y + 27, 20, 9, (240, 110, 110))
    if kind == "wow":
        dot(256, y + 8, 25, 30, MOUTH)
        dot(256, y + 25, 15, 10, (240, 110, 110))
    atlas.paste(im.resize((W, H), Image.LANCZOS), ((i % 2) * W, (i // 2) * H))
atlas.resize((W, H * 2), Image.LANCZOS).save(OUT, optimize=True)
print(OUT, OUT.stat().st_size // 1024, "KB")

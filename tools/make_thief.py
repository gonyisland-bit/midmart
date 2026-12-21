"""Shoplifter frames from art_src/ai/gem_thief.png -> assets/gen/thief_{0..3}.png
(0,1 sneak walk, 2 crouch grab, 3 run away). Same 2x scale and baseline as the walkers (170 px tall)."""
import numpy as np
from scipy import ndimage
from PIL import Image

im = np.array(Image.open("art_src/ai/gem_thief.png").convert("RGB")).astype(np.int32)
r, g, b = im[..., 0], im[..., 1], im[..., 2]
mag = (r > 160) & (b > 160) & (g < 120)
solid = ~mag
# soften the magenta fringe
spill = solid & (r > g + 40) & (b > g + 40)
cols = solid.sum(axis=0) > 3
runs, start = [], None
for x, c in enumerate(cols):
    if c and start is None:
        start = x
    if not c and start is not None:
        if x - start > 80:
            runs.append((start, x))
        start = None
counts = solid.sum(axis=0)
while len(runs) < 4:   # poses whose hands touch: split the widest run at its thinnest column
    k = max(range(len(runs)), key=lambda i: runs[i][1] - runs[i][0])
    x0, x1 = runs[k]
    m = x0 + (x1 - x0) // 4
    cut = m + int(np.argmin(counts[m:x1 - (x1 - x0) // 4]))
    runs[k:k + 1] = [(x0, cut), (cut, x1)]
assert len(runs) == 4, runs
ys = np.where(solid.any(axis=1))[0]
top, bot = ys.min(), ys.max() + 1
scale = 170 / (bot - top)
for i, (x0, x1) in enumerate(runs):
    rgb = im[top:bot, x0 - 4:x1 + 4].copy()
    m = solid[top:bot, x0 - 4:x1 + 4]
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, sz in enumerate(sizes) if sz > sizes.max() * 0.15])
    # drop pieces that belong to the neighbouring pose (small blobs at the edge)
    a = np.where(keep, 255, 0)
    sp = spill[top:bot, x0 - 4:x1 + 4]
    rgb[sp] = (rgb[sp] * [0.6, 1.0, 0.6]).astype(np.int32)
    img = Image.fromarray(np.dstack([rgb, a]).astype(np.uint8), "RGBA")
    img = img.resize((round(img.width * scale), 170), Image.LANCZOS)
    w = max(img.width, 120)
    canvas = Image.new("RGBA", (w, 170), (0, 0, 0, 0))
    canvas.alpha_composite(img, ((w - img.width) // 2, 0))
    canvas.save(f"assets/gen/thief_{i}.png")
    print(i, canvas.size)

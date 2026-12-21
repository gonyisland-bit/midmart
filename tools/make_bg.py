"""Build the game background from the Gemini redraw (art_src/ai/gem_bg.png), at 2x resolution.

bg_mart_tall.png : 720x1600 (world 360x800, Sprite2D scale 0.5). Top 160px mirrored ceiling, bottom 160px
                   continues the belt's diagonal stripes so tall iPhone screens are filled.
belt_front.png   : pixels on/below the back rail edge (world y = 461 - 0.4262x in tall coords) so things
                   behind the belt (peeking cat, customers) are hidden by it.
"""
import numpy as np
from PIL import Image

S = 2
src = Image.open("art_src/ai/gem_bg.png").convert("RGB")
core = src.resize((360 * S, 640 * S), Image.LANCZOS)
core.resize((360, 640), Image.LANCZOS).save("assets/bg_mart.png")
c = np.array(core).astype(float)
H, W = c.shape[:2]
PAD = 80 * S
tall = np.zeros((H + PAD * 2, W, 3))
tall[PAD:PAD + H] = c
# top: plain ceiling tone (averaged top rows, smoothed sideways) fading darker, so lights don't mirror
from PIL import ImageFilter
med = np.median(c[: 40 * S], axis=0)                       # median drops the bright light tube
ceil = np.array(Image.fromarray(np.repeat(med[None], 4, 0).astype(np.uint8)).filter(ImageFilter.BoxBlur(60))).astype(float)[2]
for k in range(1, PAD + 1):
    t = k / PAD
    blend = min(1.0, k / (3.0 * S))          # short blend from the real first row into the plain tone
    row = c[0] * (1.0 - blend) + ceil * blend
    tall[PAD - k] = row * (1.0 - 0.45 * t)
last = c[H - 1]
xs = np.arange(W)
for k in range(1, PAD + 1):
    sx = np.minimum(np.round(xs + k / 0.695).astype(int), W - 1)
    tall[PAD + H - 1 + k] = last[sx]
tall_img = Image.fromarray(np.clip(tall, 0, 255).astype(np.uint8))
tall_img.save("assets/bg_mart_tall.png")

front = np.zeros((tall.shape[0], W, 4), dtype=np.uint8)
front[:, :, :3] = np.clip(tall, 0, 255).astype(np.uint8)
ys = np.arange(tall.shape[0])[:, None]
edge = ((461.0 - 0.4262 * (xs / S)) * S - 2).astype(int)[None, :]
front[:, :, 3] = np.where(ys >= edge, 255, 0)
Image.fromarray(front).save("assets/belt_front.png")
print("ok", tall_img.size)

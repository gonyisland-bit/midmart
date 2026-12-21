"""Close-up counter layout art (2x resolution, drawn at scale 0.5).
- assets/bg_store_back.png : store seen from behind the counter, game y -90..270
- assets/counter_front.png : belt + front of the counter, top at game y 210, magenta keyed out
"""
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

SRC = "art_src/ai/"

bg = Image.open(SRC + "gem_store_back.png").convert("RGB").resize((720, 720), Image.LANCZOS)
bg = bg.filter(ImageFilter.GaussianBlur(1.1))
bg = ImageEnhance.Brightness(bg).enhance(0.9)
bg.save("assets/bg_store_back.png")

c = Image.open(SRC + "gem_counter.png").convert("RGB")
h = round(c.height * 720 / c.width)
c = c.resize((720, h), Image.LANCZOS)
a = np.array(c).astype(np.int32)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
mag = (r > 150) & (b > 150) & (g < 110) & (np.abs(r - b) < 90)
alpha = np.where(mag, 0, 255).astype(np.uint8)
# remove any keyed pixels below the top band (belt never contains magenta)
first_solid = int(np.argmax((~mag).mean(axis=1) > 0.98))
alpha[first_solid:] = 255
alpha[:first_solid] = 0
rgba = np.dstack([a.astype(np.uint8), alpha])
# extend the kick plate so tall phones never see the bottom edge (to game y 760)
need = (760 - 210) * 2
if rgba.shape[0] < need:
    tail = np.repeat(rgba[-6:-5], need - rgba.shape[0], axis=0)
    rgba = np.vstack([rgba, tail])
Image.fromarray(rgba, "RGBA").save("assets/counter_front.png")

lum = a.mean(axis=2).mean(axis=1)
print("counter rows (game y): first solid", 210 + first_solid / 2)
for y in range(first_solid, min(h, first_solid + 420), 8):
    print(round(210 + y / 2), int(lum[y]))

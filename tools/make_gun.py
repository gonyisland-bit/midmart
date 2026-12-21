"""art_src/ai/gem_scanner_gun.png -> assets/gen/scanner_gun.png (magenta key, crop, 2x texture)."""
import numpy as np
from PIL import Image
from scipy import ndimage

src = Image.open("art_src/ai/gem_scanner_gun.png").convert("RGB")
a = np.asarray(src).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
magenta = (r > 170) & (b > 170) & (g < 110)
fg = ~magenta
lab, n = ndimage.label(fg)
sizes = ndimage.sum(fg, lab, range(1, n + 1))
keep = lab == (int(np.argmax(sizes)) + 1)
keep = ndimage.binary_fill_holes(keep)
rgba = np.dstack([a.astype(np.uint8), (keep * 255).astype(np.uint8)])
ys, xs = np.where(keep)
im = Image.fromarray(rgba, "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
h = 420
im = im.resize((round(im.width * h / im.height), h), Image.LANCZOS)
im.save("assets/gen/scanner_gun.png")
print(im.size)

"""POS terminal + paper bags from art_src/ai/gem_pos_bag.png
-> assets/gen/pos_terminal.png (prints screen rect), bag_empty.png, bag_full.png (2x, drawn at 0.5)."""
import numpy as np
from PIL import Image
from scipy import ndimage

im = np.array(Image.open("art_src/ai/gem_pos_bag.png").convert("RGB")).astype(np.int32)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
solid = ~((r > 160) & (b > 160) & (g < 120))
solid = ndimage.binary_opening(solid, iterations=2)
lab, n = ndimage.label(solid)
sizes = ndimage.sum(solid, lab, range(1, n + 1))
cents = ndimage.center_of_mass(solid, lab, range(1, n + 1))
groups = {0: [], 1: [], 2: []}
for i in range(n):
    if sizes[i] < 400:
        continue
    cx = cents[i][1] / W
    groups[0 if cx < 0.37 else (1 if cx < 0.69 else 2)].append(i + 1)
out = {"pos_terminal": (groups[0], 250), "bag_empty": (groups[1], 190), "bag_full": (groups[2], 190)}
for name, (ids, size) in out.items():
    m = np.isin(lab, ids)
    ys, xs = np.where(m)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.dstack([im[y0:y1, x0:x1], np.where(m[y0:y1, x0:x1], 255, 0)]).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")
    s = size / (img.width if name == "pos_terminal" else img.height)
    img = img.resize((round(img.width * s), round(img.height * s)), Image.LANCZOS)
    img.save(f"assets/gen/{name}.png")
    print(name, img.size)
    if name == "pos_terminal":
        # screen = the big dark-green area
        sub = im[y0:y1, x0:x1]
        green = (sub[..., 1] > sub[..., 0] + 6) & (sub[..., 1] < 90) & (sub[..., 2] < 80) & m[y0:y1, x0:x1]
        gl, gn = ndimage.label(green)
        k = 1 + int(np.argmax(ndimage.sum(green, gl, range(1, gn + 1))))
        gy, gx = np.where(gl == k)
        print("screen rect (tex px):", round(gx.min() * s), round(gy.min() * s), round(gx.max() * s), round(gy.max() * s))

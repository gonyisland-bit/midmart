"""(P2) art_src/ai/gem_props.png -> assets/gen/microwave.png, microwave_on.png, tip_jar.png (2x, drawn at 0.5)."""
import numpy as np
from PIL import Image
from scipy import ndimage
im = np.array(Image.open("art_src/ai/gem_props.png").convert("RGB")).astype(int)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
solid = ~((r > 170) & (b > 170) & (g < 110))
solid = ndimage.binary_fill_holes(ndimage.binary_opening(solid, iterations=2))
lab, n = ndimage.label(solid)
sizes = ndimage.sum(solid, lab, range(1, n + 1))
names = ["microwave", "microwave_on", "tip_jar"]
widths = {"microwave": 200, "microwave_on": 200, "tip_jar": 110}
for i in range(n):
    if sizes[i] < 5000:
        continue
    m = lab == i + 1
    ys, xs = np.where(m)
    name = names[min(2, int(xs.mean() / W * 3))]
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    a = ndimage.binary_erosion(m[y0:y1, x0:x1], iterations=1)
    img = Image.fromarray(np.dstack([im[y0:y1, x0:x1], np.where(a, 255, 0)]).astype(np.uint8), "RGBA")
    img = img.resize((widths[name], round(img.height * widths[name] / img.width)), Image.LANCZOS)
    img.save(f"assets/gen/{name}.png")
    print(name, img.size)

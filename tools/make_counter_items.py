"""P0 counter + extra goods from Gemini sheets.
art_src/ai/gem_counter_top.png -> assets/counter_top.png (720 wide, drawn at 0.5); prints the scanner glass rect.
art_src/ai/gem_items2.png -> assets/gen/goods_*.png (2x, drawn at 0.5)."""
import numpy as np
from PIL import Image
from scipy import ndimage

c = Image.open("art_src/ai/gem_counter_top.png").convert("RGB")
c = c.resize((720, round(c.height * 720 / c.width)), Image.LANCZOS)
c.save("assets/counter_top.png")
a = np.array(c).astype(int)
dark = (a.sum(axis=2) < 170)
dark[: a.shape[0] // 4] = False
dark[int(a.shape[0] * 0.7):] = False
lab, n = ndimage.label(dark)
k = 1 + int(np.argmax(ndimage.sum(dark, lab, range(1, n + 1))))
ys, xs = np.where(lab == k)
print("counter", c.size, "glass (logical px):", xs.min() / 2, ys.min() / 2, xs.max() / 2, ys.max() / 2)

im = np.array(Image.open("art_src/ai/gem_items2.png").convert("RGB")).astype(int)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
solid = ~((r > 170) & (b > 170) & (g < 110))
solid = ndimage.binary_opening(solid, iterations=2)
solid = ndimage.binary_fill_holes(solid)
lab, n = ndimage.label(solid)
sizes = ndimage.sum(solid, lab, range(1, n + 1))
names = [["coffee_can", "sandwich", "bento"], ["choco", "water", "hot_coffee"]]
heights = {"coffee_can": 140, "sandwich": 130, "bento": 105, "choco": 145, "water": 145, "hot_coffee": 135}
for i in range(n):
    if sizes[i] < 3000:
        continue
    m = lab == i + 1
    ys, xs = np.where(m)
    cy, cx = ys.mean() / H, xs.mean() / W
    name = names[0 if cy < 0.5 else 1][min(2, int(cx * 3))]
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    alpha = ndimage.binary_erosion(m[y0:y1, x0:x1], iterations=1)
    rgba = np.dstack([im[y0:y1, x0:x1], np.where(alpha, 255, 0)]).astype(np.uint8)
    img = Image.fromarray(rgba, "RGBA")
    s = heights[name] / img.height
    img = img.resize((round(img.width * s), heights[name]), Image.LANCZOS)
    img.save(f"assets/gen/goods_{name}.png")
    print(name, img.size)

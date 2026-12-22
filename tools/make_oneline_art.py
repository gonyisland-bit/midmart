"""Art for the one-line scanner game.
art_src/ai/gem_oneline.png -> assets/gen/cat_paw.png, phone.png, scanner.png (magenta key, 2x)
drawn here               -> assets/counter_night.png (night-blue wood under one warm lamp)"""
import numpy as np
from PIL import Image
from scipy import ndimage

a = np.asarray(Image.open("art_src/ai/gem_oneline.png").convert("RGB")).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
fg = ~((r > 190) & (b > 190) & (g < 70))
lab, n = ndimage.label(ndimage.binary_opening(fg, iterations=2))
sizes = ndimage.sum(fg, lab, range(1, n + 1))
boxes = ndimage.find_objects(lab)
top3 = sorted(np.argsort(sizes)[-3:], key=lambda i: (boxes[i][0].start > 900, boxes[i][1].start))
for i, (name, scale) in zip(top3, [("cat_paw", 0.225), ("phone", 0.165), ("scanner", 0.21)]):
    keep = ndimage.binary_erosion(ndimage.binary_fill_holes(lab == i + 1), iterations=2)
    ys, xs = np.where(keep)
    im = Image.fromarray(np.dstack([a.astype(np.uint8), (keep * 255).astype(np.uint8)]), "RGBA")
    im = im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
    # premultiplied resize: no magenta fringe
    p = np.asarray(im).astype(float)
    p[..., :3] *= p[..., 3:] / 255
    size = (round(im.width * scale), round(im.height * scale))
    ch = [np.asarray(Image.fromarray(p[..., k].astype(np.float32)).resize(size, Image.BOX)) for k in range(4)]
    al = np.maximum(ch[3], 1e-3)
    out = np.dstack([np.clip(c * 255 / al, 0, 255) for c in ch[:3]] + [ch[3]]).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(f"assets/gen/{name}.png")
    print(name, size)

# counter: 1 art pixel = 2 world px; world rect x -140..500, y 278..740
W, H = 320, 231
rng = np.random.default_rng(444)
yy, xx = np.mgrid[0:H, 0:W]
img = np.zeros((H, W, 3))
plank = (yy - 5) // 22
for k in range(plank.max() + 1):
    m = plank == k
    img[m] = np.array([66, 48, 98]) * (1 - 0.055 * k) + rng.uniform(-4, 4)
    y0 = 5 + k * 22
    for _ in range(26):                      # grain
        x, y, w = rng.integers(0, W), y0 + rng.integers(3, 20), rng.integers(8, 46)
        if y < H:
            img[y, x:x + w] += rng.choice([-7, 6])
    if y0 < H:
        img[y0, :] += 13                     # lit edge, then the gap
        img[max(y0 - 1, 0), :] = [26, 16, 46]
        for x in rng.integers(0, W, 2):      # plank ends
            img[y0:min(y0 + 21, H), x] = [34, 22, 58]
img[:5] = np.repeat(
    np.array([[150, 112, 172], [118, 84, 146], [96, 68, 126], [58, 40, 86], [26, 16, 46]])[:, None, :], W, 1)
d = np.hypot((xx - 160) / 128, (yy - 80) / 92)   # lamp pool, stepped so it stays pixel art
glow = np.clip(1 - d, 0, 1) ** 1.2
dither = (((xx % 2) * 2 + (yy % 2) * 3) % 4) / 4 - 0.375
glow = np.clip(np.round(glow * 9 + dither * 0.9) / 9, 0, 1)[..., None]
img[5:] = (img + glow * np.array([118, 74, 26]))[5:]
im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).resize((W * 2, H * 2), Image.NEAREST)
im.save("assets/counter_night.png", optimize=True)
print("counter_night", im.size)

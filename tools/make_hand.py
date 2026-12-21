"""Customer hand (wrist down only) from art_src/ai/gem_hand_down.png
-> assets/gen/cust_hand_open.png, cust_hand_grab.png : grey, tinted with the customer's skin in game.
The wrist end fades out so the hand seems to reach in from the customer."""
import numpy as np
from PIL import Image

im = np.array(Image.open("art_src/ai/gem_hand_down.png").convert("RGB")).astype(np.int32)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
solid = ~((r > 170) & (b > 170) & (g < 120))
TARGET_H = 120   # texture px (drawn at 0.5 -> 60 game px)

for name, (x0, x1) in {"open": (0, W // 2), "grab": (W // 2, W)}.items():
    sub = solid[:, x0:x1]
    ys, xs = np.where(sub)
    y0, y1, a0, a1 = ys.min(), ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1
    rgb = im[y0:y1, a0:a1]
    m = solid[y0:y1, a0:a1]
    mx = rgb.max(axis=2); mn = rgb.min(axis=2)
    skin = m & ((mx - mn) / np.maximum(mx, 1) > 0.12) & (mx > 150)
    ref = np.median(rgb[skin], axis=0)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / (0.3 * ref[0] + 0.59 * ref[1] + 0.11 * ref[2]) * 235
    lum = np.clip(lum, 0, 255)
    h = y1 - y0
    fade = np.clip(np.arange(h) / (h * 0.22), 0, 1)[:, None]   # top 22% fades in
    alpha = np.where(m, 255, 0) * fade
    out = np.dstack([lum, lum, lum, alpha]).astype(np.uint8)
    img = Image.fromarray(out, "RGBA")
    img = img.resize((round(img.width * TARGET_H / img.height), TARGET_H), Image.LANCZOS)
    img.save(f"assets/gen/cust_hand_{name}.png")
    print(name, img.size)

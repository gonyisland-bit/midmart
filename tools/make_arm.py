"""Customer arm from art_src/ai/gem_arm.png -> assets/gen/arm_sleeve.png, arm_hand_open.png, arm_hand_grab.png
Both layers are grey so the game can tint them (sleeve colour / skin tone) with modulate.
The hand image's left edge is the wrist; the sleeve image is stretched horizontally in game."""
import numpy as np
from PIL import Image

im = np.array(Image.open("art_src/ai/gem_arm.png").convert("RGB")).astype(np.int32)
H, W, _ = im.shape
r, g, b = im[..., 0], im[..., 1], im[..., 2]
mag = (r > 170) & (b > 170) & (g < 120)
solid = ~mag
mx = im.max(axis=2); mn = im.min(axis=2)
sat = (mx - mn) / np.maximum(mx, 1)
skin = solid & (sat > 0.10) & (r > g) & (g > b) & (mx > 120)
SCALE = 0.16

def crop(y0, y1, x0, x1):
    sub = solid[y0:y1, x0:x1]
    ys, xs = np.where(sub)
    return y0 + ys.min(), y0 + ys.max() + 1, x0 + xs.min(), x0 + xs.max() + 1

def grey(rgb, alpha, norm):
    l = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]) / norm * 255
    l = np.clip(l, 0, 255).astype(np.uint8)
    return np.dstack([l, l, l, alpha]).astype(np.uint8)

def save(a, path):
    img = Image.fromarray(a, "RGBA")
    img = img.resize((max(1, round(img.width * SCALE)), max(1, round(img.height * SCALE))), Image.LANCZOS)
    img.save(path)
    return img.size

out = {}
for name, (ry0, ry1, rx0, rx1) in {"open": (0, H // 2, 0, W // 2 + 200), "grab": (H // 2, H, W // 2 - 300, W)}.items():
    y0, y1, x0, x1 = crop(ry0, ry1, rx0, rx1)
    sk = skin[y0:y1, x0:x1]
    cols = np.where(sk.sum(axis=0) > (y1 - y0) * 0.08)[0]
    wrist = cols.min() + 14   # skip the cuff edge
    rgb = im[y0:y1, x0:x1]
    alpha = np.where(solid[y0:y1, x0:x1], 255, 0)
    skin_ref = np.median(rgb[sk], axis=0)
    hand = grey(rgb[:, wrist:], alpha[:, wrist:], 0.3 * skin_ref[0] + 0.59 * skin_ref[1] + 0.11 * skin_ref[2])
    out[name] = save(hand, f"assets/gen/arm_hand_{name}.png")
    if name == "open":
        # sleeve: a clean middle slice (skip the cut-off left edge), stretched in game
        s0 = int(wrist * 0.25)
        sl = rgb[:, s0:wrist]
        sleeve_ref = np.median(sl[solid[y0:y1, x0 + s0:x0 + wrist]], axis=0)
        sleeve = grey(sl, alpha[:, s0:wrist], 0.3 * sleeve_ref[0] + 0.59 * sleeve_ref[1] + 0.11 * sleeve_ref[2])
        out["sleeve"] = save(sleeve, "assets/gen/arm_sleeve.png")
        out["open_rows"] = (y0, y1)
    else:
        out["grab_rows"] = (y0, y1)
print(out)

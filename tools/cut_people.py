"""Slice the AI customer sheets (art_src/ai) into game sprites (assets/gen), 2x resolution."""
import numpy as np
from PIL import Image
from scipy import ndimage

SRC = "art_src/ai/"
OUT = "assets/gen/"


def key_out(im):
    a = np.array(im.convert("RGBA")).astype(float)
    if a[:, :, 3].min() < 250:      # already transparent
        return Image.fromarray(a.astype(np.uint8))
    corners = np.concatenate([a[:20, :20, :3].reshape(-1, 3), a[-20:, -20:, :3].reshape(-1, 3)])
    bg = np.median(corners, axis=0)
    d = np.sqrt(((a[:, :, :3] - bg) ** 2).sum(axis=2))
    alpha = np.clip((d - 55.0) / 50.0, 0.0, 1.0)
    # despill magenta on soft edges
    rgb = a[:, :, :3]
    g = rgb[:, :, 1]
    spill = (alpha < 1.0)
    rgb[:, :, 0] = np.where(spill, np.minimum(rgb[:, :, 0], g + 40), rgb[:, :, 0])
    rgb[:, :, 2] = np.where(spill, np.minimum(rgb[:, :, 2], g + 40), rgb[:, :, 2])
    a[:, :, 3] = alpha * 255
    return Image.fromarray(a.astype(np.uint8))


def pieces(im, n, rows):
    arr = np.array(im)
    m = arr[:, :, 3] > 40
    lab, k = ndimage.label(ndimage.binary_dilation(m, iterations=10))
    objs = ndimage.find_objects(lab)
    sizes = [(lab[s] == i + 1).sum() for i, s in enumerate(objs)]
    keep = sorted(range(k), key=lambda i: -sizes[i])[:n]
    out = []
    for i in keep:
        s = objs[i]
        a = arr.copy()
        a[lab != i + 1] = 0
        c = Image.fromarray(a).crop((s[1].start, s[0].start, s[1].stop, s[0].stop))
        c = c.crop(c.getbbox())
        out.append(((s[0].start + s[0].stop) / 2, (s[1].start + s[1].stop) / 2, c))
    h = arr.shape[0]
    out.sort(key=lambda t: (int(t[0] / (h / rows)), t[1]))
    return [c for _, _, c in out]


def place(c, scale, canvas):
    c = c.resize((max(1, round(c.width * scale)), max(1, round(c.height * scale))), Image.LANCZOS)
    cv = Image.new("RGBA", canvas, (0, 0, 0, 0))
    cv.alpha_composite(c, ((canvas[0] - c.width) // 2, canvas[1] - c.height))
    return cv


looks = []
for mood, f in [("normal", "cast_neutral.png"), ("happy", "gem_happy.png"), ("angry", "gem_angry.png")]:
    busts = pieces(key_out(Image.open(SRC + f)), 8, 2)
    for i, c in enumerate(busts):
        sc = 192.0 / c.width
        place(c, sc, (200, 216)).save(OUT + "customer_%d_%s.png" % (i, mood))
        if mood == "normal":
            a = np.array(c.convert("RGBA"))
            H, W = a.shape[:2]
            skin = a[int(H * 0.52), int(W * 0.40), :3]
            top = a[int(H * 0.93), int(W * 0.15), :3]
            looks.append((tuple(int(v) for v in skin), tuple(int(v) for v in top)))

walk = pieces(key_out(Image.open(SRC + "gem_walk2.png")), 16, 2)
for i in range(8):
    a, b = walk[i], walk[i + 8]
    sc = 168.0 / a.height
    place(a, sc, (110, 170)).save(OUT + "walker_%d_0.png" % i)
    place(b, sc, (110, 170)).save(OUT + "walker_%d_1.png" % i)
for l in looks:
    print(l)

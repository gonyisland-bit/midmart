"""Cut the low-poly art (Gemini, see art_src/ai/MANIFEST.md) into game files.
usage: python tools/make_art.py      reads art_src/ai/poly_* and logo_*.png"""
from pathlib import Path
import numpy as np
from scipy import ndimage
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src/ai"
SHEETS = {   # file: columns, rows, names in reading order (None = the other sheet has a better one)
    "poly_icons.png": (4, 6, ["milk", "phone", "pair", "roll", "bulb", "paw", "ghost", "lock", "receipt", "moon", "bag", None,
                              None, "book", "console", "musicbox", "cat", "trophy", "disco", None, "scanner", None, "fish", "squirt"]),
    "poly_icons2.png": (2, 2, ["gear", "comic", "angry", "banana"]),
    "poly_icons3.png": (4, 3, ["hourglass", "magnet", "gold", "rocket", "coins", "heart", "giant", "boxes", "calendar", None, "glove", None]),
}
PX, RIM = 168, 6   # icon size, white sticker rim


def key(im):
    """Green screen to alpha, with the green spill taken out of the edges."""
    a = np.asarray(im.convert("RGB")).astype(float)
    other = np.maximum(a[..., 0], a[..., 2])
    alpha = 1 - np.clip((a[..., 1] - other - 50) / 110, 0, 1)
    a[..., 1] = np.where(alpha < 1, np.minimum(a[..., 1], other), a[..., 1])
    return Image.fromarray(np.dstack([a, alpha * 255]).astype("uint8"), "RGBA")


def fit(im, size):
    im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    k = min(size[0] / im.width, size[1] / im.height)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", size)
    out.alpha_composite(im, ((size[0] - im.width) // 2, (size[1] - im.height) // 2))
    return out


def alone(im):
    """Drop bits of the neighbours that stick into this cell."""
    a = np.array(im)
    parts, count = ndimage.label(a[..., 3] > 20)
    sizes = np.bincount(parts.ravel())
    edge = np.unique(np.concatenate([parts[0], parts[-1], parts[:, 0], parts[:, -1]]))
    for n in edge:
        if n and sizes[n] < sizes[1:].max():
            a[parts == n] = 0
    return Image.fromarray(a, "RGBA")


def sticker(im):
    """Fit into a square and put a white rim around it, so it reads on any tile colour."""
    inner = fit(alone(im), ((PX - 2 * RIM) * 2,) * 2)
    big = Image.new("RGBA", (PX * 2, PX * 2))
    big.paste(inner, (RIM * 2, RIM * 2))
    rim = big.getchannel("A").filter(ImageFilter.MaxFilter(RIM * 4 - 3)).filter(ImageFilter.GaussianBlur(1.5))
    out = Image.new("RGBA", big.size, (255, 255, 255, 0))
    out.putalpha(rim)
    out.alpha_composite(big)
    return out.resize((PX, PX), Image.LANCZOS)


(ROOT / "assets/ui").mkdir(exist_ok=True)
for file, (cols, rows, names) in SHEETS.items():
    sheet = key(Image.open(SRC / file))
    w, h = sheet.width / cols, sheet.height / rows
    for i, name in enumerate(names):
        if name:
            x, y = i % cols, i // cols
            sticker(sheet.crop((round(x * w), round(y * h), round((x + 1) * w), round((y + 1) * h)))).save(ROOT / f"assets/ui/{name}.png", optimize=True)
logos = {}
for lang in ("ko", "en"):
    im = key(Image.open(SRC / f"logo_{lang}.png"))
    logos[lang] = im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 40 else 0).getbbox())
    im.resize((760, round(im.height * 760 / im.width)), Image.LANCZOS).save(ROOT / f"assets/ui/logo_{lang}.png", optimize=True)
    im.resize((420, round(im.height * 420 / im.width)), Image.LANCZOS).save(ROOT / f"web/logo_{lang}.webp", quality=82)
logo = logos["en"]
for i in (1, 2, 3):
    Image.open(SRC / f"poly_opening{i}.webp").convert("RGB").resize((720, 483), Image.LANCZOS).save(ROOT / f"assets/opening_{i}.png", optimize=True)
icon = Image.open(SRC / "poly_icon.webp").convert("RGB").resize((1024, 1024), Image.LANCZOS)
icon.save(ROOT / "icon.png", optimize=True)
# splash of the app and the picture behind the web loading bar
splash = Image.new("RGB", (720, 1280), (37, 22, 77))
big = logo.resize((600, round(logo.height * 600 / logo.width)), Image.LANCZOS)
splash.paste(big, (60, 440), big)
splash.save(ROOT / "assets/boot_splash.png", optimize=True)

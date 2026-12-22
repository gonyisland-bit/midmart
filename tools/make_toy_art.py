"""Cut the toy-style art (Gemini, prompts in art_src/ai/MANIFEST.md) into game files.
usage: python tools/make_toy_art.py      reads art_src/ai/toy_*.png"""
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src/ai"
ICONS = ["milk", "phone", "pair", "roll", "bulb", "paw", "ghost", "lock", "receipt", "moon", "bag", "gear",
         "comic", "scanner", "console", "musicbox", "cat", "trophy", "disco", "angry"]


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


(ROOT / "assets/ui").mkdir(exist_ok=True)
sheet = key(Image.open(SRC / "toy_icons.png"))
w, h = sheet.width / 4, sheet.height / 5
for i, name in enumerate(ICONS):
    x, y = i % 4, i // 4
    fit(sheet.crop((round(x * w), round(y * h), round((x + 1) * w), round((y + 1) * h))), (168, 168)).save(ROOT / f"assets/ui/{name}.png", optimize=True)
logo = key(Image.open(SRC / "toy_logo.png"))
logo = logo.crop(logo.getbbox())
logo.resize((760, round(logo.height * 760 / logo.width)), Image.LANCZOS).save(ROOT / "assets/ui/logo.png", optimize=True)
for i in (1, 2, 3):
    Image.open(SRC / f"toy_opening{i}.png").convert("RGB").resize((720, 483), Image.LANCZOS).save(ROOT / f"assets/opening_{i}.png", optimize=True)
icon = Image.open(SRC / "toy_icon.png").convert("RGB").resize((1024, 1024), Image.LANCZOS)
icon.save(ROOT / "icon.png", optimize=True)
# splash of the app and the picture behind the web loading bar
splash = Image.new("RGB", (720, 1280), (37, 22, 77))
big = logo.resize((600, round(logo.height * 600 / logo.width)), Image.LANCZOS)
splash.paste(big, (60, 440), big)
splash.save(ROOT / "assets/boot_splash.png", optimize=True)
logo.resize((420, round(logo.height * 420 / logo.width)), Image.LANCZOS).save(ROOT / "web/logo.webp", quality=82)

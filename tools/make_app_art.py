"""App icon + loading art, built from the title painting (no AI calls, reproducible).

    python3 tools/make_app_art.py

Writes:
  icon.png                    1024x1024 app icon (Godot project / iOS / web favicon source)
  assets/boot_splash.png      native boot splash (same look as the web loader)
  web/loading_bg.webp         small blurred backdrop for the web loading page (inlined by build_web.py)
(Favicons, apple-touch-icon and PWA icons are made from icon.png by the Godot web export.)
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
TITLE = Image.open(ROOT / "assets/title_art.png").convert("RGB")
FONT = str(ROOT / "art_src/fonts/NanumGothic-Bold.ttf")
WEB = ROOT / "web"
WEB.mkdir(exist_ok=True)

PINK = (255, 92, 190)
CYAN = (110, 240, 255)
RED = (255, 40, 60)


def neon_text(img, xy, text, size, color, anchor="mm", glow=18):
    """Text with a soft coloured glow + dark outline, like the in-game logo."""
    font = ImageFont.truetype(FONT, size)
    glow_layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(glow_layer)
    d.text(xy, text, font=font, fill=color + (255,), anchor=anchor, stroke_width=size // 8, stroke_fill=color + (255,))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(glow))
    img.alpha_composite(glow_layer)
    img.alpha_composite(glow_layer)
    d = ImageDraw.Draw(img)
    light = tuple(min(255, c + 90) for c in color)
    dark = tuple(c // 4 for c in color)
    d.text(xy, text, font=font, fill=light + (255,), anchor=anchor, stroke_width=max(3, size // 14), stroke_fill=dark + (255,))


def laser(img, y, x0, x1, width=10):
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.rectangle([x0, y - width * 2, x1, y + width * 2], fill=RED + (200,))
    glow = glow.filter(ImageFilter.GaussianBlur(width * 1.6))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y - width // 2, x1, y + width // 2], fill=(255, 120, 130, 255))
    d.rectangle([x0, y - width // 5, x1, y + width // 5], fill=(255, 240, 240, 255))


def barcode(img, box, seed=7):
    """White sticker with bars, like the in-game barcode."""
    import random
    rnd = random.Random(seed)
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(img)
    d.rounded_rectangle(box, radius=(y1 - y0) // 8, fill=(250, 248, 240, 255), outline=(30, 24, 40, 255), width=6)
    pad = (y1 - y0) // 7
    x = x0 + pad
    while x < x1 - pad:
        w = rnd.choice([5, 5, 9, 14])
        if x + w > x1 - pad:
            break
        d.rectangle([x, y0 + pad, x + w, y1 - pad], fill=(20, 18, 28, 255))
        x += w + rnd.choice([5, 7, 10])


# ---------------------------------------------------------------- icon
crop = TITLE.crop((0, 430, 900, 1330)).resize((1024, 1024), Image.LANCZOS).convert("RGBA")
shade = Image.new("RGBA", crop.size, (0, 0, 0, 0))
ImageDraw.Draw(shade).rectangle([0, 0, 1024, 1024], fill=(8, 6, 24, 70))
crop.alpha_composite(shade)
# dark band up top so the word reads at small sizes
band = Image.new("RGBA", crop.size, (0, 0, 0, 0))
bd = ImageDraw.Draw(band)
for y in range(0, 430):
    bd.line([(0, y), (1024, y)], fill=(10, 8, 30, int(215 * (1 - y / 430) ** 0.8)))
crop.alpha_composite(band)
barcode(crop, (560, 690, 930, 900))
laser(crop, 790, 0, 1024, width=12)
neon_text(crop, (512, 210), "BEEP!", 250, PINK, glow=24)
icon = crop.convert("RGB")
icon.quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(ROOT / "icon.png", optimize=True)  # palette PNG: ~3x smaller

# ---------------------------------------------------------------- loading backdrop (web)
bg = TITLE.resize((270, 484), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
dark = Image.new("RGB", bg.size, (11, 10, 20))
bg = Image.blend(bg, dark, 0.45)
bg.save(WEB / "loading_bg.webp", quality=55, method=6)

# ---------------------------------------------------------------- boot splash (native)
W, H = 720, 1280
sp = TITLE.resize((W, int(TITLE.height * W / TITLE.width)), Image.LANCZOS).crop((0, 0, W, H)).convert("RGBA")
sp.alpha_composite(Image.new("RGBA", sp.size, (8, 6, 22, 120)))
neon_text(sp, (W // 2, 250), "MIDNIGHT", 112, PINK, glow=16)
neon_text(sp, (W // 2, 380), "MART", 140, CYAN, glow=16)
neon_text(sp, (W // 2, 500), "BEEP!", 64, (255, 210, 110), glow=10)
laser(sp, 1120, 120, W - 120, width=6)
sp.convert("RGB").quantize(192, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(ROOT / "assets/boot_splash.png", optimize=True)
print("ok")

"""Procedural pixel-art generator for Midnight Mart: Beep! characters, hands, power-ups and icons.
Run:  python tools/make_sprites.py   (writes into assets/gen/)
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "gen")
os.makedirs(OUT, exist_ok=True)
OUTLINE = (27, 25, 38, 255)


def shade(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c[:3]) + (255,)


def outline(img, color=OUTLINE):
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        dst[x, y] = color
                        break
    return out


def pad(img, p=1):
    out = Image.new("RGBA", (img.width + p * 2, img.height + p * 2), (0, 0, 0, 0))
    out.paste(img, (p, p))
    return out


PEOPLE = [
    # skin, hair, top, bottom, hair_style, accent
    dict(skin=(247, 210, 178), hair=(40, 34, 44), top=(70, 120, 200), bottom=(50, 56, 80), style="short", accent=(240, 240, 245)),
    dict(skin=(236, 190, 150), hair=(120, 70, 40), top=(220, 90, 90), bottom=(60, 60, 70), style="long", accent=(255, 220, 120)),
    dict(skin=(200, 145, 105), hair=(30, 26, 30), top=(90, 170, 120), bottom=(70, 60, 50), style="cap", accent=(240, 200, 60)),
    dict(skin=(250, 220, 195), hair=(230, 190, 110), top=(160, 110, 200), bottom=(45, 50, 70), style="bun", accent=(250, 250, 250)),
    dict(skin=(160, 110, 80), hair=(25, 22, 28), top=(240, 170, 60), bottom=(40, 45, 60), style="bob", accent=(60, 60, 80)),
    dict(skin=(240, 200, 170), hair=(150, 150, 160), top=(90, 95, 110), bottom=(35, 38, 50), style="short", accent=(200, 60, 60)),
    dict(skin=(230, 185, 150), hair=(150, 50, 60), top=(60, 160, 190), bottom=(55, 50, 70), style="long", accent=(255, 255, 255)),
    dict(skin=(205, 150, 115), hair=(60, 40, 30), top=(200, 200, 205), bottom=(60, 80, 120), style="cap", accent=(220, 60, 60)),
]


# ---------- counter customer (front bust) ----------
def draw_bust(p, mood="normal"):
    W, H = 92, 106
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, hair, top, acc = p["skin"] + (255,), p["hair"] + (255,), p["top"] + (255,), p["accent"] + (255,)
    style = p["style"]
    # long hair behind
    if style in ("long",):
        d.rounded_rectangle((18, 22, 74, 78), 14, fill=hair)
    # torso
    d.rounded_rectangle((6, 64, 86, H + 10), 18, fill=top)
    d.rounded_rectangle((60, 66, 86, H + 10), 14, fill=shade(top, 0.82))
    # arms shading lines
    d.line((20, 80, 20, H), fill=shade(top, 0.75), width=2)
    d.line((72, 80, 72, H), fill=shade(top, 0.70), width=2)
    # collar / hood detail
    d.polygon([(34, 64), (46, 78), (58, 64)], fill=acc)
    d.polygon([(38, 64), (46, 72), (54, 64)], fill=skin)
    # neck
    d.rectangle((39, 54, 53, 66), fill=shade(skin, 0.88))
    # head
    d.ellipse((21, 10, 71, 60), fill=shade(skin, 0.92))
    d.ellipse((21, 10, 67, 59), fill=skin)
    # hair styles
    if style == "short":
        d.chord((19, 6, 73, 52), 180, 360, fill=hair)
        d.polygon([(21, 30), (28, 22), (34, 30), (42, 21), (50, 30), (58, 21), (66, 29), (72, 30), (72, 22), (20, 22)], fill=hair)
    elif style == "long":
        d.chord((18, 5, 74, 54), 180, 360, fill=hair)
        d.polygon([(19, 31), (30, 20), (44, 28), (56, 19), (73, 31), (73, 20), (19, 20)], fill=hair)
        d.rectangle((17, 28, 24, 70), fill=hair)
        d.rectangle((68, 28, 75, 70), fill=hair)
    elif style == "cap":
        d.chord((19, 8, 73, 52), 180, 360, fill=hair)
        d.chord((18, 2, 74, 44), 180, 360, fill=acc)
        d.rectangle((14, 21, 60, 27), fill=shade(acc, 0.8))
        d.ellipse((42, 6, 50, 12), fill=shade(acc, 1.15))
    elif style == "bun":
        d.ellipse((34, -2, 58, 18), fill=hair)
        d.chord((19, 6, 73, 52), 180, 360, fill=hair)
        d.polygon([(20, 28), (35, 20), (46, 27), (60, 20), (72, 28), (72, 20), (20, 20)], fill=hair)
    elif style == "bob":
        d.chord((17, 5, 75, 56), 180, 360, fill=hair)
        d.rectangle((17, 28, 26, 52), fill=hair)
        d.rectangle((66, 28, 75, 52), fill=hair)
        d.rectangle((24, 22, 68, 30), fill=hair)
    # face
    eye = (34, 30, 44, 255)
    if mood == "happy":
        d.arc((32, 34, 40, 42), 200, 340, fill=eye, width=2)
        d.arc((52, 34, 60, 42), 200, 340, fill=eye, width=2)
    else:
        d.rectangle((34, 35, 37, 40), fill=eye)
        d.rectangle((55, 35, 58, 40), fill=eye)
        d.point((35, 36), fill=(255, 255, 255, 255))
        d.point((56, 36), fill=(255, 255, 255, 255))
    d.rectangle((29, 44, 33, 45), fill=(240, 140, 140, 255))
    d.rectangle((59, 44, 63, 45), fill=(240, 140, 140, 255))
    if mood == "happy":
        d.chord((40, 45, 52, 53), 0, 180, fill=(150, 50, 60, 255))
    elif mood == "angry":
        d.line((32, 32, 38, 34), fill=eye, width=2)
        d.line((54, 34, 60, 32), fill=eye, width=2)
        d.line((42, 50, 50, 50), fill=eye, width=2)
    else:
        d.line((43, 49, 49, 49), fill=(150, 70, 70, 255), width=1)
    return outline(pad(img))


# ---------- aisle walker (side view, 2 frames) ----------
def draw_walker(p, frame):
    W, H = 40, 80
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    skin, hair, top, bottom, acc = (p[k] + (255,) for k in ("skin", "hair", "top", "bottom", "accent"))
    style = p["style"]
    swing = 4 if frame == 0 else -4
    # back leg / arm
    d.rounded_rectangle((15 - swing // 2, 52, 22 - swing // 2, 74), 3, fill=shade(bottom, 0.8))
    d.rounded_rectangle((13 - swing // 2, 72, 24 - swing // 2, 77), 2, fill=(40, 38, 46, 255))
    d.rounded_rectangle((16 - swing, 32, 22 - swing, 52), 3, fill=shade(top, 0.75))
    # torso
    if style == "long":
        d.rounded_rectangle((7, 12, 24, 40), 6, fill=hair)
    d.rounded_rectangle((11, 28, 29, 56), 6, fill=top)
    d.rectangle((11, 50, 29, 56), fill=bottom)
    # front leg
    d.rounded_rectangle((17 + swing // 2, 52, 24 + swing // 2, 74), 3, fill=bottom)
    d.rounded_rectangle((16 + swing // 2, 72, 28 + swing // 2, 77), 2, fill=(30, 28, 36, 255))
    # head
    d.ellipse((7, 2, 33, 30), fill=skin)
    if style == "cap":
        d.chord((6, 0, 33, 24), 180, 360, fill=acc)
        d.rectangle((24, 11, 38, 14), fill=shade(acc, 0.8))
    else:
        d.chord((6, 0, 34, 26), 180, 360, fill=hair)
        d.rectangle((6, 10, 16, 22 if style != "long" else 30), fill=hair)
        if style == "bun":
            d.ellipse((4, -1, 14, 9), fill=hair)
        if style == "bob":
            d.rectangle((6, 10, 18, 26), fill=hair)
    d.rectangle((26, 14, 28, 18), fill=(34, 30, 44, 255))
    d.rectangle((25, 21, 29, 22), fill=(240, 140, 140, 255))
    # front arm
    d.rounded_rectangle((17 + swing, 32, 23 + swing, 52), 3, fill=shade(top, 0.9))
    d.ellipse((17 + swing, 49, 24 + swing, 56), fill=skin)
    return outline(pad(img))


# ---------- hands (grayscale, tinted by skin in-game) ----------
def draw_hand(kind):
    W, H = 26, 20
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base, sh = (255, 255, 255, 255), (214, 214, 214, 255)
    if kind == "open":
        d.ellipse((0, 4, 14, 16), fill=base)
        for i, y in enumerate((4, 8, 12)):
            d.rounded_rectangle((10, y - 1, 24 - i, y + 2), 2, fill=base)
        d.rounded_rectangle((6, 0, 12, 6), 2, fill=base)
        d.line((10, 7, 21, 7), fill=sh)
        d.line((10, 11, 20, 11), fill=sh)
    else:  # grab / fist
        d.ellipse((0, 3, 18, 17), fill=base)
        d.ellipse((10, 4, 22, 16), fill=base)
        d.line((14, 7, 19, 7), fill=sh)
        d.line((14, 10, 20, 10), fill=sh)
        d.line((14, 13, 19, 13), fill=sh)
    return outline(pad(img), (60, 50, 55, 255))


# ---------- power-up items ----------
def draw_powerup(kind):
    W, H = 32, 44
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    colors = {"wide": (60, 150, 255), "slow": (70, 200, 120), "auto": (170, 90, 230), "churu": (255, 150, 60)}
    c = colors[kind] + (255,)
    if kind == "churu":
        d.polygon([(4, 6), (28, 6), (26, 42), (6, 42)], fill=c)
        d.rectangle((4, 2, 28, 7), fill=shade(c, 0.8))
        d.polygon([(18, 8), (27, 8), (25, 40), (17, 40)], fill=shade(c, 0.85))
        d.ellipse((9, 16, 23, 30), fill=(255, 240, 220, 255))
        d.ellipse((11, 19, 14, 22), fill=(40, 30, 40, 255))
        d.ellipse((18, 19, 21, 22), fill=(40, 30, 40, 255))
        d.polygon([(10, 16), (12, 11), (14, 16)], fill=(255, 240, 220, 255))
        d.polygon([(18, 16), (20, 11), (22, 16)], fill=(255, 240, 220, 255))
        d.point((16, 25), fill=(240, 120, 140, 255))
        return outline(pad(img))
    d.rounded_rectangle((3, 4, 29, 43), 5, fill=c)
    d.rounded_rectangle((19, 4, 29, 43), 5, fill=shade(c, 0.8))
    d.rectangle((3, 4, 29, 7), fill=(205, 210, 220, 255))
    d.rectangle((3, 40, 29, 43), fill=(170, 175, 190, 255))
    d.rectangle((3, 14, 29, 33), fill=(250, 250, 252, 255))
    ink = shade(c, 0.6)
    if kind == "wide":
        for y in (18, 23, 28):
            d.line((7, y, 25, y), fill=(255, 60, 80, 255), width=2)
        d.line((5, 23, 27, 23), fill=(255, 140, 150, 255), width=1)
    elif kind == "slow":
        d.ellipse((9, 15, 23, 31), outline=ink, width=2)
        d.line((16, 18, 16, 23), fill=ink, width=2)
        d.line((16, 23, 20, 25), fill=ink, width=2)
    elif kind == "auto":
        d.polygon([(16, 15), (24, 31), (8, 31)], outline=ink, fill=(250, 250, 252, 255))
        d.line((12, 26, 20, 26), fill=ink, width=2)
    d.point((7, 9), fill=(255, 255, 255, 255))
    d.line((7, 10, 7, 12), fill=(255, 255, 255, 200))
    return outline(pad(img))


# ---------- UI icons 14x14 ----------
def draw_icon(kind):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    w = (245, 245, 250, 255)
    if kind == "pause":
        d.rectangle((4, 3, 6, 12), fill=w); d.rectangle((9, 3, 11, 12), fill=w)
    elif kind in ("sound", "mute"):
        d.polygon([(2, 6), (5, 6), (9, 2), (9, 13), (5, 9), (2, 9)], fill=w)
        if kind == "sound":
            d.arc((7, 4, 13, 11), 300, 60, fill=w); d.arc((8, 2, 15, 13), 300, 60, fill=w)
        else:
            d.line((11, 5, 15, 10), fill=(255, 90, 90, 255), width=2); d.line((15, 5, 11, 10), fill=(255, 90, 90, 255), width=2)
    elif kind in ("star", "star_empty"):
        pts = [(8, 1), (10, 6), (15, 6), (11, 9), (13, 14), (8, 11), (3, 14), (5, 9), (1, 6), (6, 6)]
        if kind == "star":
            d.polygon(pts, fill=(255, 210, 60, 255))
        else:
            d.polygon(pts, fill=(70, 78, 100, 255))
    elif kind == "lock":
        d.arc((4, 1, 12, 10), 180, 360, fill=w, width=2)
        d.rectangle((3, 7, 13, 14), fill=w)
        d.rectangle((7, 9, 9, 12), fill=(60, 60, 80, 255))
    elif kind == "coin":
        d.ellipse((2, 2, 14, 14), fill=(255, 200, 60, 255))
        d.ellipse((4, 4, 12, 12), outline=(220, 150, 30, 255))
    elif kind == "vibe":
        d.rounded_rectangle((5, 2, 11, 14), 2, outline=w, width=2)
        d.line((2, 5, 2, 11), fill=w); d.line((14, 5, 14, 11), fill=w)
    return outline(img)


def main():
    for i, p in enumerate(PEOPLE):
        for mood in ("normal", "happy", "angry"):
            draw_bust(p, mood).save(os.path.join(OUT, f"customer_{i}_{mood}.png"))
        for f in (0, 1):
            draw_walker(p, f).save(os.path.join(OUT, f"walker_{i}_{f}.png"))
    for k in ("open", "grab"):
        draw_hand(k).save(os.path.join(OUT, f"hand_{k}.png"))
    for k in ("wide", "slow", "auto", "churu"):
        draw_powerup(k).save(os.path.join(OUT, f"power_{k}.png"))
    for k in ("pause", "sound", "mute", "star", "star_empty", "lock", "coin", "vibe"):
        draw_icon(k).save(os.path.join(OUT, f"icon_{k}.png"))
    print("people", len(PEOPLE))


if __name__ == "__main__":
    main()

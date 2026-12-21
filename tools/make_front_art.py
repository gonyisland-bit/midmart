"""Title key art + opening comic panels (Gemini) -> assets (2x, drawn at 0.5).
art_src/ai/gem_title.png -> assets/title_art.png (900 wide)
art_src/ai/gem_opening1.png -> assets/opening_1.png; gem_opening.png panels 2,3 -> opening_2/3.png (600 wide)"""
from PIL import Image

t = Image.open("art_src/ai/gem_title.png").convert("RGB")
t.resize((900, round(t.height * 900 / t.width)), Image.LANCZOS).save("assets/title_art.png")
W = 600
p1 = Image.open("art_src/ai/gem_opening1.png").convert("RGB")
p1 = p1.resize((W, round(p1.height * W / p1.width)), Image.LANCZOS)
p1.crop((0, 0, W, min(p1.height, 340))).save("assets/opening_1.png")
page = Image.open("art_src/ai/gem_opening.png").convert("RGB")
for name, box in (("opening_2", (34, 950, 1502, 1846)), ("opening_3", (34, 1878, 1502, 2672))):
    c = page.crop(box)
    c = c.resize((W, round(c.height * W / c.width)), Image.LANCZOS)
    c.save(f"assets/{name}.png")
for n in ("title_art", "opening_1", "opening_2", "opening_3"):
    print(n, Image.open(f"assets/{n}.png").size)

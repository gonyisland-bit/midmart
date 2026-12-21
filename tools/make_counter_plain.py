"""assets/counter_top.png -> assets/counter_plain.png: the flatbed scanner glass painted out
with the counter's own horizontal wood planks (hand scanner only)."""
from PIL import Image

im = Image.open("assets/counter_top.png").convert("RGBA")
px = im.load()
x0, x1, y0, y1 = 72, 652, 336, 530
for y in range(y0, y1):
    for x in range(x0, x1):
        px[x, y] = px[8 + (x % 56), y]
im.save("assets/counter_plain.png")
print(im.size)

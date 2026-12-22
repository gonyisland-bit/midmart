"""Generate one image with the Gemini API (GEMINI_API_KEY). Prompt on stdin.
usage: python -I -X utf8 tools/gemini_image.py OUT.png ASPECT [REF.png ...]"""
import io, sys
from google import genai
from google.genai import types
from PIL import Image

out, aspect, refs = sys.argv[1], sys.argv[2], sys.argv[3:]
contents = []
for r in refs:
    im = Image.open(r).convert("RGBA")
    bg = Image.new("RGBA", im.size, (255, 0, 255, 255))
    bg.alpha_composite(im)
    contents.append(bg.convert("RGB"))
contents.append(sys.stdin.read())
client = genai.Client()
resp = client.models.generate_content(
    model="gemini-3-pro-image", contents=contents,
    config=types.GenerateContentConfig(response_modalities=["IMAGE"],
                                       image_config=types.ImageConfig(aspect_ratio=aspect, image_size="2K")))
for part in resp.candidates[0].content.parts:
    if part.inline_data:
        Image.open(io.BytesIO(part.inline_data.data)).save(out)
        print("saved", out, Image.open(out).size)
        break
else:
    print("no image:", resp.text)

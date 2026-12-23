"""Build the P12 look prototype (proto/p12) into lab/: https://midmart.vercel.app/lab/
It shares the engine files (index.js, index.wasm) of the main web build at the repo root, so run tools/build_web.py
first if the engine version changed.   GODOT=... python tools/build_lab.py
"""
import json, os, re, subprocess
from pathlib import Path
import brotli
from fontTools import subset

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "proto/p12"; OUT = ROOT / "build/lab"; LAB = ROOT / "lab"
GODOT = os.environ.get("GODOT", "godot")
OUT.mkdir(parents=True, exist_ok=True); LAB.mkdir(exist_ok=True)
chars = set(map(chr, range(32, 127)))
for f in SRC.glob("*.gd"): chars |= set(f.read_text(encoding="utf-8"))
o = subset.Options(); o.hinting = False; o.desubroutinize = True
f = subset.load_font(str(ROOT / "art_src/fonts/NanumSquareNeo-Heavy.ttf"), o); s = subset.Subsetter(o); s.populate(unicodes=[ord(c) for c in chars]); s.subset(f); subset.save_font(f, str(SRC / "font/f.ttf"), o)
subprocess.run([GODOT, "--headless", "--path", str(SRC), "--import"], check=True, capture_output=True)
subprocess.run([GODOT, "--headless", "--path", str(SRC), "--export-release", "Web", str(OUT / "index.html")], check=True, capture_output=True)
pck = (OUT / "index.pck").read_bytes(); packed = brotli.compress(pck, quality=11, lgwin=24); (LAB / "look.pck").write_bytes(packed)
wasm = (OUT / "index.wasm").read_bytes()
if brotli.decompress((ROOT / "index.wasm").read_bytes()) != wasm: raise SystemExit("engine at the repo root differs: run tools/build_web.py first")
html = (OUT / "index.html").read_text(encoding="utf-8")
conf = json.loads(re.search(r"GODOT_CONFIG = (\{.*\});", html).group(1))
conf.update(executable="/index", mainPack="/lab/look.pck", fileSizes={"/lab/look.pck": len(pck), "/index.wasm": len(wasm)})
html = re.sub(r"GODOT_CONFIG = \{.*\};", lambda m: "GODOT_CONFIG = " + json.dumps(conf) + ";", html).replace('src="index.js"', 'src="/index.js"').replace('"index.png"', '"/index.png"').replace('href="index.', 'href="/index.')
html = html.replace("<title>Midmart P12 Look</title>", "<title>미드나잇 마트 시안</title>").replace("</style>", """
#status::before { content: "가게 불 켜는 중..."; color: #ffdc6b; font: 700 18px -apple-system, "Apple SD Gothic Neo", "Noto Sans KR", sans-serif; }
#status-progress { position: static; appearance: none; -webkit-appearance: none; width: 56%; max-width: 260px; height: 8px; margin: 18px 0 0; border: 0; border-radius: 4px; background: #ffffff26; overflow: hidden; }
#status-progress::-webkit-progress-bar { background: transparent; }
#status-progress::-webkit-progress-value { background: #ff5c8a; border-radius: 4px; }
#status-progress::-moz-progress-bar { background: #ff5c8a; border-radius: 4px; }
</style>""", 1)
(LAB / "index.html").write_text(html, encoding="utf-8")
v = json.loads((ROOT / "vercel.json").read_text(encoding="utf-8"))
v["headers"] = [h for h in v["headers"] if not h["source"].startswith("/lab")] + [
    {"source": "/lab/(.*)", "headers": [{"key": "Cache-Control", "value": "no-cache"}]},
    {"source": "/lab/look.pck", "headers": [{"key": "Content-Type", "value": "application/octet-stream"}, {"key": "Content-Encoding", "value": "br"}]}]
(ROOT / "vercel.json").write_text(json.dumps(v, indent=2), encoding="utf-8")
print(f"look.pck {len(pck)/1e6:.2f} MB, sent {len(packed)/1e6:.2f} MB")

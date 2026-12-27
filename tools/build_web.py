"""One-command web build. The game is served straight from the repo root on GitHub main:
Vercel (linked to the GitHub repo) redeploys on every push, no Vercel CLI needed.

    python3 tools/build_web.py     # builds in build/web/, then copies the files to the repo root
    git add -A && git commit -m "..." && git push

Steps: subset the font (if fonttools is installed), export the Godot "Web" preset,
inline the loading backdrop into index.html, pre-compress, write vercel.json, print sizes,
publish to the repo root (index.html, index.js, index.wasm, index.pck, icons, vercel.json).
"""
import base64
import gzip
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "build/web"
GODOT = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"

try:
    import fontTools  # noqa: F401
    subprocess.run([sys.executable, str(ROOT / "tools/subset_font.py")], check=True)
except ImportError:
    print("fonttools not installed: keeping the current assets/fonts subset")

if OUT.exists():
    shutil.rmtree(OUT)
OUT.mkdir(parents=True, exist_ok=True)
subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--import"], check=True, capture_output=True)
r = subprocess.run([GODOT, "--headless", "--path", str(ROOT), "--export-release", "Web", str(OUT / "index.html")],
                   capture_output=True, text=True)
if r.returncode != 0 or "SCRIPT ERROR:" in r.stderr or not (OUT / "index.pck").exists():
    print(r.stdout[-3000:], r.stderr[-3000:])
    sys.exit("export failed")

html = OUT / "index.html"
bg = base64.b64encode((ROOT / "web/loading_bg.webp").read_bytes()).decode()
ko, en = (base64.b64encode((ROOT / f"web/logo_{l}.webp").read_bytes()).decode() for l in ("ko", "en"))
html.write_text(html.read_text(encoding="utf-8").replace("__LOADING_BG__", "data:image/webp;base64," + bg)
                .replace("__LOGO_KO__", "data:image/webp;base64," + ko).replace("__LOGO_EN__", "data:image/webp;base64," + en), encoding="utf-8")

# Two repairs to Godot 4.7.2's web audio driver. If a new engine version changes these lines the build
# stops here: test the sound (docs/PROPOSAL_P8.md) before dropping them.
#  1. "add a bus at the end" arrives as -1, which the driver takes for "in front of Master". Master then
#     loses its link to the speakers and the whole game is silent.
#  2. Looping music restarts from an "ended" event, with a gap. The browser can loop it seamlessly.
js = OUT / "index.js"
code = js.read_text(encoding="utf-8")
for old, new, count in [
    ("if(index!==newBus.getId()){", "if(index>=0&&index!==newBus.getId()){", 1),
    ("this._source.buffer=this.getSample().getAudioBuffer();",
     'this._source.buffer=this.getSample().getAudioBuffer();this._source.loop=this.getSample().loopMode==="forward";', 2),
]:
    if code.count(old) != count:
        sys.exit(f"web audio patch does not fit this engine version: {old}")
    code = code.replace(old, new)
js.write_bytes(code.encode("utf-8"))

# Phones keep the game for offline play. Godot's worker leaves an old version on screen until every tab
# is closed, so a new one here takes over at once and reloads the page it replaced.
sw = OUT / "index.service.worker.js"
code = sw.read_text(encoding="utf-8")
for old, new in [
    ("self.addEventListener('install', (event) => {", "self.addEventListener('install', (event) => {\n\tself.skipWaiting();"),
    ("return Promise.all(keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME).map((key) => caches.delete(key)));",
     "const old = keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME);\n"
     "\t\t\treturn Promise.all(old.map((key) => caches.delete(key))).then(() => self.clients.claim()).then(() => {\n"
     "\t\t\t\tif (old.length) self.clients.matchAll({ type: 'window' }).then((all) => all.forEach((c) => c.navigate(c.url).catch(() => {})));\n"
     "\t\t\t});"),
]:
    if code.count(old) != 1:
        sys.exit(f"service worker patch does not fit this engine version: {old}")
    code = code.replace(old, new)
sw.write_bytes(code.encode("utf-8"))

# Godot writes the favicon at the project icon's full 1024 px (~0.8 MB): a tab icon needs 192.
try:
    from PIL import Image
    fav = OUT / "index.icon.png"
    Image.open(fav).convert("RGB").resize((192, 192), Image.LANCZOS).save(fav, optimize=True)
except ImportError:
    print("Pillow not installed: favicon left at full size")

# The engine (index.wasm) is ~40 MB raw. Vercel's on-the-fly brotli gets it to ~9.5 MB; max-level
# brotli done here gets ~6.9 MB. The files keep their .wasm/.pck names and are served with
# "Content-Encoding: br", which every current browser decodes transparently.
precompressed = []
try:
    import brotli
    for name in ("index.wasm", "index.pck"):
        f = OUT / name
        f.write_bytes(brotli.compress(f.read_bytes(), quality=11, lgwin=24))
        precompressed.append(name)
except ImportError:
    print("brotli not installed: leaving compression to the host")

no_cache = [{"key": "Cache-Control", "value": "no-cache"}]
headers = [
    {"source": "/", "headers": no_cache},
    {"source": "/index.html", "headers": no_cache},
    {"source": "/index.service.worker.js", "headers": no_cache},
    {"source": "/index.manifest.json", "headers": no_cache},
]
for name, ctype in {"index.wasm": "application/wasm", "index.pck": "application/octet-stream"}.items():
    h = [{"key": "Content-Type", "value": ctype}]
    if name in precompressed:
        h.append({"key": "Content-Encoding", "value": "br"})
    headers.append({"source": "/" + name, "headers": h})
# keep the headers of the look prototype in lab/ (tools/build_lab.py)
if (ROOT / "vercel.json").exists():
    headers += [h for h in json.loads((ROOT / "vercel.json").read_text(encoding="utf-8"))["headers"] if h["source"].startswith("/lab")]
(OUT / "vercel.json").write_text(json.dumps({"headers": headers}, indent=2))

total_raw = total_gz = 0
for f in sorted(OUT.iterdir()):
    if f.is_file():
        raw = f.stat().st_size
        gz = raw if f.name in precompressed else len(gzip.compress(f.read_bytes(), 6))
        total_raw += raw
        total_gz += gz
        print(f"{f.name:34s} {raw / 1e6:7.2f} MB   sent {gz / 1e6:6.2f} MB")
print(f"{'total':34s} {total_raw / 1e6:7.2f} MB   sent {total_gz / 1e6:6.2f} MB")

# Publish: replace the previous build files at the repo root with this build.
for old in ROOT.glob("index.*"):
    if not old.name.endswith(".import"):
        old.unlink()
for f in OUT.iterdir():
    if f.is_file():
        shutil.copy2(f, ROOT / f.name)
print("published to repo root: commit and push to deploy")

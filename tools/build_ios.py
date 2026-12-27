"""Export a fresh universal Xcode project. Never signs or uploads an app."""
import os
import plistlib
import sys
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
godot = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
subprocess.run([sys.executable, str(root / "tools/subset_font.py")], check=True)
out = root / "build/ios"
out.mkdir(parents=True, exist_ok=True)
name = "MidnightMartBeep"
team = os.environ.get("APPLE_TEAM_ID", "")
if team and not re.fullmatch("[A-Z0-9]{10}", team):
    raise SystemExit("Check APPLE_TEAM_ID (10 uppercase letters or digits)")

# Godot validates the Team ID even for project-only export. On unsigned
# builds use a temporary value only in staging, then clear it in Xcode.
with tempfile.TemporaryDirectory(prefix="mart-ios-") as tmp:
    src = Path(tmp)
    for folder in ["assets", "autoload", "scenes"]:
        shutil.copytree(root / folder, src / folder)
    for file in ["project.godot", "default_bus_layout.tres", "icon.png", "icon.png.import"]:
        shutil.copy2(root / file, src)
    cfg = (root / "export_presets.cfg").read_text()
    cfg = cfg.replace('application/app_store_team_id=""',
                      f'application/app_store_team_id="{team or "UNSIGNED00"}"')
    (src / "export_presets.cfg").write_text(cfg)
    export = src / "build"
    export.mkdir()
    (export / ".gdignore").touch()
    for args in [["--import"], ["--export-release", "iOS", str(export / f"{name}.ipa")]]:
        result = subprocess.run([godot, "--headless", "--path", tmp, *args],
                                text=True, capture_output=True)
        if result.returncode or "SCRIPT ERROR:" in result.stderr or "export for preset" in result.stderr or "Cannot export project" in result.stderr:
            raise SystemExit(result.stdout[-1000:] + result.stderr)
    project = export / f"{name}.xcodeproj"
    pbx = project / "project.pbxproj"
    # Xcode handles the distribution identity during export of the archive.
    data = pbx.read_text().replace('CODE_SIGN_IDENTITY = "Apple Distribution";',
                                   'CODE_SIGN_IDENTITY = "Apple Development";')
    if not team:
        data = data.replace("UNSIGNED00", '""')
        options = export / name / "export_options.plist"
        options.write_text(options.read_text().replace("UNSIGNED00", ""))
    if not re.search(r'TARGETED_DEVICE_FAMILY = "1, ?2"', data):
        raise SystemExit("Expected iPhone and iPad support")
    # Godot emits unused empty permission strings. The game uses none of these APIs.
    info = export / name / f"{name}-Info.plist"
    plist = plistlib.loads(info.read_bytes())
    for key in ("NSCameraUsageDescription", "NSMicrophoneUsageDescription", "NSPhotoLibraryUsageDescription"):
        if plist.get(key) == "":
            del plist[key]
    info.write_bytes(plistlib.dumps(plist))
    pbx.write_text(data)
    subprocess.run(["plutil", "-lint", str(pbx)], check=True)
    for item in export.iterdir():
        if item.is_dir():
            shutil.copytree(item, out / item.name, dirs_exist_ok=True)
        else:
            shutil.copy2(item, out)
print(out / project.name)

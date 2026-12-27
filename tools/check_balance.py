"""Compare seven nights on matching shop schedules. Run from the project root."""
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
godot = os.environ.get("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
profiles = {
    "tap": ["--tap"],
    "casual": ["--slip=0.26", "--delay=1.16", "--speed=350", "--wobble=1.4", "--taps=4"],
    "pro": [],
}
targets = list(map(int, re.findall(r'"goals": \[(\d+),', (root / "scenes/shift_data.gd").read_text())[:7]))
assert len(targets) == 7


def simulate(case):
    profile, seed = case
    with tempfile.TemporaryDirectory() as tmp:
        result = subprocess.run([
            godot, "--headless", "--log-file", str(Path(tmp) / "bot.log"),
            "--fixed-fps", "60", "--quit-after", "80000", "--path", str(root),
            "--", "--bot", "--nocat", "--fast=2", "--perk=none", f"--seed={seed}",
            *profiles[profile],
        ], capture_output=True, text=True, timeout=120, check=True)
    output = result.stdout + result.stderr
    rows = [line for line in output.splitlines() if line.startswith("NIGHT ")]
    if len(rows) != 7 or "SCRIPT ERROR" in output:
        raise RuntimeError(output[:1800])
    for i, row in enumerate(rows):
        stats = dict(re.findall(r'(\w+)=([\d.]+)', row))
        tips = int(stats["tips"])
        yield tips, int(" done " in row and tips >= targets[i]), int(stats["party"])


def run(case):
    return list(simulate(case))


if __name__ == "__main__":
    with ThreadPoolExecutor(max_workers=3) as pool:
        for name in profiles:
            runs = list(pool.map(run, [(name, seed) for seed in range(10, 15)]))
            print(name, "night / mean tips / clears / parties (5 runs)")
            for i, rows in enumerate(zip(*runs), 1):
                scores, wins, parties = zip(*rows)
                print(i, round(statistics.mean(scores)), sum(wins), sum(parties))

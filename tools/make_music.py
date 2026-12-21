"""Procedural lo-fi loops for the shift prototype (no external samples).
assets/audio/music_base.wav  : Rhodes-like chords + soft kick/snare + vinyl, 80 BPM, 8 bars (loop)
assets/audio/music_drive.wav : same length, bass + hi-hats layer (faded in when the night gets busy)
assets/audio/rain.wav        : rain ambience loop (seamless)"""
import numpy as np, wave

SR = 22050
BPM = 80
BEAT = 60 / BPM
BARS = 8
N = int(SR * BEAT * 4 * BARS)
rng = np.random.default_rng(7)
t_all = np.arange(N) / SR


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc = (1 - a) * x[i] + a * acc
        y[i] = acc
    return y


def note(freq, dur, kind="rhodes"):
    n = int(dur * SR)
    t = np.arange(n) / SR
    if kind == "rhodes":
        env = np.exp(-t * 1.6) * (1 - np.exp(-t * 60))
        s = (np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 4)
             + 0.12 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 7))
        s *= 1 + 0.12 * np.sin(2 * np.pi * 4.2 * t)
    else:  # bass
        env = np.exp(-t * 2.5) * (1 - np.exp(-t * 80))
        s = np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * freq * 2 * t)
    return s * env


def add(buf, start, sig):
    i = int(start * SR)
    j = min(len(buf), i + len(sig))
    if i < len(buf):
        buf[i:j] += sig[: j - i]


def midi(m):
    return 440 * 2 ** ((m - 69) / 12)


chords = [[53, 57, 60, 64], [52, 55, 59, 62], [50, 53, 57, 60], [48, 52, 55, 59]]  # Fmaj7 Em7 Dm7 Cmaj7
roots = [41, 40, 38, 36]
base = np.zeros(N)
drive = np.zeros(N)
for bar in range(BARS):
    ch = chords[(bar // 2) % 4]
    t0 = bar * 4 * BEAT
    for k, m in enumerate(ch):   # slightly strummed
        add(base, t0 + k * 0.025, 0.16 * note(midi(m), 4 * BEAT))
    if bar % 2 == 1:
        add(base, t0 + 2.5 * BEAT, 0.1 * note(midi(ch[-1] + 12), 1.5 * BEAT))
    for b in range(4):
        tb = t0 + b * BEAT
        if b in (0, 2) or (b == 3 and bar % 2):
            kt = np.arange(int(0.25 * SR)) / SR
            add(base, tb + (0.5 * BEAT if b == 3 else 0), 0.55 * np.sin(2 * np.pi * (45 + 70 * np.exp(-kt * 30)) * kt) * np.exp(-kt * 14))
        if b in (1, 3):
            st = np.arange(int(0.18 * SR)) / SR
            add(base, tb + 0.02, 0.16 * rng.standard_normal(len(st)) * np.exp(-st * 22))
        for h in range(2):   # swung hats
            ht = np.arange(int(0.05 * SR)) / SR
            add(drive, tb + h * BEAT * 0.58, (0.07 if h == 0 else 0.045) * rng.standard_normal(len(ht)) * np.exp(-ht * 90))
    r = roots[(bar // 2) % 4]
    for b, d in ((0, 1.5), (1.5, 1.0), (2.5, 1.5)):
        add(drive, t0 + b * BEAT, 0.3 * note(midi(r), d * BEAT, "bass"))
# vinyl crackle + hiss
crackle = np.zeros(N)
idx = rng.integers(0, N, 900)
crackle[idx] = rng.uniform(-0.25, 0.25, len(idx))
base += lowpass(crackle, 3000) + 0.004 * rng.standard_normal(N)
base = lowpass(base, 2600)
drive[:] = drive  # hats stay bright


def loopify(x, fade=0.4):
    n = int(fade * SR)
    out = x.copy()
    w = np.linspace(0, 1, n)
    out[:n] = x[:n] * w + x[-n:] * (1 - w)
    return out[:-n] if False else out


def save(name, x, peak):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(f"assets/audio/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)
    print(name, len(x) / SR, "s")


save("music_base", base, 0.6)
save("music_drive", drive, 0.45)
# rain: brown-ish noise + droplets, crossfaded to loop seamlessly
RN = SR * 12 + int(0.8 * SR)
noise = lowpass(rng.standard_normal(RN), 1400) * 0.9 + lowpass(rng.standard_normal(RN), 5000) * 0.25
drops = np.zeros(RN)
for i in rng.integers(0, RN - 2000, 2600):
    dt = np.arange(300) / SR
    drops[i:i + 300] += rng.uniform(0.05, 0.25) * np.sin(2 * np.pi * rng.uniform(1800, 4200) * dt) * np.exp(-dt * 220)
rain = noise + drops
n = int(0.8 * SR)
w = np.linspace(0, 1, n)
rain = np.concatenate([rain[:n] * w + rain[-n:] * (1 - w), rain[n:-n]])
save("rain", rain, 0.5)

"""Procedural loops (no samples). Four layers, same length and tempo, so they stay in step:
music_base  : soft electric piano + bass, half-time (always on)
music_drive : drums and bass line that join in when the player is on a roll
music_lead  : plucked arpeggio, the third step up
music_party : the beep-fever dance track (plays instead of the others)
rain        : quiet rain ambience
120 BPM, 8 bars, Am7 Fmaj7 Cmaj7 G6: every pentatonic beep of C major / A minor fits on top."""
import wave
import numpy as np

SR = 32000
BEAT = 0.5
BARS = 8
N = int(SR * BEAT * 4 * BARS)
rng = np.random.default_rng(7)


def lp(x, cut):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(f / (1 + (hz / cut) ** 4), len(x))


def hp(x, cut):
    return x - lp(x, cut)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def add(buf, start, sig):
    """Tails wrap round to the start: the loop has no seam."""
    i = int(round(start * SR))
    np.add.at(buf, (i + np.arange(len(sig))) % N, sig)


def T(d):
    return np.arange(int(d * SR)) / SR


def keys(m, d):
    t = T(d)
    s = np.sin(2 * np.pi * hz(m) * t + 1.4 * np.exp(-t * 6) * np.sin(2 * np.pi * hz(m) * 2 * t)) + 0.25 * np.sin(2 * np.pi * hz(m) * 2 * t) * np.exp(-t * 3)
    return s * np.exp(-t * 1.5) * np.minimum(t * 200, 1) * np.minimum((d - t) * 30, 1)


def saw(f, t, n=10):
    return sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, n + 1))


def bass(m, d, bite=1.0):
    t = T(d)   # harmonics carry it on a phone speaker
    s = np.sin(2 * np.pi * hz(m) * t) + bite * 0.6 * saw(hz(m) * 2, t, 5) * np.exp(-t * 7)
    return np.tanh(s * 1.3) * np.exp(-t * 2.2) * np.minimum(t * 300, 1) * np.minimum((d - t) * 60, 1)


def kick(p=1.0):
    t = T(0.3)
    return np.tanh(2.2 * np.sin(2 * np.pi * (48 * t + 95 / 32 * (1 - np.exp(-t * 32)))) * np.exp(-t * 11)) * p + 0.25 * rng.standard_normal(len(t)) * np.exp(-t * 300)


def clap():
    t = T(0.22)
    e = sum(np.where(t >= o, np.exp(-(t - o) * (28 if o > 0.02 else 200)), 0) for o in (0, 0.011, 0.023))
    return hp(rng.standard_normal(len(t)) * e, 900) * 0.7


def hat(d=0.05, k=80):
    t = T(d)
    return hp(rng.standard_normal(len(t)), 6500) * np.exp(-t * k)


def pluck(m, d=0.3, k=11):
    t = T(d)
    return (saw(hz(m), t, 6) + 0.4 * saw(hz(m) * 1.006, t, 6)) * np.exp(-t * k) * np.minimum(t * 400, 1)


def stab(ms, d=0.2):
    t = T(d)
    s = sum(saw(hz(m) * q, t, 9) for m in ms for q in (0.996, 1.005))
    return s * np.exp(-t * 9) * np.minimum(t * 300, 1)


CH = [[57, 60, 64, 67], [53, 57, 60, 64], [55, 60, 64, 71], [55, 59, 62, 64]]
RT = [45, 41, 48, 43]
base, drive, lead, party = (np.zeros(N) for _ in range(4))
for bar in range(BARS):
    c, r, t0 = CH[bar % 4], RT[bar % 4], bar * 4 * BEAT
    for at, d in ((0, 1.7), (2.5, 0.9)):
        for k, m in enumerate(c):
            add(base, t0 + at * BEAT + k * 0.012, 0.17 * keys(m, d))
    for at, d in ((0, 0.9), (2.5, 0.5), (3.5, 0.3)):
        add(base, t0 + at * BEAT, 0.42 * bass(r, d, 0.4))
    for b in range(4):   # soft rim and shaker keep time even when it is calm
        add(base, t0 + b * BEAT, (0.10 if b % 2 else 0.05) * hat(0.07, 50))
        if b == 2:
            add(base, t0 + b * BEAT, 0.16 * clap())
    for b in range(4):
        if b in (0, 2) or (b == 3 and bar % 2):
            add(drive, t0 + (b + (0.5 if b == 3 else 0)) * BEAT, 0.8 * kick())
        if b in (1, 3):
            add(drive, t0 + b * BEAT, 0.42 * clap())
        for h in range(4):
            add(drive, t0 + (b + h / 4 + (0.03 if h % 2 else 0)) * BEAT, (0.14 if h == 2 else 0.07) * hat())
    for s, o in ((0, 0), (0.75, 0), (1.5, 12), (2.25, 0), (2.75, 7), (3.5, 12)):
        add(drive, t0 + s * BEAT, 0.42 * bass(r + o, 0.28))
    arp = [c[0] + 12, c[2] + 12, c[1] + 24, c[2] + 12, c[3] + 12, c[2] + 12, c[1] + 24, c[3] + 12]
    for i in range(16):
        add(lead, t0 + i * BEAT / 4, (0.17 if i % 4 == 0 else 0.11) * pluck(arp[(i * 3) % 8] if bar % 2 else arp[i % 8]))
    # party: four on the floor, off-beat bass, stabs, a silly whistle tune
    for b in range(4):
        add(party, t0 + b * BEAT, 1.0 * kick())
        if b % 2:
            add(party, t0 + b * BEAT, 0.6 * clap())
        add(party, t0 + (b + 0.5) * BEAT, 0.26 * hat(0.16, 22))
        for h in range(4):
            add(party, t0 + (b + h / 4) * BEAT, 0.09 * hat())
        for q, o in ((0.5, 0), (0.75, 12)):
            add(party, t0 + (b + q) * BEAT, 0.55 * bass(r + o, 0.13, 1.6))
    for s in (0, 0.75, 1.5, 2.5, 3.25):
        add(party, t0 + s * BEAT, 0.052 * stab([m + 12 for m in c]))
    tune = [[76, 0, 76, 79, 0, 76, 74, 72], [72, 0, 74, 76, 0, 72, 69, 0], [79, 0, 79, 81, 0, 79, 76, 74], [74, 76, 74, 71, 0, 67, 69, 71]][bar % 4]
    for i, m in enumerate(tune):
        if m:
            t = T(0.21)
            f = hz(m) * (1 + 0.012 * np.sin(2 * np.pi * 6 * t))
            add(party, t0 + i * BEAT / 2, 0.2 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.minimum(t * 300, 1) * np.exp(-t * 5) * np.minimum((0.21 - t) * 80, 1))
t = np.arange(N) / SR
duck = np.minimum(1, 0.35 + (t % BEAT) / BEAT * 1.1)   # everything breathes around the kick
kicks = np.zeros(N)
for b in range(BARS * 4):
    add(kicks, b * BEAT, 1.0 * kick())
party = (party - kicks * 0) * (0.55 + 0.45 * duck)
party = np.tanh(party * 1.1)


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(f"assets/audio/{name}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / SR, 2), "s rms", round(float(np.sqrt(np.mean(x ** 2))), 3))


save("music_base", np.tanh(base * 1.4), 0.62)
save("music_drive", np.tanh(drive * 1.2), 0.7)
save("music_lead", lead, 0.42)
save("music_party", party, 0.92)
M = SR * 10
rain = lp(rng.standard_normal(M), 1400) * 0.9 + lp(rng.standard_normal(M), 5000) * 0.25   # periodic by construction
save("rain", rain, 0.4)

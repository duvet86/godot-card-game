"""Makes the sounds of the five element effects. Needs only Python:
    python tools/sounds/make_effects.py assets/sounds
"""
import array, math, random, sys, wave

RATE = 44100


def noise(seconds, low, high, seed):
    """Noise between two moving cutoffs. `low` and `high` give Hz for a position from 0 to 1."""
    rng = random.Random(seed)
    n = int(RATE * seconds)
    out, a, b, c = [], 0.0, 0.0, 0.0
    for i in range(n):
        x = i / n
        top = 1 - math.exp(-math.tau * high(x) / RATE)
        bottom = 1 - math.exp(-math.tau * low(x) / RATE)
        a += (rng.uniform(-1, 1) - a) * top
        b += (a - b) * top
        c += (b - c) * bottom
        out.append(b - c)
    return level(out)


def tone(seconds, pitch, fade, overtones=(1.0,)):
    """A note whose pitch may move, dying away at the rate `fade`."""
    n, phase, out = int(RATE * seconds), 0.0, []
    for i in range(n):
        x = i / n
        phase += pitch(x) / RATE
        s = sum(v * math.sin(math.tau * phase * (k + 1)) for k, v in enumerate(overtones))
        out.append(s * min(1, i / 200) * math.exp(-fade * i / RATE))
    return level(out)


def level(s, peak=1.0):
    top = max(map(abs, s)) or 1
    return [v * peak / top for v in s]


def shape(s, curve):
    return [v * curve(i / len(s)) for i, v in enumerate(s)]


def mix(*layers):
    """Layers are (samples, start in seconds, loudness)."""
    out = [0.0] * max(int(at * RATE) + len(s) for s, at, _ in layers)
    for s, at, loud in layers:
        first = int(at * RATE)
        for i, v in enumerate(s):
            out[first + i] += v * loud
    return out


def swell(peak_at):
    return lambda x: (x / peak_at) ** 1.5 if x < peak_at else ((1 - x) / (1 - peak_at)) ** 2


def stoke():
    rng = random.Random(3)
    roar = shape(noise(0.75, lambda x: 90, lambda x: 500 + 2600 * swell(0.25)(x), 1), swell(0.2))
    layers = [(roar, 0, 1.0), (tone(0.4, lambda x: 120 - 60 * x, 9), 0, 0.5)]
    for i in range(14):
        spit = shape(noise(0.02, lambda x: 1500, lambda x: 7000, 10 + i), lambda x: (1 - x) ** 3)
        layers.append((spit, rng.uniform(0.08, 0.6), rng.uniform(0.15, 0.45)))
    return mix(*layers)


def tend():
    notes = [523.25, 659.25, 783.99, 1046.5]
    layers = [(tone(0.8, lambda x, f=f: f, 6, (1, 0.25, 0.08)), i * 0.085, 0.8) for i, f in enumerate(notes)]
    return mix((shape(noise(0.9, lambda x: 2500, lambda x: 6000, 2), swell(0.4)), 0, 0.12), *layers)


def ram():
    layers = [(tone(0.45, lambda x: 130 - 85 * x, 9, (1, 0.4)), 0, 1.0),
              (shape(noise(0.12, lambda x: 200, lambda x: 2500, 4), lambda x: (1 - x) ** 2), 0, 0.7)]
    rng = random.Random(8)
    for i in range(6):
        chip = shape(noise(0.04, lambda x: 900, lambda x: 4000, 30 + i), lambda x: (1 - x) ** 3)
        layers.append((chip, 0.1 + i * 0.05 + rng.uniform(0, 0.02), 0.35 - i * 0.045))
    return mix(*layers)


def drift():
    air = noise(0.7, lambda x: 350 + 900 * math.sin(math.pi * x), lambda x: 900 + 2600 * math.sin(math.pi * x), 5)
    return mix((shape(air, swell(0.45)), 0, 1.0),
               (shape(tone(0.6, lambda x: 620 + 380 * math.sin(math.pi * x), 1), swell(0.5)), 0.04, 0.12))


def ebb():
    wave_ = shape(noise(1.0, lambda x: 60, lambda x: 2600 - 2200 * x, 6), swell(0.22))
    drops = [(tone(0.16, lambda x, f=f: f * (1 + 0.5 * x), 22), 0.3 + i * 0.13, 0.3 - i * 0.05)
             for i, f in enumerate([520, 430, 350, 280])]
    return mix((wave_, 0, 1.0), (tone(0.7, lambda x: 210 - 120 * x, 5), 0.05, 0.35), *drops)


for name, make, peak in [("stoke", stoke, 0.55), ("tend", tend, 0.33), ("ram", ram, 0.7), ("drift", drift, 0.4), ("ebb", ebb, 0.5)]:
    samples = level(make(), peak)
    end = int(RATE * 0.03)
    for i in range(end):
        samples[-1 - i] *= i / end
    with wave.open(f"{sys.argv[1]}/effect_{name}.wav", "wb") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes(array.array("h", [int(v * 32767) for v in samples]).tobytes())

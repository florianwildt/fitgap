"""Original background music for the app video, synthesised from scratch (no samples, no third-party material).

Usage: python3 scripts/video/make-music.py <out.wav> <seconds> [drop seconds] [outro seconds]
  drop:  time where the beat starts (start of the first app scene); before it pad and arpeggio build up.
  outro: time where the drums stop and a final chord rings out (start of the end card).
Pure Python (array, wave), so it needs no extra packages. Loudness is normalised later by cut.py (ffmpeg loudnorm).
"""
import array
import math
import random
import sys
import wave

SR = 44100
CHORDS = [  # A minor – F major – C major – G major, with added colour tones (MIDI note numbers)
    (57, 60, 64, 71), (53, 57, 60, 64), (55, 60, 64, 67), (55, 59, 62, 69),
]
BASS = [45, 41, 36, 43]


def freq(note):
    return 440.0 * 2 ** ((note - 69) / 12)


class Track:
    def __init__(self, seconds):
        self.n = int(seconds * SR) + SR
        self.left = array.array('d', bytes(8 * self.n))
        self.right = array.array('d', bytes(8 * self.n))

    def add(self, start, samples, gain=1.0, pan=0.0):
        """Mix mono samples at start (seconds); pan -1 left … 1 right (constant power)."""
        i0 = int(start * SR)
        gl, gr = gain * math.cos((pan + 1) * math.pi / 4), gain * math.sin((pan + 1) * math.pi / 4)
        left, right, n = self.left, self.right, self.n
        for k, v in enumerate(samples):
            i = i0 + k
            if i >= n:
                break
            if i >= 0:
                left[i] += v * gl
                right[i] += v * gr


def env(length, attack, release, total=None):
    """Linear attack, exponential-ish release at the end."""
    total = total or length
    out = []
    for k in range(int(length * SR)):
        t = k / SR
        a = min(1.0, t / attack) if attack else 1.0
        r = min(1.0, max(0.0, (total - t) / release)) if release else 1.0
        out.append(a * r)
    return out


def pad_note(note, seconds, detune):
    """Soft band-limited saw (8 harmonics) with gentle low-pass character."""
    f = freq(note) * 2 ** (detune / 1200)
    e = env(seconds, 0.6, 0.8)
    size = 2048
    harmonics = [(h, 1.0 / h ** 1.6) for h in range(1, 9) if f * h < 6000]
    table = [sum(a * math.sin(2 * math.pi * h * i / size) for h, a in harmonics) for i in range(size)]
    step = f * size / SR
    return [e[k] * table[int(k * step) % size] for k in range(len(e))]


def pluck(note, seconds=0.32):
    f = freq(note)
    w = 2 * math.pi * f / SR
    return [math.exp(-k / SR / 0.11) * (math.sin(w * k) + 0.35 * math.sin(2 * w * k)) * min(1.0, k / 60)
            for k in range(int(seconds * SR))]


def bass_note(note, seconds):
    f = freq(note)
    w = 2 * math.pi * f / SR
    n = int(seconds * SR)
    return [math.tanh(1.6 * math.sin(w * k)) * min(1.0, k / 200) * min(1.0, (n - k) / 400) * math.exp(-k / SR / 0.6)
            for k in range(n)]


def kick():
    out, phase = [], 0.0
    for k in range(int(0.4 * SR)):
        t = k / SR
        phase += 2 * math.pi * (45 + 110 * math.exp(-t / 0.03)) / SR
        out.append(math.sin(phase) * math.exp(-t / 0.16))
    return out


def noise_hit(seconds, decay, rng, highpass=True):
    out, prev = [], 0.0
    for k in range(int(seconds * SR)):
        x = rng.uniform(-1, 1)
        y = x - prev if highpass else (x + prev) / 2
        prev = x
        out.append(y * math.exp(-k / SR / decay))
    return out


def clap(rng):
    tone = [math.sin(2 * math.pi * 190 * k / SR) * math.exp(-k / SR / 0.05) for k in range(int(0.25 * SR))]
    body = noise_hit(0.25, 0.07, rng, highpass=False)
    return [0.6 * a + 0.8 * b for a, b in zip(tone, body)]


def make(seconds, drop=None, outro=None):
    rng = random.Random(7)
    if drop:  # five bars up to the drop, kept between 100 and 120 BPM
        bar = drop / 5
        while 240 / bar > 120:
            bar *= 2
        while 240 / bar < 100:
            bar /= 2
        build_bars = round(drop / bar)
    else:
        bar, build_bars = 240 / 112, 1
    beat, six = bar / 4, bar / 16
    bars = int(seconds / bar) + 2
    end_bar = round(outro / bar) if outro else int((seconds - 1.5) / bar)
    tr = Track(seconds)
    k_s, hat_s, clap_s = kick(), noise_hit(0.06, 0.012, rng), clap(rng)
    arp_order = [0, 1, 2, 3, 2, 1, 2, 3]

    for b in range(min(bars, end_bar + 1)):
        t0 = b * bar
        chord, root = CHORDS[b % 4], BASS[b % 4]
        last = b == end_bar
        length = bar * (3 if last else 1) + 0.8
        for i, note in enumerate(chord):  # pad: two detuned voices spread in stereo
            tr.add(t0, pad_note(note, length, -6), 0.05, -0.5 + i * 0.1)
            tr.add(t0, pad_note(note, length, 6), 0.05, 0.5 - i * 0.1)
        # arpeggio: sixteenths an octave up, quieter during the build, with a soft echo
        level = 0.10 if b >= build_bars else 0.05 + 0.05 * b / max(1, build_bars)
        steps = 16 if not last else 4
        for s in range(steps):
            note = chord[arp_order[s % 8]] + 12
            t = t0 + s * six * (1 if not last else 4)
            p = pluck(note)
            pan = -0.35 if s % 2 else 0.35
            tr.add(t, p, level, pan)
            tr.add(t + 3 * six, p, level * 0.35, -pan)
        if b == build_bars - 1 and drop:  # riser and snare roll into the drop
            n = int(bar * SR)
            tr.add(t0, [rng.uniform(-1, 1) * (k / n) ** 2 for k in range(n)], 0.05)
            for s in range(8, 16):
                tr.add(t0 + s * six, clap_s, 0.08 + 0.12 * (s - 8) / 8)
        if b >= build_bars and not last:  # groove
            for q in range(4):
                tr.add(t0 + q * beat, k_s, 0.55)
                tr.add(t0 + q * beat + beat / 2, hat_s, 0.18, 0.25)
                for e in (0, 2):
                    tr.add(t0 + q * beat + e * six, bass_note(root, beat / 2 - 0.02), 0.20)
                if b % 8 != 7 or q < 2:
                    tr.add(t0 + q * beat + 3 * six, hat_s, 0.07, -0.25)
            tr.add(t0 + beat, clap_s, 0.22)
            tr.add(t0 + 3 * beat, clap_s, 0.22)
        if last:
            tr.add(t0, k_s, 0.5)
            tr.add(t0, bass_note(BASS[b % 4], bar * 2), 0.25)

    # Gentle sidechain-free mix bus: soft clip, fade in and out.
    n = int(seconds * SR)
    fade_in, fade_out = int(0.3 * SR), int(min(2.5, seconds * 0.15) * SR)
    peak = max(max(abs(v) for v in tr.left[:n]), max(abs(v) for v in tr.right[:n])) or 1.0
    frames = array.array('h')
    for k in range(n):
        g = min(1.0, k / fade_in, (n - k) / fade_out) / peak * 0.9
        frames.append(int(32767 * math.tanh(tr.left[k] * g)))
        frames.append(int(32767 * math.tanh(tr.right[k] * g)))
    return frames


if __name__ == '__main__':
    out, seconds = sys.argv[1], float(sys.argv[2])
    drop = float(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3] != '-' else None
    outro = float(sys.argv[4]) if len(sys.argv) > 4 else None
    with wave.open(out, 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(make(seconds, drop, outro).tobytes())

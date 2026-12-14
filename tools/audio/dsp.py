"""Utilidades de sintesis compartidas (numpy puro). Todo el audio de VECTOR ZERO es sintesis propia."""
import wave
import zlib
import numpy as np

SR = 44100


def rng_for(name, seed=2026):
    return np.random.default_rng(zlib.crc32(name.encode('utf-8')) ^ seed)


def mtof(m):
    return 440.0 * 2.0 ** ((np.asarray(m, dtype=float) - 69.0) / 12.0)


def _filt(x, fc, order, high, pad):
    x = np.asarray(x, dtype=float)
    fc = max(float(fc), 1.0)
    if pad:
        if x.ndim == 1:
            x = np.concatenate([x, np.zeros(int(0.06 * SR))])
        else:
            x = np.concatenate([x, np.zeros((int(0.06 * SR), x.shape[1]))])
    n = x.shape[0]
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    r = (f / fc) ** order
    H = (r / np.sqrt(1.0 + r * r)) if high else (1.0 / np.sqrt(1.0 + r * r))
    if x.ndim == 2:
        H = H[:, None]
    return np.fft.irfft(X * H, n=n, axis=0)


def lp(x, fc, order=2, pad=True):
    n = len(x)
    return _filt(x, fc, order, False, pad)[:n]


def hp(x, fc, order=2, pad=True):
    n = len(x)
    return _filt(x, fc, order, True, pad)[:n]


def bp(x, lo, hi, order=2, pad=True):
    return lp(hp(x, lo, order=order, pad=pad), hi, order=order, pad=pad)


def white(n, rng):
    return rng.standard_normal(n)


def osc(kind, ph, duty=0.5):
    p = ph % 1.0
    if kind == 'sine':
        return np.sin(2.0 * np.pi * p)
    if kind == 'square':
        return np.where(p < duty, 1.0, -1.0)
    if kind == 'saw':
        return 2.0 * p - 1.0
    if kind == 'tri':
        return 4.0 * np.abs(p - 0.5) - 1.0
    raise ValueError(kind)


def tone(dur, f0=440.0, f1=None, kind='sine', duty=0.5, a=0.002, d=None, vol=1.0,
         vib=None, trem=None, freq=None):
    if freq is not None:
        f = np.asarray(freq, dtype=float)
        n = len(f)
    else:
        n = max(int(dur * SR), 1)
        tt = np.arange(n) / SR
        f0_s = max(float(f0), 1e-3)
        if f1 is not None:
            f1_s = max(float(f1), 1e-3)
            f = f0_s * (f1_s / f0_s) ** (tt / max(float(dur), 1e-6))
        else:
            f = np.full(n, f0_s)
    tt = np.arange(n) / SR
    if vib:
        f = f * (1.0 + vib[1] * np.sin(2.0 * np.pi * vib[0] * tt))
    ph = np.cumsum(f) / SR
    x = osc(kind, ph, duty)
    if d is None:
        d = (n / SR) / 3.0
    env = np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / max(d, 1e-4))
    if trem:
        env = env * (1.0 - trem[1] + trem[1] * 0.5 * (1.0 + np.sin(2.0 * np.pi * trem[0] * tt)))
    rel = int(0.004 * SR)
    if n > rel:
        env[-rel:] *= np.linspace(1.0, 0.0, rel)
    return x * env * vol


def noise(dur, rng, a=0.001, d=None, lo=None, hi=None, vol=1.0):
    n = max(int(dur * SR), 1)
    tt = np.arange(n) / SR
    x = rng.standard_normal(n)
    if d is None:
        d = max(dur / 3.0, 1e-4)
    x = x * np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / max(d, 1e-4))
    if lo:
        x = hp(x, lo)
    if hi:
        x = lp(x, hi)
    return x * vol


def noise_sweep(dur, fc0, fc1, rng, a=0.002, d=None, vol=1.0, k=8):
    n = max(int(dur * SR), 1)
    tt = np.arange(n) / SR
    w = rng.standard_normal(n)
    cuts = np.geomspace(max(float(fc0), 1.0), max(float(fc1), 1.0), k)
    pos = np.linspace(0.0, k - 1.0, n)
    out = np.zeros(n)
    for i, c in enumerate(cuts):
        wt = np.clip(1.0 - np.abs(pos - i), 0.0, 1.0)
        out += wt * lp(w, c)
    if d is None:
        d = max(dur / 3.0, 1e-4)
    out = out * np.minimum(1.0, tt / max(a, 1e-4)) * np.exp(-tt / max(d, 1e-4))
    return out * vol


def bitcrush(x, bits=None, hold=1):
    x = np.asarray(x, dtype=float)
    n = len(x)
    if hold > 1:
        x = np.repeat(x[::hold], hold)[:n]
    if bits:
        q = 2 ** (bits - 1)
        m = max(np.max(np.abs(x)), 1e-9)
        x = np.round(x / m * q) / q * m
    return x


def dist(x, drive=2.0):
    x = np.asarray(x, dtype=float)
    m = max(np.max(np.abs(x)), 1e-9)
    return np.tanh(x / m * drive) / np.tanh(drive) * m


def place(out, x, at_samples, vol=1.0):
    i = int(at_samples)
    if i < 0 or i >= len(out):
        return
    seg = x[:len(out) - i]
    out[i:i + len(seg)] += seg * vol


def write_wav(path, x, sr=SR, channels=1):
    x = np.clip(x, -1.0, 1.0)
    pcm = np.round(x * 32767.0).astype('<i2')
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(channels)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(pcm.tobytes())

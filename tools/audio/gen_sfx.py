"""Genera assets/audio/sfx/<id>.wav por sintesis propia (44100 Hz, 16 bit, mono, pico -1 dBFS).
Uso: python tools/audio/gen_sfx.py [id ...]   (semilla fija por id: salida reproducible; sin ids, todos)"""
import sys
from pathlib import Path
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dsp import SR, rng_for, lp, hp, bp, osc, tone, noise, noise_sweep, bitcrush, dist, place, write_wav

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'audio' / 'sfx'
PEAK = 10.0 ** (-1.0 / 20.0)
REG = {}
R = None

LOOPS = frozenset({'misil_vuelo', 'alerta_misil', 'turbo_loop', 'motor_loop', 'escudo_bajo'})
CONTINUOUS_LOOPS = frozenset({'misil_vuelo', 'turbo_loop', 'motor_loop'})


def sfx(fn):
    REG[fn.__name__] = fn
    return fn


def mix(parts, dur):
    out = np.zeros(int(round(dur * SR)))
    for x, at, v in parts:
        place(out, x, round(at * SR), v)
    return out


def arp(notes, step, kind='square', duty=0.5, d=0.08, vol=1.0, tail=0.06, a=0.002):
    dur = step * len(notes) + tail
    out = np.zeros(int(round(dur * SR)))
    for i, f in enumerate(notes):
        place(out, tone(step + tail, f, kind=kind, duty=duty, a=a, d=d, vol=vol), round(i * step * SR))
    return out


def steppy(dur, step, fmin, fmax):
    n = int(round(dur * SR))
    k = int(np.ceil(dur / step))
    fr = np.exp(R.uniform(np.log(fmin), np.log(fmax), k))
    return np.resize(np.repeat(fr, max(int(round(step * SR)), 1)), n)


def shape(x, a, d):
    t = np.arange(len(x)) / SR
    return x * np.minimum(1.0, t / max(a, 1e-4)) * np.exp(-t / max(d, 1e-4))


def explo(dur, vol=1.0, low=110.0, hi_sweep=5500.0):
    return mix([
        (noise_sweep(dur, hi_sweep, 140.0, R, a=0.002, d=dur / 3.2), 0.0, 1.0 * vol),
        (tone(dur, low, low / 4.0, 'sine', a=0.002, d=dur / 3.0, vol=1.2 * vol), 0.0, 1.0),
    ], dur)


def _laser_var(f0, f1, sub0, sub1, dur):
    x = mix([
        (tone(dur, f0, f1, 'saw', a=0.0015, d=0.045, vol=0.85), 0.0, 1.0),
        (tone(dur, f0 * 1.5, f1 * 1.4, 'square', duty=0.25, a=0.001, d=0.032, vol=0.45), 0.0, 1.0),
        (tone(dur, sub0, sub1, 'sine', a=0.0015, d=0.055, vol=0.55), 0.0, 1.0),
        (noise(0.045, R, a=0.001, d=0.012, lo=1200.0, hi=5500.0, vol=0.35), 0.0, 1.0),
    ], dur)
    return lp(x, 6800.0)


# ---------------- Armas propias ----------------

@sfx
def laser_1():
    return _laser_var(1320.0, 290.0, 420.0, 110.0, 0.14)


@sfx
def laser_2():
    return _laser_var(1400.0, 315.0, 450.0, 118.0, 0.135)


@sfx
def laser_3():
    return _laser_var(1245.0, 270.0, 395.0, 102.0, 0.145)


@sfx
def laser_cargado():
    dur = 0.75
    n = int(round(dur * SR))
    ramp = np.linspace(0.28, 1.0, n)
    x = mix([
        (tone(0.06, 480.0, 620.0, 'sine', a=0.002, d=0.03, vol=0.35), 0.0, 1.0),
        (tone(dur, 210.0, 1520.0, 'sine', a=0.008, d=2.8, vol=0.75, trem=(26.0, 0.35)), 0.0, 1.0),
        (tone(dur, 105.0, 760.0, 'saw', a=0.015, d=2.8, vol=0.35), 0.0, 1.0),
        (tone(dur, 420.0, 3040.0, 'tri', a=0.02, d=2.5, vol=0.18), 0.0, 1.0),
        (noise(dur, R, a=0.01, d=1.5, lo=3200.0, hi=8500.0, vol=0.14), 0.0, 1.0),
    ], dur)
    return lp(x * ramp, 6500.0)


@sfx
def rayo_perforante():
    dur = 0.55
    x = mix([
        (tone(dur, 2400.0, 130.0, 'saw', a=0.002, d=0.19, vol=0.65), 0.0, 1.0),
        (tone(dur, 1200.0, 85.0, 'square', duty=0.3, a=0.002, d=0.16, vol=0.45), 0.0, 1.0),
        (tone(0.45, 135.0, 42.0, 'sine', a=0.002, d=0.14, vol=1.05), 0.0, 1.0),
        (noise_sweep(dur, 7500.0, 420.0, R, a=0.002, d=0.14, vol=0.55), 0.0, 1.0),
    ], dur)
    return lp(dist(x, 2.4), 7200.0)


@sfx
def misil_lanzamiento():
    dur = 0.38
    x = mix([
        (tone(0.06, 260.0, 95.0, 'square', duty=0.35, a=0.001, d=0.02, vol=0.55), 0.0, 1.0),
        (noise(0.05, R, a=0.001, d=0.015, lo=1500.0, hi=5500.0, vol=0.5), 0.0, 1.0),
        (tone(0.32, 340.0, 1180.0, 'saw', a=0.006, d=0.14, vol=0.42, vib=(22.0, 0.03)), 0.03, 1.0),
        (noise_sweep(0.34, 900.0, 4800.0, R, a=0.008, d=0.15, vol=0.65), 0.03, 1.0),
    ], dur)
    return lp(x, 6500.0)


@sfx
def misil_vuelo():
    dur = 1.00
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Ruido filtrado circularmente (pad=False) + modulación periódica exacta en dur
    nz = lp(hp(R.standard_normal(n), 450.0, pad=False), 3800.0, pad=False)
    nz *= 0.8 + 0.2 * np.sin(2.0 * np.pi * 6.0 * t)
    f_core = round(190.0 * dur) / dur
    f_whine = round(570.0 * dur) / dur
    core = np.sin(2.0 * np.pi * f_core * t) * 0.35
    whine = osc('saw', f_whine * t) * 0.14
    whine = lp(whine, 1800.0, pad=False)
    x = nz * 0.65 + core + whine
    return lp(x, 4500.0, pad=False)


@sfx
def lock_on():
    dur = 0.10
    x = mix([
        (tone(dur, 1280.0, 1480.0, 'sine', a=0.0015, d=0.035, vol=0.8), 0.0, 1.0),
        (tone(dur, 2560.0, 2960.0, 'tri', a=0.0015, d=0.025, vol=0.35), 0.0, 1.0),
    ], dur)
    return lp(x, 5500.0)


@sfx
def lock_listo():
    dur = 0.22
    x = mix([
        (tone(0.08, 1396.9, None, 'sine', a=0.0015, d=0.04, vol=0.7), 0.0, 1.0),
        (tone(0.13, 2093.0, None, 'sine', a=0.0015, d=0.06, vol=0.85), 0.08, 1.0),
        (tone(0.13, 3136.0, None, 'tri', a=0.0015, d=0.04, vol=0.25), 0.08, 1.0),
    ], dur)
    return lp(x, 6500.0)


@sfx
def alerta_misil():
    dur = 0.50
    x = mix([
        (tone(0.11, 1480.0, 1280.0, 'square', duty=0.35, a=0.002, d=0.06, vol=0.75), 0.0, 1.0),
        (tone(0.11, 1480.0, 1280.0, 'sine', a=0.002, d=0.06, vol=0.45), 0.0, 1.0),
        (tone(0.11, 1480.0, 1280.0, 'square', duty=0.35, a=0.002, d=0.06, vol=0.75), 0.22, 1.0),
        (tone(0.11, 1480.0, 1280.0, 'sine', a=0.002, d=0.06, vol=0.45), 0.22, 1.0),
    ], dur)
    return lp(x, 4200.0)


# ---------------- Defensa, daño y explosiones ----------------

@sfx
def impacto_escudo():
    dur = 0.26
    parts = [
        (tone(0.18, 920.0, 420.0, 'sine', a=0.0015, d=0.08, vol=0.75), 0.0, 1.0),
        (tone(0.22, 1540.0, 980.0, 'tri', a=0.0015, d=0.09, vol=0.45), 0.0, 1.0),
        (tone(0.24, 2480.0, None, 'sine', a=0.002, d=0.07, vol=0.3), 0.0, 1.0),
        (noise(0.08, R, a=0.001, d=0.025, lo=2200.0, hi=8000.0, vol=0.35), 0.0, 1.0),
    ]
    return lp(mix(parts, dur), 7500.0)


@sfx
def impacto_casco():
    dur = 0.34
    x = mix([
        (tone(0.18, 190.0, 48.0, 'sine', a=0.0015, d=0.08, vol=1.05), 0.0, 1.0),
        (tone(0.24, 380.0, 82.0, 'saw', a=0.002, d=0.09, vol=0.7, vib=(28.0, 0.06)), 0.0, 1.0),
        (bitcrush(noise(0.16, R, a=0.001, d=0.045, lo=280.0, hi=3800.0, vol=0.7), bits=6, hold=2), 0.0, 1.0),
        (tone(0.12, 860.0, 720.0, 'square', duty=0.3, a=0.002, d=0.05, vol=0.25), 0.06, 1.0),
    ], dur)
    return lp(dist(x, 1.8), 4800.0)


@sfx
def impacto_enemigo():
    dur = 0.12
    x = mix([
        (tone(dur, 260.0, 75.0, 'sine', a=0.001, d=0.04, vol=0.9), 0.0, 1.0),
        (tone(0.09, 540.0, 140.0, 'square', duty=0.3, a=0.001, d=0.025, vol=0.35), 0.0, 1.0),
        (noise(0.06, R, a=0.001, d=0.015, lo=700.0, hi=3800.0, vol=0.5), 0.0, 1.0),
    ], dur)
    return lp(x, 4500.0)


@sfx
def explosion_chica():
    x = explo(0.42, vol=0.95, low=150.0, hi_sweep=6000.0)
    place(x, bitcrush(noise(0.14, R, d=0.04, hi=4200.0, vol=0.35), bits=6), 0)
    return dist(lp(x, 5500.0), 1.6)


@sfx
def explosion_mediana():
    x = explo(0.75, vol=1.0, low=115.0, hi_sweep=5400.0)
    place(x, tone(0.65, 58.0, 28.0, 'saw', d=0.25, vol=0.32), 0)
    return dist(lp(x, 5000.0), 1.9)


@sfx
def explosion_grande():
    dur = 1.15
    x = explo(dur, vol=1.05, low=95.0, hi_sweep=4800.0)
    place(x, explo(0.70, vol=0.65, low=72.0, hi_sweep=3500.0), round(0.14 * SR))
    place(x, tone(0.95, 48.0, 24.0, 'saw', d=0.42, vol=0.38), 0)
    return dist(lp(x, 4800.0), 2.1)


@sfx
def explosion_jefe():
    dur = 2.20
    x = np.zeros(int(round(dur * SR)))
    hits = ((0.0, 0.72, 130.0), (0.22, 0.65, 115.0), (0.46, 0.78, 105.0),
            (0.74, 0.85, 95.0), (1.08, 1.10, 82.0))
    for at, v, low in hits:
        d_sub = 0.55 if at < 1.0 else 1.05
        place(x, explo(d_sub, vol=v, low=low, hi_sweep=5000.0), round(at * SR))
    place(x, bitcrush(tone(1.6, 520.0, 26.0, 'saw', a=0.005, d=0.75, vol=0.4), bits=6, hold=2), round(0.2 * SR))
    place(x, tone(1.1, 60.0, 22.0, 'sine', a=0.005, d=0.55, vol=0.85), round(1.08 * SR))
    return lp(dist(x, 2.0), 5200.0)


# ---------------- Vuelo y maniobras ----------------

@sfx
def barrel_roll():
    dur = 0.48
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    whoosh = noise_sweep(dur, 480.0, 3600.0, R, a=0.008, d=0.22, vol=0.8)
    whoosh *= 0.45 + 0.55 * np.sin(np.pi * t / dur)
    doppler = tone(dur, 220.0, 560.0, 'tri', a=0.008, d=0.24, vol=0.38, vib=(10.0, 0.02))
    return lp(whoosh + doppler, 5800.0)


@sfx
def desvio_perfecto():
    dur = 0.42
    x = mix([
        (tone(0.36, 1760.0, None, 'sine', a=0.001, d=0.14, vol=0.75), 0.0, 1.0),
        (tone(0.36, 1760.0 * 2.41, None, 'sine', a=0.001, d=0.08, vol=0.45), 0.0, 1.0),
        (tone(0.32, 1760.0 * 3.92, None, 'sine', a=0.001, d=0.05, vol=0.25), 0.0, 1.0),
        (arp([1975.5, 2637.0, 3520.0], 0.04, 'sine', d=0.10, vol=0.35, tail=0.12), 0.03, 1.0),
        (noise(0.12, R, a=0.001, d=0.035, lo=3500.0, hi=9000.0, vol=0.35), 0.0, 1.0),
    ], dur)
    return lp(x, 9000.0)


@sfx
def turbo_inicio():
    dur = 0.50
    x = mix([
        (tone(0.16, 140.0, 52.0, 'sine', a=0.002, d=0.07, vol=0.9), 0.0, 1.0),
        (noise(0.12, R, a=0.002, d=0.045, lo=300.0, hi=2600.0, vol=0.65), 0.0, 1.0),
        (tone(dur, 95.0, 460.0, 'saw', a=0.008, d=0.32, vol=0.55), 0.0, 1.0),
        (noise_sweep(dur, 350.0, 4200.0, R, a=0.01, d=0.28, vol=0.65), 0.02, 1.0),
    ], dur)
    return lp(dist(x, 1.8), 5500.0)


@sfx
def turbo_loop():
    dur = 1.20
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f_sub = round(75.0 * dur) / dur
    f_mid = round(150.0 * dur) / dur
    f_top = round(300.0 * dur) / dur
    hum = (np.sin(2.0 * np.pi * f_sub * t) * 0.5 +
           osc('saw', f_mid * t) * 0.25 +
           osc('tri', f_top * t) * 0.15)
    hum = lp(hum, 1200.0, pad=False)
    jet = lp(hp(R.standard_normal(n), 280.0, pad=False), 3200.0, pad=False)
    mod = 0.88 + 0.12 * np.sin(2.0 * np.pi * 5.0 * t)
    return lp((hum * 0.6 + jet * 0.55) * mod, 3600.0, pad=False)


@sfx
def freno():
    dur = 0.40
    x = mix([
        (shape(noise_sweep(dur, 4800.0, 650.0, R), 0.006, 0.16), 0.0, 0.85),
        (tone(dur, 520.0, 130.0, 'tri', a=0.004, d=0.18, vol=0.55), 0.0, 1.0),
        (noise(0.18, R, a=0.002, d=0.07, lo=2200.0, hi=7000.0, vol=0.3), 0.0, 1.0),
    ], dur)
    return lp(x, 6500.0)


@sfx
def aerofreno():
    # v1.2: chasquido mecanico de los paneles al abrirse + rafaga de aire que se calma (aerofrenos).
    dur = 1.10
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    clack = mix([
        (noise(0.035, R, a=0.0005, d=0.012, lo=1800.0, hi=6500.0, vol=0.9), 0.0, 1.0),
        (tone(0.09, 210.0, 120.0, 'square', duty=0.3, a=0.001, d=0.03, vol=0.45), 0.0, 1.0),
        (noise(0.03, R, a=0.0005, d=0.01, lo=2500.0, hi=7500.0, vol=0.5), 0.05, 1.0),
    ], dur)
    aire = R.standard_normal(n)
    env = np.minimum(1.0, t / 0.08) * np.exp(-t / 0.55)
    lfo = 1.0 + 0.25 * np.sin(2.0 * np.pi * 7.0 * t) * np.exp(-t / 0.4)
    aire = lp(hp(aire, 300.0, pad=False), 2600.0, pad=False) * env * lfo * 0.75
    silbido = bp(R.standard_normal(n), 900.0, 1500.0, pad=False) * env * 0.25
    return lp(clack + aire + silbido, 7000.0)


@sfx
def sobrepaso():
    # v1.2: el perseguidor se pasa por delante (overshoot): pasada con Doppler (tono que cae) y rafaga de aire.
    dur = 0.95
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    centro = 0.30
    env = np.exp(-((t - centro) / 0.17) ** 2) + 0.25 * np.exp(-t / 0.05)
    f = 420.0 - 260.0 * np.tanh((t - centro) / 0.12)
    fase = 2.0 * np.pi * np.cumsum(f) / SR
    motor = (osc('saw', fase / (2.0 * np.pi)) * 0.35 + np.sin(fase * 0.5) * 0.4) * env
    aire = lp(hp(R.standard_normal(n), 400.0, pad=False), 3200.0, pad=False) * env * 0.6
    return lp(motor + aire, 6000.0)


@sfx
def motor_loop():
    dur = 1.50
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    f0 = round(92.0 * dur) / dur
    f1 = round(184.0 * dur) / dur
    f2 = round(276.0 * dur) / dur
    eng = (np.sin(2.0 * np.pi * f0 * t) * 0.55 +
           osc('tri', f1 * t) * 0.30 +
           osc('saw', f2 * t) * 0.15)
    eng = lp(eng, 900.0, pad=False)
    air = lp(hp(R.standard_normal(n), 180.0, pad=False), 1600.0, pad=False) * 0.28
    lfo = 0.92 + 0.08 * np.sin(2.0 * np.pi * 4.0 * t)
    return lp((eng + air) * lfo, 1800.0, pad=False)


@sfx
def vuelta_u():
    dur = 0.85
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    # Barrido aerodinámico en arco (sube y vuelve) + caída de tono Immelmann
    f_arc = 260.0 + 360.0 * np.sin(np.pi * t / dur)
    arc = tone(dur, 0.0, freq=f_arc, kind='saw', a=0.01, d=0.45, vol=0.35)
    sw = noise_sweep(0.42, 500.0, 4200.0, R, a=0.01, d=0.2, vol=0.7)
    sw2 = noise_sweep(0.43, 4000.0, 600.0, R, a=0.01, d=0.22, vol=0.65)
    x = mix([
        (arc, 0.0, 1.0),
        (sw, 0.0, 1.0),
        (sw2, 0.42, 1.0),
        (tone(0.18, 120.0, 65.0, 'sine', a=0.003, d=0.08, vol=0.6), 0.0, 1.0),
    ], dur)
    return lp(x, 5500.0)


@sfx
def emp_carga():
    dur = 0.65
    n = int(round(dur * SR))
    ramp = np.linspace(0.30, 1.0, n)
    x = mix([
        (tone(0.08, 320.0, 440.0, 'square', duty=0.3, a=0.002, d=0.03, vol=0.35), 0.0, 1.0),
        (tone(dur, 130.0, 1080.0, 'saw', a=0.008, d=2.0, vol=0.55, trem=(18.0, 0.45)), 0.0, 1.0),
        (tone(dur, 260.0, 2160.0, 'sine', a=0.01, d=2.0, vol=0.45), 0.0, 1.0),
        (noise(dur, R, a=0.01, d=1.2, lo=1800.0, hi=7000.0, vol=0.22), 0.0, 1.0),
    ], dur)
    return lp(x * ramp, 6500.0)


@sfx
def emp_detonacion():
    dur = 1.10
    # Chispazo inicial + caída breve de subgrave + gran pulso electromagnético
    n = int(round(dur * SR))
    x = mix([
        (noise(0.08, R, a=0.001, d=0.025, lo=2500.0, hi=9000.0, vol=0.75), 0.0, 1.0),
        (tone(0.08, 1800.0, 220.0, 'saw', a=0.001, d=0.03, vol=0.55), 0.0, 1.0),
        (tone(0.85, 190.0, 26.0, 'sine', a=0.002, d=0.32, vol=1.25), 0.09, 1.0),
        (tone(0.70, 380.0, 52.0, 'tri', a=0.003, d=0.25, vol=0.45, vib=(16.0, 0.08)), 0.09, 1.0),
        (noise_sweep(0.85, 5200.0, 130.0, R, a=0.004, d=0.28, vol=0.65), 0.09, 1.0),
    ], dur)
    return lp(dist(x, 1.7), 6200.0)[:n]


# ---------------- Mundo, objetivos y estado ----------------

@sfx
def recogible():
    x = mix([
        (arp([659.25, 880.0, 1318.5], 0.055, 'tri', d=0.07, vol=0.75, tail=0.08), 0.0, 1.0),
        (arp([1318.5, 1760.0, 2637.0], 0.055, 'sine', d=0.06, vol=0.3, tail=0.08), 0.0, 1.0),
    ], 0.25)
    return lp(x, 6000.0)


@sfx
def coleccionable():
    dur = 0.55
    x = mix([
        (arp([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.065, 'sine', d=0.16, vol=0.65, tail=0.22), 0.0, 1.0),
        (arp([1046.5, 1318.5, 1567.98, 2093.0, 2637.0], 0.065, 'tri', d=0.11, vol=0.22, tail=0.20), 0.0, 1.0),
        (tone(0.45, 261.63, 523.25, 'sine', a=0.02, d=0.25, vol=0.35), 0.0, 1.0),
    ], dur)
    return lp(x, 7500.0)


@sfx
def secreto():
    dur = 0.70
    x = mix([
        (arp([440.0, 554.37, 659.25, 830.61, 1108.73, 1318.5], 0.075, 'sine', d=0.22, vol=0.6, tail=0.25), 0.0, 1.0),
        (arp([880.0, 1108.73, 1318.5, 1661.22, 2217.46, 2637.0], 0.075, 'tri', d=0.14, vol=0.2, tail=0.25), 0.0, 1.0),
        (noise(0.45, R, a=0.02, d=0.18, lo=4200.0, hi=9000.0, vol=0.12), 0.0, 1.0),
    ], dur)
    return lp(x, 8000.0)


@sfx
def contenedor_abre():
    dur = 0.55
    x = mix([
        (noise(0.05, R, a=0.001, d=0.015, lo=1600.0, hi=6000.0, vol=0.75), 0.0, 1.0),
        (tone(0.08, 720.0, 420.0, 'square', duty=0.3, a=0.001, d=0.025, vol=0.35), 0.0, 1.0),
        (shape(noise_sweep(0.26, 900.0, 4200.0, R), 0.02, 0.10), 0.05, 0.65),
        (arp([783.99, 987.77, 1174.66, 1567.98], 0.055, 'sine', d=0.12, vol=0.5, tail=0.16), 0.20, 1.0),
    ], dur)
    return lp(x, 7200.0)


@sfx
def rescate_ok():
    dur = 0.75
    parts = [
        (arp([523.25, 659.25, 783.99, 1046.5], 0.085, 'tri', d=0.18, vol=0.6, tail=0.25), 0.0, 1.0),
        (arp([523.25, 659.25, 783.99, 1046.5], 0.085, 'saw', d=0.14, vol=0.22, tail=0.25), 0.0, 1.0),
    ]
    for f in (523.25, 659.25, 783.99, 1046.5):
        parts.append((tone(0.45, f, None, 'tri', a=0.01, d=0.25, vol=0.28), 0.28, 1.0))
    return lp(mix(parts, dur), 5800.0)


@sfx
def checkpoint():
    dur = 0.42
    x = mix([
        (tone(0.14, 783.99, None, 'sine', a=0.002, d=0.06, vol=0.65), 0.0, 1.0),
        (tone(0.28, 1174.66, None, 'sine', a=0.002, d=0.12, vol=0.8), 0.10, 1.0),
        (tone(0.28, 1567.98, None, 'tri', a=0.002, d=0.10, vol=0.35), 0.10, 1.0),
    ], dur)
    return lp(x, 6500.0)


@sfx
def combo_sube():
    dur = 0.16
    x = mix([
        (tone(0.08, 660.0, 990.0, 'tri', a=0.0015, d=0.035, vol=0.75), 0.0, 1.0),
        (tone(0.12, 990.0, 1320.0, 'sine', a=0.0015, d=0.055, vol=0.65), 0.04, 1.0),
    ], dur)
    return lp(x, 5500.0)


@sfx
def combo_pierde():
    dur = 0.32
    x = mix([
        (tone(0.16, 440.0, 290.0, 'saw', a=0.002, d=0.08, vol=0.55), 0.0, 1.0),
        (tone(0.24, 290.0, 135.0, 'tri', a=0.002, d=0.11, vol=0.7), 0.08, 1.0),
    ], dur)
    return lp(x, 2600.0)


@sfx
def escudo_bajo():
    dur = 0.60
    x = mix([
        (tone(0.14, 620.0, 560.0, 'tri', a=0.003, d=0.07, vol=0.75), 0.0, 1.0),
        (tone(0.14, 930.0, 840.0, 'sine', a=0.003, d=0.06, vol=0.35), 0.0, 1.0),
        (tone(0.14, 520.0, 470.0, 'tri', a=0.003, d=0.07, vol=0.75), 0.28, 1.0),
        (tone(0.14, 780.0, 705.0, 'sine', a=0.003, d=0.06, vol=0.35), 0.28, 1.0),
    ], dur)
    return lp(x, 3200.0)


# ---------------- Medallas ----------------

@sfx
def medalla_bronce():
    dur = 0.55
    x = mix([
        (arp([392.0, 493.88, 587.33], 0.09, 'tri', d=0.16, vol=0.7, tail=0.25), 0.0, 1.0),
        (tone(0.35, 196.0, None, 'sine', a=0.01, d=0.2, vol=0.45), 0.18, 1.0),
    ], dur)
    return lp(x, 4200.0)


@sfx
def medalla_plata():
    dur = 0.75
    x = mix([
        (arp([440.0, 554.37, 659.25, 880.0], 0.085, 'tri', d=0.18, vol=0.65, tail=0.3), 0.0, 1.0),
        (arp([880.0, 1108.73, 1318.5, 1760.0], 0.085, 'sine', d=0.14, vol=0.25, tail=0.3), 0.0, 1.0),
    ], dur)
    return lp(x, 6000.0)


@sfx
def medalla_oro():
    dur = 1.05
    parts = [
        (arp([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.08, 'tri', d=0.22, vol=0.6, tail=0.35), 0.0, 1.0),
        (arp([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.08, 'saw', d=0.16, vol=0.22, tail=0.35), 0.0, 1.0),
    ]
    for f in (523.25, 659.25, 783.99, 1046.5):
        parts.append((tone(0.65, f, None, 'sine', a=0.01, d=0.35, vol=0.3), 0.36, 1.0))
    return lp(mix(parts, dur), 6800.0)


@sfx
def medalla_as():
    dur = 1.40
    parts = [
        (arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0], 0.075, 'tri', d=0.24, vol=0.55, tail=0.45), 0.0, 1.0),
        (arp([523.25, 659.25, 783.99, 1046.5, 1318.5, 1567.98, 2093.0], 0.075, 'saw', d=0.18, vol=0.22, tail=0.45), 0.0, 1.0),
        (noise(0.5, R, a=0.05, d=0.22, lo=4500.0, hi=9500.0, vol=0.12), 0.45, 1.0),
    ]
    for f in (261.63, 523.25, 659.25, 783.99, 1046.5, 1567.98):
        parts.append((tone(0.85, f, None, 'sine', a=0.015, d=0.48, vol=0.24), 0.50, 1.0))
    return lp(mix(parts, dur), 8000.0)


# ---------------- UI ----------------

@sfx
def ui_mover():
    return lp(tone(0.06, 560.0, 680.0, 'tri', a=0.0015, d=0.022, vol=0.8), 2800.0)


@sfx
def ui_aceptar():
    x = mix([
        (arp([659.25, 987.77], 0.055, 'tri', d=0.065, vol=0.75, tail=0.06), 0.0, 1.0),
        (arp([659.25, 987.77], 0.055, 'square', duty=0.3, d=0.045, vol=0.2, tail=0.06), 0.0, 1.0),
    ], 0.16)
    return lp(x, 3800.0)


@sfx
def ui_volver():
    x = mix([
        (tone(0.14, 720.0, 410.0, 'tri', a=0.0015, d=0.065, vol=0.8), 0.0, 1.0),
        (tone(0.14, 720.0, 410.0, 'square', duty=0.35, a=0.0015, d=0.045, vol=0.2), 0.0, 1.0),
    ], 0.15)
    return lp(x, 3200.0)


@sfx
def ui_comprar():
    dur = 0.38
    x = mix([
        (arp([783.99, 1046.5, 1567.98], 0.065, 'tri', d=0.09, vol=0.65, tail=0.15), 0.0, 1.0),
        (tone(0.24, 2093.0, None, 'sine', a=0.002, d=0.09, vol=0.35), 0.13, 1.0),
    ], dur)
    return lp(x, 5500.0)


@sfx
def ui_error():
    dur = 0.24
    x = mix([
        (tone(0.09, 185.0, 165.0, 'saw', a=0.002, d=0.055, vol=0.75), 0.0, 1.0),
        (tone(0.12, 145.0, 125.0, 'saw', a=0.002, d=0.075, vol=0.85), 0.10, 1.0),
    ], dur)
    return lp(bitcrush(x, bits=6), 1900.0)


# ---------------- Radio (timbres únicos por personaje, GDD §11.4) ----------------

@sfx
def radio_beep_mateo():
    dur = 0.065
    x = mix([
        (tone(dur, 520.0, 535.0, 'tri', a=0.0015, d=0.032, vol=0.85), 0.0, 1.0),
        (tone(dur, 520.0, 535.0, 'sine', a=0.0015, d=0.038, vol=0.45), 0.0, 1.0),
    ], dur)
    return lp(x, 2600.0)


@sfx
def radio_beep_clara():
    dur = 0.060
    x = mix([
        (tone(dur, 740.0, 775.0, 'sine', a=0.0015, d=0.028, vol=0.8), 0.0, 1.0),
        (tone(dur, 1480.0, 1550.0, 'tri', a=0.0015, d=0.022, vol=0.25), 0.0, 1.0),
    ], dur)
    return lp(x, 3800.0)


@sfx
def radio_beep_krane():
    dur = 0.075
    x = mix([
        (tone(dur, 380.0, 365.0, 'saw', a=0.0015, d=0.036, vol=0.65), 0.0, 1.0),
        (tone(dur, 190.0, 182.0, 'tri', a=0.0015, d=0.04, vol=0.45), 0.0, 1.0),
    ], dur)
    return bp(x, 160.0, 2200.0)


@sfx
def radio_beep_mendez():
    dur = 0.070
    x = mix([
        (tone(dur, 460.0, 460.0, 'square', duty=0.35, a=0.0015, d=0.032, vol=0.55), 0.0, 1.0),
        (tone(dur, 460.0, 460.0, 'tri', a=0.0015, d=0.036, vol=0.60), 0.0, 1.0),
    ], dur)
    return bp(x, 220.0, 2400.0)


@sfx
def radio_beep_abaco():
    dur = 0.085
    x = mix([
        (tone(dur, 290.0, 290.0, 'square', duty=0.4, a=0.0015, d=0.045, vol=0.45), 0.0, 1.0),
        (tone(dur, 435.0, 435.0, 'saw', a=0.0015, d=0.045, vol=0.45), 0.0, 1.0),
        (tone(dur, 870.0, 862.0, 'sine', a=0.0015, d=0.035, vol=0.25, trem=(38.0, 0.5)), 0.0, 1.0),
    ], dur)
    return bp(bitcrush(x, bits=7), 200.0, 3400.0)


# ---------------- Jefes y cinemática / alertas ----------------

@sfx
def jefe_aviso():
    dur = 1.35
    parts = [
        (tone(0.30, 240.0 if k % 2 == 0 else 180.0, 210.0 if k % 2 == 0 else 155.0,
              'saw', a=0.006, d=0.22, vol=0.72), k * 0.32, 1.0)
        for k in range(4)
    ]
    parts += [
        (tone(0.55, 72.0, 34.0, 'sine', a=0.005, d=0.35, vol=0.85), 0.0, 1.0),
        (tone(0.55, 72.0, 34.0, 'sine', a=0.005, d=0.35, vol=0.85), 0.64, 1.0),
    ]
    return lp(dist(mix(parts, dur), 2.4), 3400.0)


@sfx
def jefe_fase():
    dur = 1.05
    x = mix([
        (tone(0.68, 110.0, 560.0, 'saw', a=0.01, d=0.48, vol=0.65, vib=(20.0, 0.04)), 0.0, 1.0),
        (tone(0.40, 110.0, 28.0, 'sine', a=0.002, d=0.26, vol=1.1), 0.65, 1.0),
        (noise_sweep(0.38, 5400.0, 190.0, R, a=0.002, d=0.14, vol=0.75), 0.65, 1.0),
    ], dur)
    n_pre = int(0.5 * SR)
    x[:n_pre] = bitcrush(x[:n_pre], bits=7, hold=2)
    return lp(dist(x, 2.0), 5600.0)


@sfx
def transicion_whoosh():
    dur = 0.48
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / dur, 0.0, 1.0)) ** 0.7
    sw = noise_sweep(dur, 320.0, 4800.0, R, a=0.005, d=0.35, vol=0.85) * env
    sub = tone(dur, 180.0, 68.0, 'tri', a=0.005, d=0.24, vol=0.45)
    return lp(sw + sub, 5800.0)


@sfx
def alarma_nave():
    dur = 0.65
    x = mix([
        (tone(0.22, 880.0, 620.0, 'saw', a=0.003, d=0.14, vol=0.75), 0.0, 1.0),
        (tone(0.22, 440.0, 310.0, 'square', duty=0.4, a=0.003, d=0.14, vol=0.35), 0.0, 1.0),
        (tone(0.22, 880.0, 620.0, 'saw', a=0.003, d=0.14, vol=0.75), 0.32, 1.0),
        (tone(0.22, 440.0, 310.0, 'square', duty=0.4, a=0.003, d=0.14, vol=0.35), 0.32, 1.0),
    ], dur)
    return lp(dist(x, 1.5), 3800.0)


# ---------------- v1.2 · Enemigos nuevos (paquete P) ----------------

@sfx
def aviso_ariete():
    # Bramido del Ariete: gruñido grave que sube y se ensucia (0,9 s, lo que dura su aviso).
    dur = 0.9
    n = int(round(dur * SR))
    ramp = np.linspace(0.35, 1.0, n)
    x = mix([
        (tone(dur, 62.0, 150.0, 'saw', a=0.03, d=3.0, vol=0.9, vib=(7.0, 0.04)), 0.0, 1.0),
        (tone(dur, 124.0, 300.0, 'square', duty=0.3, a=0.05, d=3.0, vol=0.35), 0.0, 1.0),
        (noise(dur, R, a=0.05, d=2.0, lo=90.0, hi=900.0, vol=0.45), 0.0, 1.0),
    ], dur)
    return lp(dist(x * ramp, 2.6), 2600.0)


@sfx
def aviso_divisor():
    # Hidra: tres burbujas ascendentes (0,5 s).
    dur = 0.5
    parts = [(tone(0.12, f, f * 1.35, 'square', duty=0.25, a=0.002, d=0.05, vol=0.6, vib=(30.0, 0.05)), k * 0.13, 1.0)
             for k, f in enumerate((520.0, 700.0, 940.0))]
    parts.append((tone(0.4, 260.0, 470.0, 'tri', a=0.01, d=0.2, vol=0.35), 0.0, 1.0))
    return lp(mix(parts, dur), 5200.0)


@sfx
def division():
    # Hidra que se parte: chasquido húmedo + tres tonos que se separan.
    dur = 0.5
    x = mix([
        (noise(0.12, R, a=0.001, d=0.04, lo=600.0, hi=6000.0, vol=0.8), 0.0, 1.0),
        (tone(0.35, 900.0, 380.0, 'tri', a=0.002, d=0.12, vol=0.5), 0.03, 1.0),
        (tone(0.35, 1150.0, 520.0, 'tri', a=0.002, d=0.12, vol=0.45), 0.06, 1.0),
        (tone(0.35, 700.0, 260.0, 'tri', a=0.002, d=0.12, vol=0.45), 0.09, 1.0),
        (tone(0.3, 140.0, 60.0, 'sine', a=0.002, d=0.1, vol=0.7), 0.0, 1.0),
    ], dur)
    return lp(x, 7000.0)


@sfx
def aviso_interferencia():
    # Bloqueador: estática que crece con un pulso de 220 Hz entrecortado (1,2 s).
    dur = 1.2
    n = int(round(dur * SR))
    ramp = np.linspace(0.3, 1.0, n)
    x = mix([
        (noise(dur, R, a=0.05, d=4.0, lo=1500.0, hi=7000.0, vol=0.55), 0.0, 1.0),
        (tone(dur, 220.0, 240.0, 'square', duty=0.5, a=0.02, d=4.0, vol=0.45, trem=(14.0, 0.9)), 0.0, 1.0),
        (tone(dur, 1760.0, 1900.0, 'sine', a=0.02, d=4.0, vol=0.2, trem=(9.0, 0.8)), 0.0, 1.0),
    ], dur)
    return bp(bitcrush(x * ramp, bits=6, hold=3), 180.0, 6500.0)


@sfx
def interferencia():
    # Campo de interferencia encendido: ráfaga corta de estática.
    dur = 0.6
    x = mix([
        (noise(dur, R, a=0.005, d=0.35, lo=800.0, hi=7500.0, vol=0.85), 0.0, 1.0),
        (tone(dur, 330.0, 180.0, 'saw', a=0.005, d=0.3, vol=0.35, trem=(22.0, 1.0)), 0.0, 1.0),
    ], dur)
    return bp(bitcrush(x, bits=5, hold=4), 200.0, 7000.0)


@sfx
def aviso_francotirador():
    # Aguja: zumbido que sube durante la carga (1,8 s) y un clic seco cuando la línea se fija (a 1,35 s).
    dur = 1.8
    n = int(round(dur * SR))
    t = np.arange(n) / SR
    ramp = 0.25 + 0.75 * (t / dur) ** 1.5
    x = mix([
        (tone(dur, 420.0, 2600.0, 'sine', a=0.02, d=8.0, vol=0.7, trem=(18.0, 0.3)), 0.0, 1.0),
        (tone(dur, 840.0, 5200.0, 'tri', a=0.02, d=8.0, vol=0.18), 0.0, 1.0),
    ], dur) * ramp
    clic = mix([
        (tone(0.04, 3200.0, 2800.0, 'square', duty=0.3, a=0.0008, d=0.012, vol=0.9), 0.0, 1.0),
        (noise(0.03, R, a=0.0008, d=0.01, lo=2500.0, hi=8000.0, vol=0.6), 0.0, 1.0),
    ], 0.05)
    place(x, clic, round(1.35 * SR), 1.0)
    return lp(x, 7500.0)


@sfx
def francotirador_disparo():
    # Disparo cargado: chasquido muy agudo y corto con cola metálica.
    dur = 0.42
    x = mix([
        (tone(dur, 3400.0, 180.0, 'saw', a=0.0008, d=0.06, vol=0.75), 0.0, 1.0),
        (tone(dur, 1700.0, 120.0, 'square', duty=0.2, a=0.0008, d=0.05, vol=0.4), 0.0, 1.0),
        (noise_sweep(0.3, 9000.0, 900.0, R, a=0.0008, d=0.07, vol=0.7), 0.0, 1.0),
        (tone(0.3, 95.0, 40.0, 'sine', a=0.001, d=0.1, vol=0.8), 0.0, 1.0),
    ], dur)
    return lp(dist(x, 1.8), 8500.0)


@sfx
def aviso_vesper():
    # VESPER: doble trino violeta (dos grupos de notas alternadas), inconfundible (0,6 s).
    dur = 0.6
    parts = []
    for g in range(2):
        for k in range(4):
            f = 1568.0 if k % 2 == 0 else 1175.0
            parts.append((tone(0.06, f, f * 0.97, 'sine', a=0.002, d=0.03, vol=0.7, vib=(40.0, 0.02)), g * 0.3 + k * 0.055, 1.0))
            parts.append((tone(0.06, f * 0.5, f * 0.49, 'square', duty=0.4, a=0.002, d=0.03, vol=0.25), g * 0.3 + k * 0.055, 1.0))
    return lp(mix(parts, dur), 6500.0)


REQUIRED = (
    "laser_1 laser_2 laser_3 laser_cargado rayo_perforante "
    "misil_lanzamiento misil_vuelo lock_on lock_listo alerta_misil "
    "impacto_escudo impacto_casco impacto_enemigo "
    "explosion_chica explosion_mediana explosion_grande explosion_jefe "
    "barrel_roll desvio_perfecto turbo_inicio turbo_loop freno aerofreno sobrepaso motor_loop vuelta_u "
    "emp_carga emp_detonacion recogible coleccionable secreto contenedor_abre "
    "rescate_ok checkpoint combo_sube combo_pierde escudo_bajo "
    "medalla_bronce medalla_plata medalla_oro medalla_as "
    "ui_mover ui_aceptar ui_volver ui_comprar ui_error "
    "radio_beep_mateo radio_beep_clara radio_beep_krane radio_beep_mendez radio_beep_abaco "
    "jefe_aviso jefe_fase transicion_whoosh alarma_nave "
    "aviso_ariete aviso_divisor division aviso_interferencia interferencia "
    "aviso_francotirador francotirador_disparo aviso_vesper"
).split()


def finalize(x, name):
    x = np.asarray(x, dtype=np.float64)
    x = x - np.mean(x)
    n = len(x)
    fi = min(int(0.0015 * SR), n // 4)
    if name in CONTINUOUS_LOOPS:
        kmax = min(int(0.010 * SR), n)
        best = int(np.argmin(np.abs(x[:kmax]) + np.abs(np.roll(x, 1)[:kmax])))
        x = np.roll(x, -best)
    elif name in LOOPS:
        fo = min(int(0.005 * SR), n // 4)
        if fi > 0:
            x[:fi] *= np.linspace(0.0, 1.0, fi)
        if fo > 0:
            x[-fo:] *= np.linspace(1.0, 0.0, fo)
    else:
        fo = min(int(0.012 * SR), n // 3)
        if fi > 0:
            x[:fi] *= np.linspace(0.0, 1.0, fi)
        if fo > 0:
            x[-fo:] *= 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, fo)))
    mx = float(np.max(np.abs(x)))
    if mx > 1e-9:
        x = x / mx * PEAK
    return x


def main(solo=None):
    """`solo`: lista de ids a regenerar (por defecto todos). Semilla fija por id."""
    global R
    OUT.mkdir(parents=True, exist_ok=True)
    missing = [i for i in REQUIRED if i not in REG]
    assert not missing, missing
    desconocidos = [i for i in (solo or []) if i not in REQUIRED]
    assert not desconocidos, desconocidos
    for name in REQUIRED:
        if solo and name not in solo:
            continue
        R = rng_for(name)
        x = finalize(REG[name](), name)
        dur = len(x) / SR
        assert 0.05 <= dur <= 2.5, (name, dur)
        write_wav(OUT / f'{name}.wav', x)
        tag = ' [LOOP]' if name in LOOPS else ''
        print(f'{name:22s} {dur:5.2f}s{tag}')


if __name__ == '__main__':
    main(sys.argv[1:] or None)

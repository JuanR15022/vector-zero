"""Verifica assets/audio: existencia, formato, duracion, silencio inicial, clipping, loops y sincronia de capas.
Uso: python tools/audio/verificar_audio.py"""
import shutil
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gen_sfx
import gen_musica

ROOT = Path(__file__).resolve().parents[2] / 'assets' / 'audio'
SR = 44100
PEAK_MAX = 10.0 ** (-0.75 / 20.0)
SFX_PEAK_TARGET = 10.0 ** (-1.0 / 20.0)
bad = []


def db(v):
    return 20.0 * np.log10(max(float(v), 1e-9))


def load_music(name):
    p_ogg = ROOT / 'musica' / f'{name}.ogg'
    p_wav = ROOT / 'musica' / f'{name}.wav'
    if p_ogg.exists():
        ff = shutil.which('ffmpeg')
        if ff is None:
            return None, 'ogg existe pero falta ffmpeg para decodificar'
        r = subprocess.run(
            [ff, '-v', 'error', '-i', str(p_ogg), '-f', 'f32le', '-ac', '2', '-ar', str(SR), '-'],
            capture_output=True,
        )
        if r.returncode != 0 or not r.stdout:
            return None, f'error decodificando {p_ogg.name}'
        return np.frombuffer(r.stdout, '<f4').reshape(-1, 2), 'ogg'
    if p_wav.exists():
        with wave.open(str(p_wav), 'rb') as w:
            if (w.getframerate(), w.getsampwidth(), w.getnchannels()) != (SR, 2, 2):
                return None, f'formato invalido en {p_wav.name}'
            x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2) / 32768.0
        return x, 'wav'
    return None, f'falta {name}.ogg/.wav'


print('== SFX ==')
for name in gen_sfx.REQUIRED:
    p = ROOT / 'sfx' / f'{name}.wav'
    if not p.exists():
        bad.append(f'falta sfx/{p.name}')
        continue
    with wave.open(str(p), 'rb') as w:
        fmt_ok = (w.getframerate(), w.getsampwidth(), w.getnchannels()) == (SR, 2, 1)
        x = np.frombuffer(w.readframes(w.getnframes()), '<i2') / 32768.0
    dur = len(x) / SR
    pk = float(np.max(np.abs(x)))
    rms = float(np.sqrt(np.mean(x ** 2)))
    thr = max(0.01 * pk, 1e-4)
    idx_on = np.flatnonzero(np.abs(x) >= thr)
    sil_ms = (idx_on[0] / SR * 1000.0) if len(idx_on) else dur * 1000.0
    is_loop = name in gen_sfx.LOOPS
    d = np.abs(np.diff(x))
    p99 = float(np.percentile(d, 99)) if len(d) else 1.0
    jump = float(abs(x[0] - x[-1]))
    if is_loop:
        clic_ok = (jump <= max(0.05, 1.5 * p99)) and abs(x[0]) < 0.08 and abs(x[-1]) < 0.08
    else:
        clic_ok = abs(x[0]) < 0.02 and abs(x[-1]) < 0.01
    pk_ok = abs(pk - SFX_PEAK_TARGET) <= 0.03
    ok = fmt_ok and (0.05 <= dur <= 2.5) and rms > 0.005 and pk_ok and sil_ms <= 30.0 and clic_ok
    if not ok:
        bad.append(
            f'sfx {name}: fmt={fmt_ok} dur={dur:.2f}s pk={db(pk):.2f}dBFS '
            f'rms={db(rms):.1f} sil={sil_ms:.1f}ms clic_ok={clic_ok}'
        )
    print(f'{name:22s} {dur:5.2f}s  pico {db(pk):6.2f} dBFS  sil_ini {sil_ms:4.1f}ms  {"OK" if ok else "MAL"}')


print('\n== MUSICA ==')
music_durs = {}
for name in gen_musica.ALL_TRACKS:
    x, info = load_music(name)
    if x is None:
        bad.append(f'musica {name}: {info}')
        print(f'{name:16s} ERROR: {info}')
        continue
    dur = len(x) / SR
    music_durs[name] = dur
    pk = float(np.max(np.abs(x)))
    rms = float(np.sqrt(np.mean(x ** 2)))
    d = np.abs(np.diff(x, axis=0)).mean(axis=1)
    typ = max(float(np.percentile(d, 99)), 1e-9)
    jump = float(np.abs(x[0] - x[-1]).mean())
    ratio = jump / typ
    is_loop = name in gen_musica.LOOP_TRACKS
    if name in ('victoria', 'derrota'):
        dur_ok = 3.0 <= dur <= 6.0
    elif name.startswith('cine_'):
        dur_ok = 40.0 <= dur <= 60.0
    elif name in ('menu', 'hangar', 'creditos'):
        dur_ok = 60.0 <= dur <= 130.0
    else:
        dur_ok = 90.0 <= dur <= 190.0
    if is_loop:
        edge_ok = ratio < 1.5
    else:
        edge_ok = float(np.abs(x[:100]).max()) < 0.05 and float(np.abs(x[-200:]).max()) < 0.015
    ok = dur_ok and rms > 0.018 and pk <= PEAK_MAX and edge_ok
    if not ok:
        bad.append(
            f'musica {name} ({info}): dur={dur:.2f}s pk={db(pk):.2f}dBFS '
            f'rms={db(rms):.1f} ratio={ratio:.2f} edge_ok={edge_ok}'
        )
    print(
        f'{name:16s} [{info:3s}] {dur:6.2f}s  pico {db(pk):6.2f} dBFS  '
        f'rms {db(rms):6.1f}  salto/p99 {ratio:4.2f}  {"OK" if ok else "MAL"}'
    )


print('\n== SINCRONIA DE CAPAS ==')
for m in gen_musica.MISSIONS:
    layers = [f'{m}_base', f'{m}_combate', f'{m}_jefe']
    if not all(k in music_durs for k in layers):
        bad.append(f'sincronia {m}: faltan capas')
        continue
    durs = [music_durs[k] for k in layers]
    delta_ms = (max(durs) - min(durs)) * 1000.0
    ok = delta_ms <= 1.0
    if not ok:
        bad.append(f'sincronia {m}: diferencia de duracion {delta_ms:.2f} ms > 1.0 ms')
    print(
        f'{m}: base={durs[0]:.4f}s  combate={durs[1]:.4f}s  jefe={durs[2]:.4f}s  '
        f'delta={delta_ms:5.2f}ms  {"OK" if ok else "MAL"}'
    )

print('\nPROBLEMAS:' if bad else '\nTODO OK')
for b in bad:
    print(' -', b)
sys.exit(1 if bad else 0)

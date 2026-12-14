"""Genera assets/audio/musica/<id>.ogg (estereo, 44100 Hz, libvorbis q4; o .wav si falta ffmpeg).
Por cada mision m1..m6 genera 3 capas del mismo tempo y largo exacto (loop perfecto):
  <m>_base (exploracion), <m>_combate (capa aditiva de accion), <m>_jefe (tema de jefe propio).
Ademas: menu, hangar, cine_intro, cine_entreactos, cine_final, victoria, derrota, creditos.
Uso: python tools/audio/gen_musica.py [id ...]   (semilla fija: salida reproducible)"""
import os
import shutil
import subprocess
import sys
import tempfile
import wave
import zlib
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from dsp import SR, mtof, lp, hp, osc, noise_sweep

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'audio' / 'musica'
CEIL_FULL = 0.78    # ~ -2.1 dBFS, margen seguro para Vorbis
CEIL_LAYER = 0.70   # capas aditivas (base + combate) para sumar sin clipping

CH = {
    'm': [0, 3, 7, 10],
    'M': [0, 4, 7, 11],
    'D': [0, 4, 7, 10],
    'd': [0, 3, 6, 9],
    's': [0, 5, 7, 10],
    'p': [0, 7, 12, 14],  # power / suspendido espacial
}

# Todos los patrones tienen exactamente 16 pasos (semicorcheas por compas 4/4)
DRUMS = {
    'pulse':   dict(k='8.......6.......', s='................', h='..4...4...4...4.', o='................'),
    'chill':   dict(k='8.....6...7..5..', s='....8.......8...', h='5.5.5.5.5.5.5.5.', o='..............4.'),
    'half':    dict(k='9.......8.......', s='........9.......', h='5.5.5.5.5.5.5.5.', o='..............5.'),
    'four':    dict(k='9...9...9...9...', s='....9.......9...', h='..7...7...7...7.', o='..............5.'),
    'drive':   dict(k='9...9...9...9...', s='....9.......9...', h='7.7.7.7.7.7.7.7.', o='.4.4.4.4.4.4.4.4'),
    'sync':    dict(k='9..9..8.9..9..8.', s='....9.......9.6.', h='7.7.7.7.7.7.7.7.', o='......5.......5.'),
    'tribal':  dict(k='9..7..8..79..7..', s='....8.......8.6.', h='6.6.6.6.6.6.6.6.', o='......5.......5.'),
    'ind':     dict(k='9.5.9...9.5.9.6.', s='....9.......9..6', h='6.8.6.8.6.8.6.8.', o='...4.......4....'),
    'boss':    dict(k='9..9..8.9..9.79.', s='....9.......9..7', h='8.8.8.8.8.8.8.8.', o='.......5.......5'),
    'cine':    dict(k='9.......8.......', s='........6.......', h='4...4...4...4...', o='................'),
}

BASS = {
    'sus':    'r...............',
    'half':   'r.......f.......',
    'chill':  'r..r..f.r..r..o.',
    'eighth': 'r.r.r.r.r.r.r.r.',
    'oct':    'r.o.r.o.r.o.r.o.',
    'sync':   'r..r..r.r..r..o.',
    'gallop': 'r.rrr.rrr.rrr.rr',
    'pulse':  'r.rr.rr.r.rr.rr.',
    'boss':   'rr.rrr.rrr.rrr.o',
    'ind':    'r.r.o.r.r.f.o.r.',
}

ARP = {
    'slow':   '0...2...1...3...',
    'a8':     '0.1.2.1.0.1.2.3.',
    'up':     '0.1.2.3.4.3.2.1.',
    'syn':    '0.12.01.2.12.0.3',
    'a16':    '0123432101234321',
    'a16b':   '0121232123432343',
    'rise':   '0.1.2.3.2.3.4.5.',
}

TEMPL = [
    [[(0, 8), (8, 4), (12, 4)], [(0, 6), (6, 2), (8, 4), (12, 4)]],
    [[(0, 3), (3, 1), (4, 4), (8, 2), (10, 2), (12, 4)], [(0, 6), (6, 2), (8, 4), (12, 4)],
     [(0, 3), (3, 3), (6, 2), (8, 3), (11, 3), (14, 2)]],
    [[(0, 2), (2, 2), (4, 2), (6, 2), (8, 4), (12, 2), (14, 2)], [(0, 1), (2, 1), (4, 2), (6, 3), (10, 2), (12, 4)],
     [(0, 3), (3, 3), (6, 2), (8, 3), (11, 3), (14, 2)], [(0, 3), (3, 1), (4, 4), (8, 2), (10, 2), (12, 4)]],
]


def S(bars, prog, drums=0, bass=None, arp=None, pad=1.0, lead=None, brass=0.0,
      shift=0, crash=False, riser=False, fill=True, dp=None, toms=0.0, clangs=0.0):
    return dict(
        bars=bars, prog=prog, drums=drums, bass=bass, arp=arp, pad=pad, lead=lead,
        brass=brass, shift=shift, crash=crash, riser=riser, fill=fill, dp=dp,
        toms=toms, clangs=clangs,
    )


# Progresiones compartidas por mision (mN_base y mN_combate usan exactamente los mismos acordes por compas)
PROGS_M1 = {
    'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'M')],
    'B': [(5, 'm'), (0, 'm'), (8, 'M'), (7, 'D')],
}
PROGS_M2 = {
    'A': [(0, 'm'), (1, 'M'), (0, 'm'), (10, 'M')],
    'B': [(5, 'm'), (3, 'M'), (1, 'M'), (7, 'D')],
}
PROGS_M3 = {
    'A': [(0, 'm'), (8, 'M'), (5, 'm'), (7, 'p')],
    'B': [(3, 'M'), (10, 'M'), (8, 'M'), (7, 'D')],
}
PROGS_M4 = {
    'A': [(0, 'm'), (8, 'M'), (1, 'M'), (7, 'D')],
    'B': [(5, 'm'), (3, 'M'), (8, 'M'), (7, 'D')],
}
PROGS_M5 = {
    'A': [(0, 'm'), (1, 'M'), (6, 'd'), (7, 'D')],
    'B': [(0, 'm'), (5, 'm'), (1, 'M'), (7, 'D')],
}
PROGS_M6 = {
    'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'M')],
    'B': [(5, 'm'), (3, 'M'), (8, 'M'), (7, 'D')],
    'C': [(8, 'M'), (10, 'M'), (0, 'm'), (7, 'D')],
}
PROGS_HERO = {
    'A': [(0, 'm'), (8, 'M'), (3, 'M'), (10, 'D')],
    'B': [(5, 'm'), (0, 'm'), (8, 'M'), (7, 'D')],
    'C': [(0, 'm'), (10, 'M'), (8, 'M'), (7, 'D')],
}

SONGS = {
    # ===================== MISION 1: Umbral de Ceniza (124 BPM, 64 compases, Re menor) =====================
    'm1_base': dict(
        bpm=124, key=2, drumpat='pulse', snare='snare', lead_kind='tri', arp_kind='pulse', arp_duty=0.25,
        arp7=True, bass_kind='saw', dens=1, kick=(48, 118, 0.14, 1.0), duck=0.22, reverb=0.45, delay=0.42,
        seed=101, layer='base', loop=True,
        lv=dict(pad=0.62, arp=0.38, lead=0.38, bass=0.45, drums=0.42, brass=0.20),
        progs=PROGS_M1,
        sections=[
            S(8, 'A', 1, 'sus', 'a8', 1.0),
            S(8, 'A', 1, 'half', 'a8', 1.0, ('A', 3, 0)),
            S(16, 'B', 1, 'half', 'up', 1.0, ('B', 3, 0)),
            S(8, 'A', 0, 'sus', 'slow', 1.1, None),
            S(16, 'A', 1, 'half', 'a8', 1.0, ('A', 4, 12)),
            S(8, 'B', 1, 'sus', 'slow', 1.0, ('B', 4, 0)),
        ],
    ),
    'm1_combate': dict(
        bpm=124, key=2, drumpat='four', snare='snare', lead_kind='square', arp_kind='pulse', arp_duty=0.25,
        arp7=False, bass_kind='sq', dens=2, kick=(48, 124, 0.14, 1.3), duck=0.50, reverb=0.28, delay=0.34,
        seed=102, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.36, lead=0.42, bass=0.76, drums=0.88, brass=0.38),
        progs=PROGS_M1,
        sections=[
            S(8, 'A', 2, 'oct', 'a16', 0.0, crash=True),
            S(8, 'A', 3, 'eighth', 'a16', 0.0, ('C', 3, 12), brass=0.35, crash=True),
            S(16, 'B', 3, 'oct', 'a16b', 0.0, ('B', 4, 0), brass=0.40, crash=True),
            S(8, 'A', 2, 'eighth', 'a8', 0.0, None, riser=True),
            S(16, 'A', 3, 'oct', 'a16', 0.0, ('A', 4, 12), brass=0.55, crash=True),
            S(8, 'B', 3, 'gallop', 'a16b', 0.0, ('C', 4, 0), brass=0.50, crash=True),
        ],
    ),
    'm1_jefe': dict(
        bpm=124, key=2, drumpat='boss', snare='snare', lead_kind='saw', arp_kind='pulse', arp_duty=0.25,
        arp7=False, bass_kind='ind', dens=2, kick=(46, 130, 0.12, 1.9), duck=0.55, reverb=0.28, delay=0.32,
        seed=103, layer='full', loop=True,
        lv=dict(pad=0.38, arp=0.32, lead=0.44, bass=0.75, drums=0.86, brass=0.55),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (7, 'D')],
               'B': [(8, 'M'), (7, 'D'), (0, 'm'), (1, 'M')]},
        sections=[
            S(8, 'A', 2, 'boss', 'a16', 0.85, ('A', 3, 0), brass=0.45, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 0), brass=0.65, crash=True),
            S(8, 'B', 3, 'gallop', 'a16b', 1.0, ('B', 4, 0), brass=0.55, crash=True),
            S(8, 'A', 2, 'eighth', 'syn', 0.9, None, brass=0.30, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.75, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('C', 4, 0), brass=0.70, crash=True),
        ],
    ),

    # ===================== MISION 2: Garganta de Ocre (132 BPM, 64 compases, Mi menor/frigio) =====================
    'm2_base': dict(
        bpm=132, key=4, drumpat='tribal', snare='tribal', lead_kind='tri', arp_kind='pluck', arp_duty=0.4,
        arp7=True, bass_kind='saw', dens=1, kick=(46, 112, 0.16, 1.2), duck=0.25, reverb=0.38, delay=0.38,
        seed=201, layer='base', loop=True,
        lv=dict(pad=0.58, arp=0.36, lead=0.36, bass=0.48, drums=0.50, brass=0.18),
        progs=PROGS_M2,
        sections=[
            S(8, 'A', 1, 'sus', 'syn', 1.0, toms=0.45),
            S(8, 'A', 1, 'half', 'syn', 1.0, ('A', 3, 0), toms=0.55),
            S(16, 'B', 1, 'sync', 'a8', 1.0, ('B', 3, 0), toms=0.50),
            S(8, 'A', 0, 'sus', 'slow', 1.05, None, toms=0.30),
            S(16, 'A', 1, 'sync', 'syn', 1.0, ('A', 4, 0), toms=0.60),
            S(8, 'B', 1, 'half', 'slow', 1.0, ('B', 4, 0), toms=0.45),
        ],
    ),
    'm2_combate': dict(
        bpm=132, key=4, drumpat='tribal', snare='clap', lead_kind='saw', arp_kind='pluck', arp_duty=0.35,
        arp7=False, bass_kind='saw', dens=2, kick=(46, 118, 0.15, 1.5), duck=0.50, reverb=0.28, delay=0.36,
        seed=202, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.36, lead=0.42, bass=0.76, drums=0.90, brass=0.40),
        progs=PROGS_M2,
        sections=[
            S(8, 'A', 2, 'sync', 'syn', 0.0, toms=0.80, crash=True),
            S(8, 'A', 3, 'gallop', 'a16', 0.0, ('C', 3, 0), brass=0.35, toms=0.85, crash=True),
            S(16, 'B', 3, 'sync', 'a16b', 0.0, ('B', 4, 0), brass=0.45, toms=0.85, crash=True),
            S(8, 'A', 2, 'sync', 'syn', 0.0, None, toms=0.70, riser=True),
            S(16, 'A', 3, 'gallop', 'a16', 0.0, ('A', 4, 12), brass=0.55, toms=0.90, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 0.0, ('C', 4, 0), brass=0.55, toms=0.95, crash=True),
        ],
    ),
    'm2_jefe': dict(
        bpm=132, key=4, drumpat='boss', snare='tribal', lead_kind='saw', arp_kind='pluck', arp_duty=0.3,
        arp7=False, bass_kind='ind', dens=2, kick=(45, 125, 0.13, 1.9), duck=0.55, reverb=0.26, delay=0.32,
        seed=203, layer='full', loop=True,
        lv=dict(pad=0.36, arp=0.34, lead=0.44, bass=0.76, drums=0.88, brass=0.52),
        progs={'A': [(0, 'm'), (1, 'M'), (3, 'M'), (1, 'M')],
               'B': [(5, 'm'), (1, 'M'), (7, 'D'), (0, 'm')]},
        sections=[
            S(8, 'A', 2, 'boss', 'syn', 0.85, ('A', 3, 0), brass=0.45, toms=0.75, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 0), brass=0.65, toms=0.85, crash=True),
            S(8, 'B', 3, 'gallop', 'a16b', 1.0, ('B', 4, 0), brass=0.60, toms=0.90, crash=True),
            S(8, 'A', 2, 'sync', 'syn', 0.9, None, brass=0.35, toms=0.65, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.75, toms=0.95, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('C', 4, 0), brass=0.70, toms=0.95, crash=True),
        ],
    ),

    # ===================== MISION 3: Anillo de Cristal (128 BPM, 64 compases, Fa# menor) =====================
    'm3_base': dict(
        bpm=128, key=6, drumpat='pulse', snare='snare', lead_kind='crystal', arp_kind='crystal', arp_duty=0.5,
        arp7=True, bass_kind='sq', dens=1, kick=(50, 115, 0.14, 0.9), duck=0.20, reverb=0.55, delay=0.45,
        seed=301, layer='base', loop=True,
        lv=dict(pad=0.64, arp=0.42, lead=0.40, bass=0.44, drums=0.40, brass=0.18),
        progs=PROGS_M3,
        sections=[
            S(8, 'A', 1, 'sus', 'a8', 1.0),
            S(8, 'A', 1, 'half', 'up', 1.0, ('A', 3, 12)),
            S(16, 'B', 1, 'chill', 'up', 1.05, ('B', 3, 12)),
            S(8, 'A', 0, 'sus', 'slow', 1.15, None),
            S(16, 'A', 1, 'chill', 'a8', 1.0, ('A', 4, 12)),
            S(8, 'B', 1, 'half', 'slow', 1.05, ('B', 4, 12)),
        ],
    ),
    'm3_combate': dict(
        bpm=128, key=6, drumpat='drive', snare='snare', lead_kind='square', arp_kind='crystal', arp_duty=0.25,
        arp7=True, bass_kind='sq', dens=2, kick=(49, 122, 0.13, 1.3), duck=0.50, reverb=0.35, delay=0.38,
        seed=302, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.40, lead=0.42, bass=0.74, drums=0.86, brass=0.36),
        progs=PROGS_M3,
        sections=[
            S(8, 'A', 2, 'pulse', 'a16', 0.0, crash=True),
            S(8, 'A', 3, 'oct', 'a16', 0.0, ('C', 3, 12), brass=0.30, crash=True),
            S(16, 'B', 3, 'pulse', 'a16b', 0.0, ('B', 4, 12), brass=0.40, crash=True),
            S(8, 'A', 2, 'eighth', 'up', 0.0, None, riser=True),
            S(16, 'A', 3, 'pulse', 'a16', 0.0, ('A', 4, 12), brass=0.50, crash=True),
            S(8, 'B', 3, 'oct', 'a16b', 0.0, ('C', 4, 12), brass=0.50, crash=True),
        ],
    ),
    'm3_jefe': dict(
        bpm=128, key=6, drumpat='boss', snare='snare', lead_kind='crystal', arp_kind='crystal', arp_duty=0.25,
        arp7=True, bass_kind='sq', dens=2, kick=(48, 128, 0.12, 1.8), duck=0.55, reverb=0.35, delay=0.36,
        seed=303, layer='full', loop=True,
        lv=dict(pad=0.40, arp=0.38, lead=0.44, bass=0.74, drums=0.86, brass=0.55),
        progs={'A': [(0, 'm'), (7, 'p'), (8, 'M'), (7, 'D')],
               'B': [(5, 'm'), (3, 'M'), (1, 'M'), (7, 'D')]},
        sections=[
            S(8, 'A', 2, 'pulse', 'a16', 0.9, ('A', 3, 12), brass=0.45, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 12), brass=0.65, crash=True),
            S(8, 'B', 3, 'oct', 'a16b', 1.0, ('B', 4, 12), brass=0.55, crash=True),
            S(8, 'A', 2, 'eighth', 'up', 0.95, None, brass=0.35, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.75, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('C', 4, 12), brass=0.70, crash=True),
        ],
    ),

    # ===================== MISION 4: Ojo de Azufre (126 BPM, 64 compases, Do menor) =====================
    'm4_base': dict(
        bpm=126, key=0, drumpat='half', snare='clap', lead_kind='saw', arp_kind='elec', arp_duty=0.5,
        arp7=True, bass_kind='saw', dens=1, kick=(46, 112, 0.16, 1.2), duck=0.28, reverb=0.50, delay=0.44,
        seed=401, layer='base', loop=True,
        lv=dict(pad=0.64, arp=0.36, lead=0.36, bass=0.50, drums=0.44, brass=0.25),
        progs=PROGS_M4,
        sections=[
            S(8, 'A', 1, 'sus', 'slow', 1.05),
            S(8, 'A', 1, 'half', 'syn', 1.05, ('A', 3, 0), brass=0.25),
            S(16, 'B', 1, 'sync', 'syn', 1.10, ('B', 3, 0), brass=0.30),
            S(8, 'A', 0, 'sus', 'slow', 1.15, None, riser=True),
            S(16, 'A', 1, 'half', 'a8', 1.05, ('A', 4, 0), brass=0.30),
            S(8, 'B', 1, 'sus', 'slow', 1.05, ('B', 4, 0)),
        ],
    ),
    'm4_combate': dict(
        bpm=126, key=0, drumpat='sync', snare='clap', lead_kind='saw', arp_kind='elec', arp_duty=0.4,
        arp7=True, bass_kind='ind', dens=2, kick=(46, 120, 0.14, 1.6), duck=0.52, reverb=0.32, delay=0.38,
        seed=402, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.38, lead=0.42, bass=0.76, drums=0.88, brass=0.48),
        progs=PROGS_M4,
        sections=[
            S(8, 'A', 2, 'sync', 'a16', 0.0, crash=True),
            S(8, 'A', 3, 'gallop', 'a16', 0.0, ('C', 3, 0), brass=0.45, crash=True),
            S(16, 'B', 3, 'sync', 'a16b', 0.0, ('B', 4, 0), brass=0.55, crash=True),
            S(8, 'A', 2, 'eighth', 'syn', 0.0, None, riser=True),
            S(16, 'A', 3, 'gallop', 'a16', 0.0, ('A', 4, 12), brass=0.60, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 0.0, ('C', 4, 0), brass=0.60, crash=True),
        ],
    ),
    'm4_jefe': dict(
        bpm=126, key=0, drumpat='boss', snare='clap', lead_kind='saw', arp_kind='elec', arp_duty=0.35,
        arp7=True, bass_kind='ind', dens=2, kick=(45, 128, 0.13, 2.0), duck=0.55, reverb=0.34, delay=0.36,
        seed=403, layer='full', loop=True,
        lv=dict(pad=0.42, arp=0.36, lead=0.44, bass=0.76, drums=0.88, brass=0.65),
        progs={'A': [(0, 'm'), (1, 'M'), (6, 'd'), (7, 'D')],
               'B': [(8, 'M'), (5, 'm'), (1, 'M'), (7, 'D')]},
        sections=[
            S(8, 'A', 2, 'boss', 'a16', 0.9, ('A', 3, 0), brass=0.55, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 0), brass=0.75, crash=True),
            S(8, 'B', 3, 'gallop', 'a16b', 1.0, ('B', 4, 0), brass=0.65, crash=True),
            S(8, 'A', 2, 'sync', 'syn', 0.95, None, brass=0.40, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.85, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('C', 4, 0), brass=0.80, crash=True),
        ],
    ),

    # ===================== MISION 5: Vientre de Hierro (136 BPM, 64 compases, Si menor) =====================
    'm5_base': dict(
        bpm=136, key=11, drumpat='ind', snare='metal', lead_kind='square', arp_kind='pulse', arp_duty=0.2,
        arp7=False, bass_kind='ind', dens=1, kick=(44, 118, 0.15, 1.5), duck=0.25, reverb=0.38, delay=0.35,
        seed=501, layer='base', loop=True,
        lv=dict(pad=0.56, arp=0.34, lead=0.36, bass=0.52, drums=0.46, brass=0.25),
        progs=PROGS_M5,
        sections=[
            S(8, 'A', 1, 'sus', 'slow', 1.0, clangs=0.40),
            S(8, 'A', 1, 'half', 'syn', 1.0, ('A', 3, 0), clangs=0.50),
            S(16, 'B', 1, 'ind', 'syn', 1.0, ('B', 3, 0), clangs=0.55),
            S(8, 'A', 0, 'sus', 'slow', 1.05, None, clangs=0.35),
            S(16, 'A', 1, 'ind', 'a8', 1.0, ('A', 4, 0), clangs=0.60),
            S(8, 'B', 1, 'sus', 'slow', 1.0, ('B', 4, 0), clangs=0.45),
        ],
    ),
    'm5_combate': dict(
        bpm=136, key=11, drumpat='ind', snare='metal', lead_kind='saw', arp_kind='pulse', arp_duty=0.2,
        arp7=False, bass_kind='ind', dens=2, kick=(44, 128, 0.13, 2.0), duck=0.55, reverb=0.24, delay=0.30,
        seed=502, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.36, lead=0.44, bass=0.80, drums=0.92, brass=0.48),
        progs=PROGS_M5,
        sections=[
            S(8, 'A', 2, 'ind', 'a16', 0.0, clangs=0.85, crash=True),
            S(8, 'A', 3, 'boss', 'a16', 0.0, ('C', 3, 0), brass=0.45, clangs=0.90, crash=True),
            S(16, 'B', 3, 'ind', 'a16b', 0.0, ('B', 4, 0), brass=0.50, clangs=0.90, crash=True),
            S(8, 'A', 2, 'eighth', 'syn', 0.0, None, clangs=0.65, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 0.0, ('A', 4, 12), brass=0.60, clangs=0.95, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 0.0, ('C', 4, 0), brass=0.60, clangs=0.95, crash=True),
        ],
    ),
    'm5_jefe': dict(
        bpm=136, key=11, drumpat='boss', snare='metal', lead_kind='saw', arp_kind='elec', arp_duty=0.25,
        arp7=False, bass_kind='ind', dens=2, kick=(44, 134, 0.12, 2.2), duck=0.58, reverb=0.26, delay=0.30,
        seed=503, layer='full', loop=True,
        lv=dict(pad=0.36, arp=0.36, lead=0.48, bass=0.78, drums=0.90, brass=0.60),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (7, 'D')],
               'B': [(8, 'M'), (7, 'D'), (5, 'm'), (1, 'M')]},
        sections=[
            S(8, 'A', 2, 'boss', 'a16', 0.85, ('A', 3, 0), brass=0.50, clangs=0.80, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 12), brass=0.70, clangs=0.90, crash=True),
            S(8, 'B', 3, 'gallop', 'a16b', 1.0, ('C', 4, 0), brass=0.65, clangs=0.85, crash=True),
            S(8, 'A', 2, 'ind', 'syn', 0.9, None, brass=0.35, clangs=0.65, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.80, clangs=0.95, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('A', 4, 12), brass=0.80, clangs=0.95, crash=True),
        ],
    ),

    # ===================== MISION 6: Horizonte Cero (140 BPM, 72 compases, La menor -> Si menor) =====================
    'm6_base': dict(
        bpm=140, key=9, drumpat='half', snare='snare', lead_kind='brass', arp_kind='crystal', arp_duty=0.4,
        arp7=True, bass_kind='saw', dens=1, kick=(48, 120, 0.14, 1.1), duck=0.22, reverb=0.52, delay=0.40,
        seed=601, layer='base', loop=True,
        lv=dict(pad=0.60, arp=0.38, lead=0.42, bass=0.48, drums=0.44, brass=0.52),
        progs=PROGS_M6,
        sections=[
            S(8, 'A', 1, 'sus', 'rise', 1.0, brass=0.40),
            S(8, 'A', 1, 'half', 'a8', 1.0, ('A', 3, 0), brass=0.55),
            S(16, 'B', 1, 'chill', 'up', 1.05, ('B', 3, 0), brass=0.60),
            S(8, 'C', 0, 'sus', 'slow', 1.15, None, brass=0.45),
            S(16, 'A', 1, 'half', 'rise', 1.05, ('A', 4, 12), brass=0.70, shift=2),
            S(16, 'C', 1, 'chill', 'a8', 1.05, ('C', 4, 0), brass=0.65),
        ],
    ),
    'm6_combate': dict(
        bpm=140, key=9, drumpat='drive', snare='snare', lead_kind='saw', arp_kind='pulse', arp_duty=0.25,
        arp7=True, bass_kind='saw', dens=2, kick=(48, 128, 0.13, 1.6), duck=0.52, reverb=0.30, delay=0.34,
        seed=602, layer='combate', loop=True,
        lv=dict(pad=0.0, arp=0.38, lead=0.44, bass=0.78, drums=0.90, brass=0.58),
        progs=PROGS_M6,
        sections=[
            S(8, 'A', 2, 'oct', 'a16', 0.0, brass=0.45, crash=True),
            S(8, 'A', 3, 'gallop', 'a16', 0.0, ('C', 3, 0), brass=0.60, crash=True),
            S(16, 'B', 3, 'gallop', 'a16b', 0.0, ('B', 4, 0), brass=0.65, crash=True),
            S(8, 'C', 2, 'eighth', 'rise', 0.0, None, brass=0.40, riser=True),
            S(16, 'A', 3, 'gallop', 'a16', 0.0, ('A', 4, 12), brass=0.80, shift=2, crash=True),
            S(16, 'C', 3, 'boss', 'a16b', 0.0, ('C', 4, 12), brass=0.75, crash=True),
        ],
    ),
    'm6_jefe': dict(
        bpm=140, key=9, drumpat='boss', snare='snare', lead_kind='saw', arp_kind='crystal', arp_duty=0.25,
        arp7=True, bass_kind='ind', dens=2, kick=(46, 134, 0.12, 2.1), duck=0.55, reverb=0.38, delay=0.35,
        seed=900, layer='full', loop=True,
        lv=dict(pad=0.46, arp=0.36, lead=0.46, bass=0.78, drums=0.90, brass=0.82),
        progs=PROGS_HERO,
        sections=[
            S(8, 'A', 2, 'gallop', 'a16', 0.9, ('A', 3, 0), brass=0.65, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('B', 3, 0), brass=0.85, crash=True),
            S(8, 'B', 3, 'boss', 'a16b', 1.0, ('B', 4, 0), brass=0.80, crash=True),
            S(8, 'C', 0, None, 'slow', 1.25, ('C', 3, 12), brass=0.75, riser=True),
            S(16, 'A', 3, 'boss', 'a16', 1.0, ('C', 4, 12), brass=0.95, shift=2, crash=True),
            S(16, 'C', 3, 'gallop', 'a16b', 1.0, ('A', 4, 12), brass=0.90, crash=True),
        ],
    ),

    # ===================== TEMAS DEL SISTEMA, HANGAR, CINEMATICAS Y CIERRES =====================
    'menu': dict(
        bpm=96, key=9, drumpat='half', snare='snare', lead_kind='brass', arp_kind='pluck', arp_duty=0.4,
        arp7=True, bass_kind='saw', dens=1, kick=(50, 108, 0.16, 1.0), duck=0.25, reverb=0.50, delay=0.38,
        seed=900, layer='full', loop=True,
        lv=dict(pad=0.56, arp=0.34, lead=0.44, bass=0.60, drums=0.60, brass=0.72),
        progs=PROGS_HERO,
        sections=[
            S(4, 'A', 0, None, 'slow', 1.0, brass=0.45),
            S(8, 'A', 1, 'sus', 'a8', 1.0, ('A', 3, 0), brass=0.65),
            S(8, 'B', 2, 'half', 'up', 1.05, ('B', 3, 0), brass=0.80, crash=True),
            S(8, 'A', 2, 'chill', 'a8', 1.05, ('A', 4, 12), brass=0.85, crash=True),
            S(4, 'C', 1, 'sus', 'slow', 1.0, None, brass=0.50),
        ],
    ),
    'hangar': dict(
        bpm=96, key=9, drumpat='chill', snare='snare', lead_kind='tri', arp_kind='pluck', arp_duty=0.5,
        arp7=True, bass_kind='saw', dens=1, kick=(50, 104, 0.17, 0.9), duck=0.20, reverb=0.46, delay=0.36,
        seed=901, layer='full', loop=True,
        lv=dict(pad=0.54, arp=0.36, lead=0.40, bass=0.62, drums=0.58, brass=0.35),
        progs={'A': [(0, 'm'), (8, 'M'), (5, 'm'), (7, 'D')],
               'B': [(3, 'M'), (10, 'M'), (8, 'M'), (7, 'D')]},
        sections=[
            S(4, 'A', 1, None, 'a8', 1.0, brass=0.25),
            S(8, 'A', 2, 'chill', 'a8', 1.0, ('A', 3, 0), brass=0.35),
            S(8, 'B', 2, 'chill', 'up', 1.0, ('B', 3, 0), brass=0.40),
            S(8, 'A', 2, 'chill', 'a8', 1.0, ('A', 4, 12), brass=0.45),
            S(4, 'B', 1, 'sus', 'slow', 1.0, None, brass=0.25),
        ],
    ),
    'cine_intro': dict(
        bpm=112, key=2, drumpat='cine', snare='snare', lead_kind='brass', arp_kind='pulse', arp_duty=0.3,
        arp7=True, bass_kind='saw', dens=1, kick=(46, 118, 0.16, 1.4), duck=0.30, reverb=0.50, delay=0.38,
        seed=910, layer='full', loop=False,
        lv=dict(pad=0.58, arp=0.36, lead=0.44, bass=0.68, drums=0.72, brass=0.75),
        progs={'A': [(0, 'm'), (1, 'M'), (0, 'm'), (7, 'D')],
               'B': [(8, 'M'), (3, 'M'), (10, 'M'), (7, 'D')],
               'C': [(0, 'm'), (8, 'M'), (10, 'M'), (0, 'm')]},
        sections=[
            S(4, 'A', 0, 'sus', 'slow', 1.0, None, brass=0.45, fill=False),
            S(5, 'A', 1, 'half', 'syn', 1.05, ('A', 3, 0), brass=0.60, riser=True, fill=False),
            S(4, 'B', 2, 'eighth', 'a8', 1.05, ('B', 3, 0), brass=0.75, crash=True, fill=False),
            S(4, 'C', 3, 'gallop', 'a16', 1.1, ('C', 4, 12), brass=0.90, riser=True, crash=True),
            S(4, 'C', 3, 'oct', 'a16', 1.15, ('A', 4, 12), brass=0.95, crash=True, fill=False),
        ],
    ),
    'cine_entreactos': dict(
        bpm=112, key=4, drumpat='cine', snare='clap', lead_kind='saw', arp_kind='elec', arp_duty=0.4,
        arp7=True, bass_kind='ind', dens=1, kick=(44, 120, 0.18, 1.6), duck=0.32, reverb=0.54, delay=0.40,
        seed=911, layer='full', loop=False,
        lv=dict(pad=0.60, arp=0.34, lead=0.42, bass=0.70, drums=0.70, brass=0.78),
        progs={'A': [(0, 'm'), (8, 'M'), (5, 'm'), (7, 'p')],
               'B': [(0, 'm'), (1, 'M'), (6, 'd'), (7, 'D')],
               'C': [(8, 'M'), (10, 'M'), (0, 'm'), (7, 'D')]},
        sections=[
            S(4, 'A', 1, 'sus', 'slow', 1.0, ('A', 3, 0), brass=0.35, fill=False),
            S(5, 'B', 1, 'half', 'syn', 1.1, None, brass=0.65, riser=True, fill=False),
            S(5, 'B', 2, 'sync', 'a8', 1.15, ('B', 3, 0), brass=0.95, crash=True, fill=False),
            S(4, 'A', 0, 'sus', 'slow', 1.05, ('A', 2, 0), brass=0.40, riser=True, fill=False),
            S(3, 'C', 3, 'gallop', 'a16', 1.1, ('C', 4, 12), brass=0.85, crash=True, fill=False),
        ],
    ),
    'cine_final': dict(
        bpm=96, key=9, drumpat='half', snare='snare', lead_kind='brass', arp_kind='crystal', arp_duty=0.5,
        arp7=True, bass_kind='saw', dens=1, kick=(50, 112, 0.17, 1.0), duck=0.22, reverb=0.58, delay=0.42,
        seed=900, layer='full', loop=False,
        lv=dict(pad=0.62, arp=0.38, lead=0.45, bass=0.62, drums=0.62, brass=0.82),
        progs={'A': [(0, 'M'), (7, 'D'), (9, 'm'), (5, 'M')],
               'B': [(5, 'M'), (0, 'M'), (7, 'D'), (0, 'M')],
               'C': [(8, 'M'), (10, 'M'), (0, 'M'), (0, 'M')]},
        sections=[
            S(4, 'A', 1, 'sus', 'slow', 1.05, None, brass=0.55, crash=True, fill=False),
            S(5, 'A', 1, 'half', 'a8', 1.1, ('A', 3, 0), brass=0.65, fill=False),
            S(5, 'B', 2, 'chill', 'up', 1.1, ('B', 3, 0), brass=0.75, fill=False),
            S(4, 'C', 2, 'half', 'rise', 1.15, ('C', 4, 12), brass=0.90, crash=True, fill=False),
            S(4, 'B', 1, 'sus', 'slow', 1.2, ('A', 4, 12), brass=0.85, fill=False),
        ],
    ),
    'creditos': dict(
        bpm=104, key=9, drumpat='half', snare='snare', lead_kind='brass', arp_kind='crystal', arp_duty=0.45,
        arp7=True, bass_kind='saw', dens=1, kick=(50, 112, 0.16, 1.1), duck=0.25, reverb=0.52, delay=0.40,
        seed=900, layer='full', loop=True,
        lv=dict(pad=0.58, arp=0.36, lead=0.44, bass=0.64, drums=0.66, brass=0.76),
        progs={'A': [(0, 'M'), (7, 'D'), (9, 'm'), (5, 'M')],
               'B': [(5, 'M'), (0, 'M'), (7, 'D'), (9, 'm')],
               'C': [(8, 'M'), (10, 'M'), (0, 'M'), (7, 'D')]},
        sections=[
            S(8, 'A', 1, 'sus', 'a8', 1.0, ('A', 3, 0), brass=0.55),
            S(8, 'B', 2, 'half', 'up', 1.05, ('B', 3, 0), brass=0.70, crash=True),
            S(8, 'C', 2, 'chill', 'rise', 1.05, ('C', 4, 0), brass=0.80, crash=True),
            S(8, 'A', 3, 'eighth', 'a8', 1.1, ('A', 4, 12), brass=0.88, crash=True),
            S(8, 'B', 2, 'half', 'up', 1.05, ('B', 4, 0), brass=0.75, crash=True),
            S(8, 'A', 1, 'sus', 'slow', 1.0, None, brass=0.50),
        ],
    ),
}

MISSIONS = ('m1', 'm2', 'm3', 'm4', 'm5', 'm6')
LOOP_TRACKS = (
    [f'{m}_{layer}' for m in MISSIONS for layer in ('base', 'combate', 'jefe')]
    + ['menu', 'hangar', 'creditos']
)
NONLOOP_TRACKS = ['cine_intro', 'cine_entreactos', 'cine_final', 'victoria', 'derrota']
ALL_TRACKS = LOOP_TRACKS + NONLOOP_TRACKS

_cache = {}


def cached(key, fn):
    if key not in _cache:
        _cache[key] = fn()
    return _cache[key]


def _voice_rng(tag):
    return np.random.default_rng(zlib.crc32(repr(tag).encode('utf-8')) ^ 2026)


# ---------------------------------------------------------------- voces deterministas
def kick(f0, f1, dec, drive):
    def f():
        vr = _voice_rng(('kick', f0, f1, dec, drive))
        n = int(0.32 * SR)
        t = np.arange(n) / SR
        fr = f0 + (f1 - f0) * np.exp(-t / 0.028)
        x = np.sin(2.0 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / dec)
        x += vr.standard_normal(n) * np.exp(-t / 0.003) * 0.25
        x = np.tanh(x * drive * 1.4) / np.tanh(drive * 1.4)
        fi = min(int(0.0005 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-200:] *= np.linspace(1.0, 0.0, 200)
        return x * 0.95
    return cached(('kick', f0, f1, dec, drive), f)


def snare(kind):
    def f():
        vr = _voice_rng(('snare', kind))
        n = int(0.32 * SR)
        t = np.arange(n) / SR
        nz = vr.standard_normal(n)
        if kind == 'clap':
            env = np.exp(-t / 0.09)
            for k in (0.0, 0.011, 0.022):
                env += np.where((t >= k) & (t < k + 0.006), 1.2, 0.0)
            x = lp(hp(nz, 1000.0), 8000.0) * env * 0.68
            x += np.sin(2.0 * np.pi * 200.0 * t) * np.exp(-t / 0.03) * 0.25
        elif kind == 'metal':
            ring = (np.sin(2.0 * np.pi * 310.0 * t) * 0.45 +
                    np.sin(2.0 * np.pi * 487.0 * t) * 0.35 +
                    np.sin(2.0 * np.pi * 812.0 * t) * 0.20) * np.exp(-t / 0.11)
            x = lp(hp(nz, 1600.0), 10000.0) * np.exp(-t / 0.085) * 0.72 + ring * 0.65
            x = np.tanh(x * 1.5)
        elif kind == 'tribal':
            fr = 165.0 + 95.0 * np.exp(-t / 0.02)
            body = np.sin(2.0 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / 0.065) * 0.75
            snap = lp(hp(nz, 1200.0), 6500.0) * np.exp(-t / 0.05) * 0.55
            x = body + snap
        else:
            x = lp(hp(nz, 1400.0), 9000.0) * np.exp(-t / 0.085) * 0.7
            tri = 4.0 * np.abs((np.cumsum(np.full(n, 185.0)) / SR) % 1.0 - 0.5) - 1.0
            x += tri * np.exp(-t / 0.05) * 0.6
        fi = min(int(0.0005 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-200:] *= np.linspace(1.0, 0.0, 200)
        return x
    return cached(('snare', kind), f)


def tom(freq, dec=0.14):
    def f():
        n = int(0.28 * SR)
        t = np.arange(n) / SR
        fr = freq * (1.0 + 0.65 * np.exp(-t / 0.025))
        x = np.sin(2.0 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / dec)
        fi = min(int(0.0005 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-150:] *= np.linspace(1.0, 0.0, 150)
        return x * 0.85
    return cached(('tom', freq, dec), f)


def clang(freq, dec=0.16):
    def f():
        vr = _voice_rng(('clang', freq, dec))
        n = int(0.32 * SR)
        t = np.arange(n) / SR
        ratios = (1.0, 1.47, 2.09, 2.83)
        x = np.zeros(n)
        for i, r in enumerate(ratios):
            x += np.sin(2.0 * np.pi * freq * r * t) * np.exp(-t / (dec / (1.0 + 0.3 * i))) * (0.45 / (i + 1))
        x += lp(hp(vr.standard_normal(n), 2400.0), 9500.0) * np.exp(-t / 0.025) * 0.3
        fi = min(int(0.0005 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-150:] *= np.linspace(1.0, 0.0, 150)
        return x * 0.8
    return cached(('clang', freq, dec), f)


def hat(open_):
    def f():
        vr = _voice_rng(('hat', open_))
        n = int((0.35 if open_ else 0.09) * SR)
        t = np.arange(n) / SR
        x = lp(hp(vr.standard_normal(n), 7000.0), 13000.0) * np.exp(-t / (0.11 if open_ else 0.018))
        fi = min(int(0.0005 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-100:] *= np.linspace(1.0, 0.0, 100)
        return x
    return cached(('hat', open_), f)


def crash():
    def f():
        vr = _voice_rng(('crash',))
        n = int(1.4 * SR)
        t = np.arange(n) / SR
        x = lp(hp(vr.standard_normal(n), 4500.0), 12000.0) * np.exp(-t / 0.45)
        fi = min(int(0.001 * SR), n // 4)
        x[:fi] *= np.linspace(0.0, 1.0, fi)
        x[-400:] *= np.linspace(1.0, 0.0, 400)
        return x
    return cached('crash', f)


def bass_note(m, n, kind):
    def f():
        t = np.arange(n) / SR
        ph = np.cumsum(np.full(n, float(mtof(m)))) / SR
        sub = np.sin(2.0 * np.pi * ph)
        if kind == 'sq':
            top = osc('square', ph, 0.5)
            x = sub * 0.85 + top * (0.30 + 0.25 * np.exp(-t / 0.07))
            x = np.tanh(x * 1.4)
            x = lp(x, 1200.0)
        elif kind == 'ind':
            top = osc('saw', ph) + osc('saw', ph * 1.005) * 0.5
            x = sub * 0.9 + top * (0.42 + 0.30 * np.exp(-t / 0.06))
            x = np.tanh(x * 2.1)
            x = lp(x, 1450.0)
        else:
            top = osc('saw', ph)
            x = sub * 0.9 + top * (0.32 + 0.25 * np.exp(-t / 0.07))
            x = np.tanh(x * 1.45)
            x = lp(x, 1150.0)
        env = np.minimum(1.0, t / 0.004) * (0.75 + 0.25 * np.exp(-t / 0.12))
        r = min(n, int(0.015 * SR))
        env[-r:] *= np.linspace(1.0, 0.0, r)
        return x * env
    return cached(('bass', m, n, kind), f)


def arp_note(m, n, kind, duty):
    def f():
        t = np.arange(n) / SR
        fr = float(mtof(m))
        ph = np.cumsum(np.full(n, fr)) / SR
        if kind == 'crystal':
            x = (np.sin(2.0 * np.pi * ph) * 0.65 +
                 np.sin(2.0 * np.pi * ph * 2.0) * 0.28 +
                 np.sin(2.0 * np.pi * ph * 3.0) * 0.12 * np.exp(-t / 0.04))
            x = lp(x, 7500.0)
            dec = 0.11
        elif kind == 'elec':
            x = osc('saw', ph) * 0.65 + osc('square', ph * 1.003, duty) * 0.35
            x = lp(x, 4800.0)
            dec = 0.08
        elif kind == 'pluck':
            x = osc('saw', ph) * 0.55 + osc('tri', ph) * 0.45
            x = lp(x, 3800.0)
            dec = 0.09
        else:
            x = osc('square', ph, duty) * 0.8 + osc('tri', ph) * 0.3
            x = lp(x, 5500.0)
            dec = 0.085
        env = np.minimum(1.0, t / 0.002) * np.exp(-t / dec)
        r = min(n, int(0.006 * SR))
        env[-r:] *= np.linspace(1.0, 0.0, r)
        return x * env
    return cached(('arp', m, n, kind, duty), f)


def pad_note(m, n, var):
    def f():
        rel = int(0.5 * SR)
        tot = n + rel
        t = np.arange(tot) / SR
        det = (-9, 4, 11) if var == 0 else (-4, 9, -11)
        x = np.zeros(tot)
        for c in det:
            ph = np.cumsum(np.full(tot, float(mtof(m + c / 100.0)))) / SR
            x += osc('saw', ph) * 0.3
        ph = np.cumsum(np.full(tot, float(mtof(m)))) / SR
        x += np.sin(2.0 * np.pi * ph) * 0.4
        x = lp(x, 1950.0)
        env = np.minimum(1.0, t / 0.35)
        env[n:] *= np.linspace(1.0, 0.0, rel)
        return x * env
    return cached(('pad', m, n, var), f)


def brass_note(m, n, var):
    def f():
        rel = int(0.22 * SR)
        tot = n + rel
        t = np.arange(tot) / SR
        det = (-7, 0, 8) if var == 0 else (-5, 2, 9)
        x = np.zeros(tot)
        for c in det:
            ph = np.cumsum(np.full(tot, float(mtof(m + c / 100.0)))) / SR
            x += osc('saw', ph) * 0.32
        ph_sub = np.cumsum(np.full(tot, float(mtof(m - 12)))) / SR
        x += osc('saw', ph_sub) * 0.25
        # Ataque característico de metal: brillo al abrirse + cuerpo sostenido
        bright = lp(x, 4200.0)
        warm = lp(x, 1300.0)
        sw = np.minimum(1.0, t / 0.065) * (0.45 + 0.55 * np.exp(-t / 0.35))
        x = warm * 0.55 + bright * sw * 0.65
        env = np.minimum(1.0, t / 0.025)
        env[n:] *= np.linspace(1.0, 0.0, rel)
        return x * env
    return cached(('brass', m, n, var), f)


def lead_note(m, n, kind):
    def f():
        rel = int(0.08 * SR)
        tot = n + rel
        t = np.arange(tot) / SR
        fr = float(mtof(m)) * (1.0 + 0.005 * np.sin(2.0 * np.pi * 5.5 * t) * np.clip((t - 0.15) / 0.2, 0.0, 1.0))
        ph = np.cumsum(fr) / SR
        if kind == 'square':
            x = osc('square', ph, 0.5) * 0.5 + osc('saw', ph) * 0.3
        elif kind == 'saw':
            x = osc('saw', ph) * 0.5 + osc('saw', ph * 1.006) * 0.4
        elif kind == 'tri':
            x = osc('tri', ph) * 0.8 + np.sin(4.0 * np.pi * ph) * 0.15
        elif kind == 'crystal':
            x = np.sin(2.0 * np.pi * ph) * 0.55 + osc('tri', ph) * 0.35 + np.sin(4.0 * np.pi * ph) * 0.20
        elif kind == 'brass':
            x = osc('saw', ph) * 0.52 + osc('saw', ph * 1.005) * 0.38 + osc('square', ph * 0.5, 0.5) * 0.22
        else:
            x = osc('square', ph, 0.3) * 0.6
        x = lp(x, 4500.0)
        env = np.minimum(1.0, t / 0.012) * (0.78 + 0.22 * np.exp(-t / 0.15))
        env[n:] *= np.linspace(1.0, 0.0, rel)
        return x * env
    return cached(('lead', m, n, kind), f)


# ---------------------------------------------------------------- motor
class Mix:
    def __init__(self, N, loop=True):
        self.N = N
        self.loop = loop
        self.N_buf = N if loop else N + int(0.5 * SR)
        self.b = {k: np.zeros((self.N_buf, 2), dtype=np.float32)
                  for k in ('dr', 'sn', 'bass', 'pad', 'arp', 'lead', 'brass')}

    def add(self, bus, x, pos, pan=0.0, vol=1.0):
        gl = np.cos((pan + 1.0) * np.pi / 4.0) * vol
        gr = np.sin((pan + 1.0) * np.pi / 4.0) * vol
        L = len(x)
        buf = self.b[bus]
        if self.loop:
            N = self.N
            pos = int(pos) % N
            e = min(L, N - pos)
            buf[pos:pos + e, 0] += x[:e] * gl
            buf[pos:pos + e, 1] += x[:e] * gr
            if e < L:
                rest = x[e:]
                while len(rest):
                    k = min(len(rest), N)
                    buf[:k, 0] += rest[:k] * gl
                    buf[:k, 1] += rest[:k] * gr
                    rest = rest[k:]
        else:
            pos = int(pos)
            if pos < 0 or pos >= self.N_buf:
                return
            seg = x[:self.N_buf - pos]
            buf[pos:pos + len(seg), 0] += seg * gl
            buf[pos:pos + len(seg), 1] += seg * gr


def circ_conv(x, ir):
    N = x.shape[0]
    L = ir.shape[0]
    nf = 1 << int(np.ceil(np.log2(N + L)))
    y = np.fft.irfft(np.fft.rfft(x, nf, axis=0) * np.fft.rfft(ir, nf, axis=0), nf, axis=0)
    out = y[:N].copy()
    tail = y[N:N + L - 1]
    out[:len(tail)] += tail
    return out


def lin_conv(x, ir):
    N = x.shape[0]
    L = ir.shape[0]
    nf = 1 << int(np.ceil(np.log2(N + L)))
    y = np.fft.irfft(np.fft.rfft(x, nf, axis=0) * np.fft.rfft(ir, nf, axis=0), nf, axis=0)
    return y[:N].copy()


def make_ir(seconds, tau, seed):
    r = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = np.stack([r.standard_normal(n), r.standard_normal(n)], axis=1) * np.exp(-t / tau)[:, None]
    ir = lp(ir, 5500.0, pad=False)
    ir = hp(ir, 180.0, pad=False)
    pre = int(0.012 * SR)
    ir = np.concatenate([np.zeros((pre, 2)), ir])
    return ir / np.sqrt(np.sum(ir ** 2)) * 1.2


def circ_delay(x, d, fb=0.45, taps=6):
    out = np.zeros_like(x)
    for k in range(1, taps + 1):
        y = np.roll(x, k * d, axis=0)
        if k % 2 == 1:
            y = y[:, ::-1]
        out += y * (fb ** k)
    return out


def lin_delay(x, d, fb=0.45, taps=6):
    out = np.zeros_like(x)
    N = x.shape[0]
    for k in range(1, taps + 1):
        sh = k * d
        if sh >= N:
            break
        y = np.zeros_like(x)
        src = x[:N - sh]
        if k % 2 == 1:
            src = src[:, ::-1]
        y[sh:] = src
        out += y * (fb ** k)
    return out


def make_phrase(seed, dens):
    r = np.random.default_rng(seed)
    pool = TEMPL[dens]
    ta, tb, tc = (pool[int(r.integers(len(pool)))] for _ in range(3))

    def motif(t, end=None):
        d = 0
        o = []
        for k, (s, l) in enumerate(t):
            if k > 0:
                d += int(r.choice([-2, -1, -1, 0, 1, 1, 2]))
            d = max(-3, min(3, d))
            o.append([s, l, d])
        if end is not None:
            o[-1][2] = end
        return o

    m1, m2, m3, m4, m5 = motif(ta), motif(tb), motif(ta), motif(tc, 0), motif(tc, 2)
    return [m1, m2, m1, m4, m1, m2, m3, m5]


def tone_midi(base_low, pc, off):
    return base_low + ((pc - base_low) % 12) + off


def seq_tone(offs, i, use7):
    seq = offs if use7 else offs[:3]
    return seq[i % len(seq)] + 12 * (i // len(seq))


def _emit_pad(M, run, SS, sp):
    n = run['bars'] * 16 * SS
    pc, offs = run['pc'], run['offs']
    base = 48 + ((pc - 48) % 12)
    voicing = [offs[0], offs[2], offs[1] + 12, offs[3] + 12]
    for o in voicing:
        m = base + o
        M.add('pad', pad_note(m, n, 0), run['b0'] * SS, -0.35, 0.5 * run['lv'])
        M.add('pad', pad_note(m, n, 1), run['b0'] * SS, 0.35, 0.5 * run['lv'])


def _emit_brass(M, b0, bars_len, pc, offs, SS, lv):
    n = bars_len * 16 * SS
    base = 48 + ((pc - 48) % 12)
    for o in (offs[0], offs[2]):
        m = base + o
        M.add('brass', brass_note(m, n, 0), b0 * SS, -0.28, 0.52 * lv)
        M.add('brass', brass_note(m, n, 1), b0 * SS, 0.28, 0.52 * lv)


def render_song(sp):
    bpm, key = sp['bpm'], sp['key']
    SS = int(round(SR * 15.0 / bpm))
    total_bars = sum(s['bars'] for s in sp['sections'])
    N = total_bars * 16 * SS
    loop = sp['loop']
    M = Mix(N, loop=loop)
    sd = sp['seed']
    kk = kick(*sp['kick'])
    sn = snare(sp['snare'])
    dp = DRUMS[sp['drumpat']]
    rr = np.random.default_rng(sd)
    phrases = {v: make_phrase(sd * 10 + i, sp['dens']) for i, v in enumerate('ABC')}
    kicks = []
    bar_g = 0
    for sec in sp['sections']:
        prog = sp['progs'][sec['prog']]
        pat = DRUMS[sec['dp']] if sec['dp'] else dp
        lvl = sec['drums']
        run = None
        for b in range(sec['bars']):
            root, q = prog[b % len(prog)]
            offs = CH[q]
            pc = (key + sec['shift'] + root) % 12
            b0 = (bar_g + b) * 16
            last = b == sec['bars'] - 1
            # --- bateria
            if lvl:
                fill = sec['fill'] and last and lvl >= 2 and sec['bars'] >= 4
                for s in range(16):
                    pos = (b0 + s) * SS
                    kv = pat['k'][s]
                    if kv != '.' and not (fill and s >= 12):
                        v = int(kv) / 9.0
                        M.add('dr', kk, pos, 0.0, v)
                        kicks.append((pos, v))
                    if lvl >= 2 and pat['s'][s] != '.' and not (fill and s >= 12):
                        M.add('sn', sn, pos, 0.05, int(pat['s'][s]) / 9.0 * 0.85)
                    hv = pat['h'][s]
                    if hv != '.':
                        M.add('dr', hat(False), pos, 0.25 if s % 4 == 2 else -0.25,
                              int(hv) / 9.0 * (0.8 + 0.2 * rr.random()) * 0.5)
                    elif lvl >= 3:
                        M.add('dr', hat(False), pos, -0.2 if s % 2 else 0.2, 0.12 * (0.7 + 0.3 * rr.random()))
                    if lvl >= 2 and pat['o'][s] != '.':
                        M.add('dr', hat(True), pos, 0.3, int(pat['o'][s]) / 9.0 * 0.5)
                if fill:
                    for j, s in enumerate(range(12, 16)):
                        M.add('sn', sn, (b0 + s) * SS, 0.05, 0.45 + 0.15 * j)
                        if sec['toms'] > 0:
                            M.add('dr', tom(160.0 - j * 22.0), (b0 + s) * SS, -0.3 + 0.2 * j, 0.5 * sec['toms'])
                if b == 0 and sec['crash'] and lvl >= 2:
                    M.add('dr', crash(), b0 * SS, -0.2, 0.45)
                    kicks.append((b0 * SS, 1.0))
            # --- toms (M2 arido/percusivo)
            if sec['toms'] > 0:
                for step, freq, pan, v in ((3, 135.0, -0.35, 0.55), (6, 110.0, 0.35, 0.6),
                                           (11, 150.0, -0.25, 0.5), (14, 98.0, 0.30, 0.7)):
                    M.add('dr', tom(freq), (b0 + step) * SS, pan, v * sec['toms'])
            # --- clangs industriales (M5)
            if sec['clangs'] > 0:
                M.add('sn', clang(290.0), (b0 + 4) * SS, -0.35, 0.45 * sec['clangs'])
                if b % 2 == 1:
                    M.add('sn', clang(415.0), (b0 + 12) * SS, 0.35, 0.50 * sec['clangs'])
            # --- riser
            if last and sec['riser']:
                dur = 16 * SS / SR
                n_r = int(dur * SR)
                tt = np.arange(n_r) / SR
                rz = noise_sweep(dur, 400.0, 9000.0, rr, a=dur, d=1e6, vol=0.5, k=6) * (tt / dur)
                M.add('sn', rz, b0 * SS, 0.0, 0.55)
                sw_f = np.sin(2.0 * np.pi * np.cumsum(220.0 * (4.0 ** (tt / dur))) / SR) * (tt / dur) * 0.15
                M.add('sn', sw_f, b0 * SS, 0.0, 0.5)
            # --- bajo
            if sec['bass']:
                bp = BASS[sec['bass']]
                toks = [i for i, c in enumerate(bp) if c != '.']
                for ti, i in enumerate(toks):
                    j = toks[ti + 1] if ti + 1 < len(toks) else 16
                    off = {'r': 0, 'o': 12, 'f': 7, 't': offs[1]}[bp[i]]
                    m = tone_midi(28, pc, off)
                    nlen = int((j - i) * SS * (0.9 if j - i <= 2 else 0.96))
                    M.add('bass', bass_note(m, nlen, sp['bass_kind']), (b0 + i) * SS, 0.0, 1.0)
            # --- arpegio
            if sec['arp']:
                ap = ARP[sec['arp']]
                for i, c in enumerate(ap):
                    if c == '.':
                        continue
                    m = tone_midi(55, pc, seq_tone(offs, int(c), sp['arp7']))
                    M.add('arp', arp_note(m, int(SS * 1.8), sp['arp_kind'], sp['arp_duty']),
                          (b0 + i) * SS, 0.45 if i % 2 else -0.45, 1.0)
            # --- pad sostenido
            if sec['pad'] > 0:
                key_c = (pc, q)
                if run and run['c'] == key_c:
                    run['bars'] += 1
                else:
                    if run:
                        _emit_pad(M, run, SS, sp)
                    run = dict(c=key_c, b0=b0, bars=1, pc=pc, offs=offs, lv=sec['pad'])
            # --- metales sinteticos (brass)
            if sec['brass'] > 0:
                if sp['layer'] == 'combate':
                    # Acentos rítmicos de ataque en capa combate
                    _emit_brass(M, b0, 1, pc, offs, SS, sec['brass'] * 0.85)
                    if b % 2 == 1:
                        _emit_brass(M, b0 + 10, 1, pc, offs, SS, sec['brass'] * 0.70)
                else:
                    _emit_brass(M, b0, 1, pc, offs, SS, sec['brass'])
            # --- melodia principal
            if sec['lead']:
                var, anchor, octs = sec['lead']
                for s, l, d in phrases[var][b % 8]:
                    idx = max(0, anchor + d)
                    m = tone_midi(64, pc, seq_tone(offs, idx, True)) + octs
                    while m > 88:
                        m -= 12
                    nlen = int(l * SS * 0.94)
                    M.add('lead', lead_note(m, nlen, sp['lead_kind']), (b0 + s) * SS, 0.08, 1.0)
        if run:
            _emit_pad(M, run, SS, sp)
        bar_g += sec['bars']
    return M, N, SS, kicks


def duck_env(N, kicks, depth, tau=0.09, loop=True):
    duck = np.ones(N, dtype=np.float32)
    if depth <= 0.0:
        return duck
    L = int(0.35 * SR)
    t_s = np.arange(L) / SR
    atk = np.minimum(1.0, t_s / 0.004)
    rel = np.minimum(1.0, (L - 1 - np.arange(L)) / max(int(0.004 * SR), 1))
    shape = 1.0 - depth * atk * rel * np.exp(-t_s / tau)
    for pos, v in kicks:
        if loop:
            idx = (int(pos) + np.arange(L)) % N
            duck[idx] = np.minimum(duck[idx], 1.0 - (1.0 - shape) * v)
        else:
            p0 = int(pos)
            if p0 < N:
                k = min(L, N - p0)
                duck[p0:p0 + k] = np.minimum(duck[p0:p0 + k], 1.0 - (1.0 - shape[:k]) * v)
    return duck


def mixdown(sp, M, N, SS, kicks):
    b = M.b
    lv = sp['lv']
    loop = sp['loop']
    N_buf = M.N_buf
    dk = duck_env(N_buf, kicks, sp['duck'], loop=loop)[:, None]
    dr = b['dr'] * lv['drums'] + b['sn'] * lv['drums']
    bass = b['bass'] * lv['bass'] * (1.0 - (1.0 - dk) * 0.6)
    pad = lp(b['pad'] * lv['pad'] * dk, 5000.0, pad=not loop)
    arp = b['arp'] * lv['arp'] * (1.0 - (1.0 - dk) * 0.5)
    lead = b['lead'] * lv['lead']
    brass = b['brass'] * lv['brass'] * (1.0 - (1.0 - dk) * 0.35)
    dry = dr + bass + pad + arp + lead + brass

    dly_in = arp * 0.5 + lead * 0.55 + brass * 0.25
    delay = (circ_delay if loop else lin_delay)(dly_in, 3 * SS, 0.45) * sp['delay']
    ir = make_ir(2.4, 0.6, sp['seed'])
    rv_in = pad * 0.35 + lead * 0.45 + arp * 0.20 + brass * 0.35 + b['sn'] * lv['drums'] * 0.35 + delay * 0.4
    conv_fn = circ_conv if loop else lin_conv
    rev = conv_fn(rv_in.astype(np.float64), ir) * sp['reverb']
    out = dry + delay + rev
    return out[:N]


def finish(x, target=0.088, ceil=CEIL_FULL, is_loop=True, fade_out_s=0.8):
    x = np.asarray(x, dtype=np.float64)
    x -= x.mean(axis=0, keepdims=True)
    x = hp(x, 28.0, pad=not is_loop)
    rms = max(float(np.sqrt(np.mean(x ** 2))), 1e-9)
    x *= target / rms
    knee = ceil * 0.68
    a = np.abs(x)
    x = np.where(a < knee, x, np.sign(x) * (knee + (ceil - knee) * np.tanh((a - knee) / max(ceil - knee, 1e-6))))
    if is_loop:
        edge = min(int(0.006 * SR), len(x) // 8)
        if edge > 1:
            x[:edge] *= (0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, edge))))[:, None]
            x[-edge:] *= (0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, edge))))[:, None]
    else:
        fi = min(int(0.020 * SR), len(x) // 8)
        fo = min(max(int(fade_out_s * SR), int(0.015 * SR)), len(x) // 2)
        if fi > 1:
            x[:fi] *= (0.5 * (1.0 - np.cos(np.linspace(0.0, np.pi, fi))))[:, None]
        if fo > 1:
            x[-fo:] *= (0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, fo))))[:, None]
    return x


def write_stereo_wav(path, x):
    pcm = np.round(np.clip(x, -1.0, 1.0) * 32767.0).astype('<i2')
    with wave.open(str(path), 'wb') as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def encode(name, x):
    OUT.mkdir(parents=True, exist_ok=True)
    ff = shutil.which('ffmpeg')
    if ff is None:
        dest = OUT / f'{name}.wav'
        write_stereo_wav(dest, x)
        print(f'  [aviso] ffmpeg no encontrado: guardado como {dest.name}')
        return dest
    tmp = Path(tempfile.gettempdir()) / f'vz_{name}.wav'
    write_stereo_wav(tmp, x)
    dest = OUT / f'{name}.ogg'
    try:
        r = subprocess.run(
            [ff, '-y', '-loglevel', 'error', '-i', str(tmp), '-map_metadata', '-1',
             '-c:a', 'libvorbis', '-q:a', '4', str(dest)],
            capture_output=True, text=True,
        )
        if r.returncode != 0:
            raise RuntimeError(r.stderr)
    finally:
        if tmp.exists():
            os.remove(tmp)
    return dest


def build_song(name):
    sp = SONGS[name]
    _cache.clear()
    M, N, SS, kicks = render_song(sp)
    is_layer = sp['layer'] in ('base', 'combate')
    target = 0.075 if is_layer else 0.088
    ceil = CEIL_LAYER if is_layer else CEIL_FULL
    fade_out_s = 1.4 if not sp['loop'] else 0.0
    x = finish(mixdown(sp, M, N, SS, kicks), target=target, ceil=ceil, is_loop=sp['loop'], fade_out_s=fade_out_s)
    dur = N / SR
    encode(name, x)
    tag = 'LOOP' if sp['loop'] else 'ONE-SHOT'
    print(f'{name:16s} {dur:6.2f}s  bpm {sp["bpm"]:3d}  compases {N // (16 * SS):2d}  [{tag}]')


def build_victoria():
    """Fanfarria corta de victoria (4.50 s, La mayor heroico, sin loop)."""
    _cache.clear()
    bpm = 128
    SS = int(round(SR * 15.0 / bpm))
    L = int(round(4.50 * SR))
    N = int(round(6.50 * SR))
    M = Mix(N, loop=False)
    kk = kick(50, 120, 0.14, 1.3)
    sn = snare('snare')
    # Redoble breve + acorde triunfal
    for s in (0, 1, 2, 3):
        M.add('sn', sn, s * SS, 0.05, 0.4 + 0.15 * s)
    for pos in (4, 8, 12):
        M.add('dr', kk, pos * SS, 0.0, 0.95)
    M.add('dr', crash(), 4 * SS, -0.2, 0.55)
    M.add('dr', crash(), 12 * SS, 0.2, 0.6)
    mel = [(69, 4, 2), (73, 6, 2), (76, 8, 4), (81, 12, 16)]
    for m, s, l in mel:
        M.add('lead', lead_note(m, int(l * SS), 'brass'), s * SS, 0.0, 1.0)
        M.add('brass', brass_note(m - 12, int(l * SS), 0), s * SS, -0.25, 0.7)
        M.add('brass', brass_note(m - 12, int(l * SS), 1), s * SS, 0.25, 0.7)
    for i, m in enumerate((69, 73, 76, 81, 85)):
        M.add('arp', arp_note(m, int(SS * 2), 'crystal', 0.5), (12 + i) * SS, -0.3 + 0.15 * i, 0.65)
    for m in (57, 61, 64, 69):
        M.add('pad', pad_note(m, int(24 * SS), m % 2), 4 * SS, -0.3 if m % 2 else 0.3, 0.55)
    M.add('bass', bass_note(33, int(26 * SS), 'saw'), 4 * SS, 0.0, 0.95)
    sp = dict(lv=dict(pad=0.58, arp=0.35, lead=0.48, bass=0.72, drums=0.80, brass=0.75),
              duck=0.0, delay=0.35, reverb=0.50, seed=920, loop=False)
    mixd = mixdown(sp, M, N, SS, [])[:L].copy()
    x = finish(mixd, target=0.092, ceil=CEIL_FULL, is_loop=False, fade_out_s=0.95)
    encode('victoria', x)
    print(f'{"victoria":16s} {L / SR:6.2f}s  bpm {bpm:3d}  (jingle, sin loop)')


def build_derrota():
    """Corte dramatico de derrota (4.80 s, La menor descendente, sin loop)."""
    _cache.clear()
    bpm = 84
    SS = int(round(SR * 15.0 / bpm))
    L = int(round(4.80 * SR))
    N = int(round(7.00 * SR))
    M = Mix(N, loop=False)
    kk = kick(44, 105, 0.22, 1.5)
    M.add('dr', kk, 0, 0.0, 1.0)
    M.add('dr', kk, 8 * SS, 0.0, 0.85)
    M.add('sn', snare('metal'), 8 * SS, 0.0, 0.55)
    notes = [(76, 0, 4), (72, 4, 4), (69, 8, 4), (64, 12, 12)]
    for m, s, l in notes:
        M.add('lead', lead_note(m, int(l * SS * 0.95), 'saw'), s * SS, 0.05, 0.9)
        M.add('brass', brass_note(m - 12, int(l * SS * 0.95), 0), s * SS, -0.25, 0.65)
    for i, m in enumerate((45, 48, 52, 57)):
        M.add('pad', pad_note(m, int(20 * SS), i % 2), 0, -0.3 if i % 2 else 0.3, 0.55)
    M.add('bass', bass_note(33, int(12 * SS), 'ind'), 0, 0.0, 0.95)
    M.add('bass', bass_note(29, int(12 * SS), 'ind'), 12 * SS, 0.0, 0.75)
    sp = dict(lv=dict(pad=0.60, arp=0.25, lead=0.45, bass=0.72, drums=0.78, brass=0.68),
              duck=0.0, delay=0.35, reverb=0.58, seed=921, loop=False)
    mixd = mixdown(sp, M, N, SS, [])[:L].copy()
    x = finish(mixd, target=0.085, ceil=CEIL_FULL, is_loop=False, fade_out_s=1.0)
    encode('derrota', x)
    print(f'{"derrota":16s} {L / SR:6.2f}s  bpm {bpm:3d}  (jingle, sin loop)')


def main():
    names = sys.argv[1:] or ALL_TRACKS
    unknown = [n for n in names if n not in ALL_TRACKS]
    assert not unknown, f'Pistas desconocidas: {unknown}'
    for n in names:
        if n == 'victoria':
            build_victoria()
        elif n == 'derrota':
            build_derrota()
        else:
            build_song(n)


if __name__ == '__main__':
    main()

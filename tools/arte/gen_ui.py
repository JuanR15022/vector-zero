"""Genera los assets 2D de interfaz y promocionales (low-poly por codigo propio) para VECTOR ZERO.

Archivos generados en assets/ui/:
  - icono.png (256x256 RGBA) + icono.ico (16, 32, 48, 64, 128, 256)
  - logo.png (1600x400 RGBA, letras geometricas con poligonos, fondo transparente)
  - portada.png (1920x1080 RGBA)
  - fondo_menu.png (1920x1080 RGBA, sin texto)

Uso: python tools/arte/gen_ui.py
"""
import math
import sys
from pathlib import Path

import numpy as np

AQUI = Path(__file__).resolve().parent
if str(AQUI) not in sys.path:
    sys.path.insert(0, str(AQUI))

from comun import (  # noqa: E402
    ALERTA_CARMESI,
    AMBAR_CONTENEDOR,
    AMARILLO_BALIZA,
    AZUL_ESCUDO,
    AZUL_NOCHE,
    BLANCO_HALO,
    BLANCO_PURO,
    BLANCO_TITANIO,
    CIAN_PULSO,
    DIR_UI,
    ESPACIO_OSCURO,
    GRAFITO_OBSIDIANA,
    NARANJA_AVISO,
    ROJO_AMENAZA,
    Lienzo,
    configurar_stdout,
    cruz3,
    dot3,
    escalar_color,
    hex_rgb,
    hex_rgba,
    mezclar,
    proyectar_y_dibujar_malla,
    puntos_octagono,
    rotar_punto,
)

TAMANOS_ICO = [(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]


def _proyectar_punto_3d(
    p: tuple[float, float, float],
    *,
    centro_pantalla: tuple[float, float],
    escala: float,
    yaw: float = 0.0,
    pitch: float = 0.0,
    roll: float = 0.0,
    fov_px: float = 0.0,
    y_arriba: bool = True,
) -> tuple[float, float]:
    vc = rotar_punto(p, yaw=yaw, pitch=pitch, roll=roll)
    signo_y = -1.0 if y_arriba else 1.0
    if fov_px > 0.0:
        z_rel = max(0.5, fov_px / max(escala, 1e-4) - vc[2])
        factor = fov_px / z_rel
    else:
        factor = escala
    return (centro_pantalla[0] + vc[0] * factor, centro_pantalla[1] + signo_y * vc[1] * factor)


def _asegurar_winding_exterior(
    verts: list[tuple[float, float, float]],
    caras: list[tuple],
    centro: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> list[tuple]:
    """Reordena caras cuyos triangulos apunten hacia el interior respecto a centro."""
    salida = []
    for cara in caras:
        idx = list(cara[0])
        p0, p1, p2 = verts[idx[0]], verts[idx[1]], verts[idx[2]]
        a = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
        b = (p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2])
        n = cruz3(a, b)
        cx = sum(verts[i][0] for i in idx) / len(idx) - centro[0]
        cy = sum(verts[i][1] for i in idx) / len(idx) - centro[1]
        cz = sum(verts[i][2] for i in idx) / len(idx) - centro[2]
        if dot3(n, (cx, cy, cz)) < 0.0:
            idx.reverse()
        salida.append((idx, *cara[1:]))
    return salida


# ============================================================================
# Tipografia geometrica propia por poligonos para "VECTOR ZERO"
# ============================================================================
def _glifo_poligonos(letra: str) -> list[tuple[list[tuple[float, float]], str]]:
    """Devuelve lista de (poligono_normalizado_0_1, rol) para cada letra geometrica."""
    # Roles: 'principal', 'luz', 'sombra', 'acento'
    if letra == 'V':
        return [
            ([(0.00, 0.00), (0.24, 0.00), (0.50, 0.74), (0.50, 1.00), (0.36, 1.00)], 'principal'),
            ([(1.00, 0.00), (0.76, 0.00), (0.50, 0.74), (0.50, 1.00), (0.64, 1.00)], 'sombra'),
            ([(0.00, 0.00), (0.24, 0.00), (0.32, 0.22), (0.08, 0.22)], 'luz'),
            ([(0.44, 0.80), (0.56, 0.80), (0.50, 1.00)], 'acento'),
        ]
    if letra == 'E':
        return [
            ([(0.00, 0.00), (0.24, 0.00), (0.24, 1.00), (0.00, 1.00)], 'principal'),
            ([(0.24, 0.00), (0.98, 0.00), (0.86, 0.21), (0.24, 0.21)], 'luz'),
            ([(0.24, 0.39), (0.82, 0.39), (0.74, 0.59), (0.24, 0.59)], 'acento'),
            ([(0.24, 0.79), (0.98, 0.79), (0.88, 1.00), (0.24, 1.00)], 'sombra'),
        ]
    if letra == 'C':
        return [
            ([(0.16, 0.00), (0.96, 0.00), (0.86, 0.21), (0.26, 0.21), (0.00, 0.20)], 'luz'),
            ([(0.00, 0.20), (0.24, 0.21), (0.24, 0.79), (0.00, 0.80)], 'principal'),
            ([(0.00, 0.80), (0.26, 0.79), (0.88, 0.79), (0.98, 1.00), (0.16, 1.00)], 'sombra'),
            ([(0.82, 0.00), (0.96, 0.00), (0.92, 0.21), (0.78, 0.21)], 'acento'),
        ]
    if letra == 'T':
        return [
            ([(0.00, 0.00), (1.00, 0.00), (0.90, 0.22), (0.10, 0.22)], 'luz'),
            ([(0.37, 0.22), (0.63, 0.22), (0.63, 1.00), (0.37, 1.00)], 'principal'),
            ([(0.50, 0.22), (0.63, 0.22), (0.63, 1.00), (0.50, 1.00)], 'sombra'),
            ([(0.37, 0.86), (0.63, 0.86), (0.58, 1.00), (0.42, 1.00)], 'acento'),
        ]
    if letra == 'O':
        return [
            ([(0.18, 0.00), (0.82, 0.00), (1.00, 0.20), (0.76, 0.21), (0.24, 0.21), (0.00, 0.20)], 'luz'),
            ([(0.00, 0.20), (0.24, 0.21), (0.24, 0.79), (0.00, 0.80)], 'principal'),
            ([(0.76, 0.21), (1.00, 0.20), (1.00, 0.80), (0.76, 0.79)], 'sombra'),
            ([(0.00, 0.80), (0.24, 0.79), (0.76, 0.79), (1.00, 0.80), (0.82, 1.00), (0.18, 1.00)], 'sombra'),
            ([(0.24, 0.21), (0.38, 0.21), (0.24, 0.36)], 'acento'),
        ]
    if letra == 'R':
        return [
            ([(0.00, 0.00), (0.24, 0.00), (0.24, 1.00), (0.00, 1.00)], 'principal'),
            ([(0.24, 0.00), (0.84, 0.00), (1.00, 0.18), (1.00, 0.42), (0.82, 0.56), (0.24, 0.56), (0.24, 0.37), (0.74, 0.37), (0.74, 0.20), (0.24, 0.20)], 'luz'),
            ([(0.44, 0.56), (0.70, 0.56), (1.00, 1.00), (0.73, 1.00)], 'sombra'),
            ([(0.76, 0.20), (1.00, 0.18), (1.00, 0.42), (0.76, 0.37)], 'acento'),
        ]
    if letra == 'Z':
        return [
            ([(0.00, 0.00), (0.98, 0.00), (0.98, 0.21), (0.06, 0.21)], 'luz'),
            ([(0.98, 0.21), (0.68, 0.21), (0.00, 0.79), (0.30, 0.79)], 'principal'),
            ([(0.00, 0.79), (0.98, 0.79), (0.92, 1.00), (0.00, 1.00)], 'sombra'),
            ([(0.68, 0.21), (0.98, 0.21), (0.82, 0.36), (0.54, 0.36)], 'acento'),
        ]
    return []


def renderizar_logo(ancho: int = 1600, alto: int = 400) -> Lienzo:
    """Dibuja el logo 'VECTOR ZERO' 100% con poligonos geometricos y brillo cian."""
    # Trabajamos a 1600x400 y escalamos al final si se pidio otro tamano
    w, h = 1600, 400
    L = Lienzo(w, h)
    glow = Lienzo(w, h)

    cian = hex_rgb(CIAN_PULSO)
    titanio = hex_rgb(BLANCO_TITANIO)
    puro = hex_rgb(BLANCO_PURO)
    medio = mezclar(titanio, hex_rgb(AZUL_ESCUDO), 0.32)
    sombra = (34, 58, 92)
    osc = hex_rgb(AZUL_NOCHE)

    col_rol = {
        'luz': (*puro, 255),
        'principal': (*titanio, 255),
        'sombra': (*medio, 255),
        'acento': (*cian, 255),
    }

    # Emblema delta geometrico detras de la union VECTOR / ZERO
    cx_e, cy_e = 858.0, 200.0
    delta_ext = [(cx_e - 85, cy_e + 128), (cx_e + 12, cy_e - 142), (cx_e + 98, cy_e + 128), (cx_e + 6, cy_e + 74)]
    delta_int = [(cx_e - 42, cy_e + 94), (cx_e + 10, cy_e - 76), (cx_e + 52, cy_e + 94), (cx_e + 6, cy_e + 60)]
    L.poli(delta_ext, (*sombra, 220), borde=(*cian, 240), ancho_borde=3)
    L.poli(delta_int, (*osc, 210), borde=(*cian, 180), ancho_borde=2)
    glow.poli(delta_ext, (*cian, 120))

    # Lineas de velocidad laterales
    L.poli([(52, 108), (440, 108), (420, 118), (40, 118)], (*cian, 220))
    L.poli([(1120, 286), (1558, 286), (1546, 296), (1108, 296)], (*cian, 220))
    glow.poli([(52, 108), (440, 108), (420, 118), (40, 118)], (*cian, 170))
    glow.poli([(1120, 286), (1558, 286), (1546, 296), (1108, 296)], (*cian, 170))

    # Cadena "VECTOR ZERO"
    texto = 'VECTOR ZERO'
    letra_w = 108.0
    letra_h = 152.0
    espacio_x = 24.0
    espacio_pal = 56.0
    sesgo = -0.14  # inclinacion dinamica sci-fi

    total_w = 10 * letra_w + 8 * espacio_x + espacio_pal
    cursor_x = (w - total_w) * 0.5 + 14.0
    y0 = (h - letra_h) * 0.5 - 6.0

    def mapear(nx: float, ny: float, ox: float, dx: float = 0.0, dy: float = 0.0) -> tuple[float, float]:
        px = ox + nx * letra_w + (1.0 - ny) * (letra_h * abs(sesgo)) * (1.0 if sesgo < 0 else -1.0) + dx
        py = y0 + ny * letra_h + dy
        return (px, py)

    # Sombra 3D extruida detras de cada letra
    cx_temp = cursor_x
    for ch in texto:
        if ch == ' ':
            cx_temp += espacio_pal
            continue
        for poly_n, _ in _glifo_poligonos(ch):
            pts_sombra = [mapear(nx, ny, cx_temp, dx=9.0, dy=11.0) for nx, ny in poly_n]
            L.poli(pts_sombra, (*osc, 240), borde=(*sombra, 200), ancho_borde=2)
        cx_temp += letra_w + espacio_x

    # Caras frontales facetadas + glow cian
    cx_temp = cursor_x
    for ch in texto:
        if ch == ' ':
            cx_temp += espacio_pal
            continue
        for poly_n, rol in _glifo_poligonos(ch):
            pts = [mapear(nx, ny, cx_temp) for nx, ny in poly_n]
            borde_c = (*cian, 240) if rol == 'acento' else (*osc, 230)
            L.poli(pts, col_rol[rol], borde=borde_c, ancho_borde=2)
            if rol == 'acento':
                glow.poli(pts, (*cian, 210))
            else:
                glow.poli(pts, (*cian, 48))
        cx_temp += letra_w + espacio_x

    # Barra inferior de acento bajo toda la marca
    L.poli([(110, 314), (820, 314), (806, 326), (98, 326)], (*hex_rgb(AMBAR_CONTENEDOR), 235))
    L.poli([(834, 314), (1492, 314), (1480, 326), (822, 326)], (*cian, 245))
    glow.poli([(834, 314), (1492, 314), (1480, 326), (822, 326)], (*cian, 180))

    L.agregar_brillo(glow, radio=16.0, intensidad=0.9, aditivo=True)
    if (ancho, alto) != (w, h):
        return L.redimensionar(ancho, alto)
    return L


# ============================================================================
# Mallas 3D low-poly: caza VZ-01, nave enemiga, planeta, asteroides
# ============================================================================
def _malla_caza_vz01(escala_cabina_brillo: bool = True):
    """Malla 3D low-poly del caza VZ-01 Albatros (+Z proa, +Y arriba)."""
    titanio = hex_rgb(BLANCO_TITANIO)
    gris_claro = (188, 206, 224)
    azul_acero = (42, 68, 102)
    grafito = hex_rgb(GRAFITO_OBSIDIANA)
    cian = hex_rgb(CIAN_PULSO)
    escudo = hex_rgb(AZUL_ESCUDO)

    verts: list[tuple[float, float, float]] = [
        # Fuselaje (0..9)
        (0.0, -0.02, 3.40),   # 0 punta nariz
        (-0.32, 0.14, 1.50),  # 1 nariz sup L
        (0.32, 0.14, 1.50),   # 2 nariz sup R
        (0.0, -0.22, 1.40),   # 3 nariz inf
        (-0.56, 0.22, -0.35), # 4 cuerpo L
        (0.56, 0.22, -0.35),  # 5 cuerpo R
        (0.0, 0.42, -0.35),   # 6 lomo
        (0.0, -0.28, -0.40),  # 7 panza
        (-0.52, 0.18, -2.10), # 8 popa L
        (0.52, 0.18, -2.10),  # 9 popa R
        (0.0, 0.28, -2.05),   # 10 popa lomo
        (0.0, -0.22, -1.95),  # 11 popa panza
        # Cabina (12..15)
        (0.0, 0.46, 0.95),    # 12 frente cabina
        (-0.26, 0.30, 0.35),  # 13 cabina L
        (0.26, 0.30, 0.35),   # 14 cabina R
        (0.0, 0.52, 0.10),    # 15 pico cabina
        # Alas L (16..20)
        (-0.48, 0.10, 0.45),  # 16 raiz frente
        (-0.48, -0.08, 0.45), # 17 raiz frente inf
        (-3.25, 0.04, -1.55), # 18 punta ala L sup
        (-3.25, -0.06, -1.55),# 19 punta ala L inf
        (-0.52, 0.06, -1.75), # 20 raiz atras
        (-0.52, -0.10, -1.75),# 21 raiz atras inf
        # Alas R (22..27)
        (0.48, 0.10, 0.45),   # 22
        (0.48, -0.08, 0.45),  # 23
        (3.25, 0.04, -1.55),  # 24
        (3.25, -0.06, -1.55), # 25
        (0.52, 0.06, -1.75),  # 26
        (0.52, -0.10, -1.75), # 27
        # Estabilizadores dobles (28..33)
        (-0.45, 0.18, -1.25), # 28
        (-0.98, 1.02, -2.15), # 29
        (-0.52, 0.16, -2.15), # 30
        (0.45, 0.18, -1.25),  # 31
        (0.98, 1.02, -2.15),  # 32
        (0.52, 0.16, -2.15),  # 33
        # Toberas (34..37)
        (-0.34, 0.02, -2.28), # 34
        (-0.12, 0.02, -2.28), # 35
        (0.12, 0.02, -2.28),  # 36
        (0.34, 0.02, -2.28),  # 37
    ]

    caras_fuselaje = _asegurar_winding_exterior(
        verts,
        [
            ([0, 1, 2], titanio),
            ([0, 3, 1], gris_claro),
            ([0, 2, 3], gris_claro),
            ([1, 4, 6], titanio),
            ([1, 6, 2], titanio),
            ([2, 6, 5], titanio),
            ([1, 3, 7, 4], azul_acero),
            ([2, 5, 7, 3], azul_acero),
            ([4, 8, 10, 6], titanio),
            ([5, 6, 10, 9], gris_claro),
            ([4, 7, 11, 8], grafito),
            ([5, 9, 11, 7], grafito),
            ([8, 11, 10], grafito),
            ([9, 10, 11], grafito),
        ],
        centro=(0.0, 0.05, 0.1),
    )

    col_cab = cian if escala_cabina_brillo else escudo
    caras_cabina = _asegurar_winding_exterior(
        verts,
        [
            ([12, 13, 15], col_cab, {'emisivo': escala_cabina_brillo}),
            ([12, 15, 14], mezclar(col_cab, BLANCO_PURO, 0.25), {'emisivo': escala_cabina_brillo}),
            ([13, 6, 15], escudo),
            ([14, 15, 6], escudo),
        ],
        centro=(0.0, 0.25, 0.35),
    )

    caras_ala_l = _asegurar_winding_exterior(
        verts,
        [
            ([16, 18, 20], titanio),
            ([17, 21, 19], azul_acero),
            ([16, 17, 19, 18], cian),
            ([18, 19, 21, 20], grafito),
        ],
        centro=(-1.5, 0.0, -0.8),
    )
    caras_ala_r = _asegurar_winding_exterior(
        verts,
        [
            ([22, 26, 24], titanio),
            ([23, 25, 27], azul_acero),
            ([22, 24, 25, 23], cian),
            ([24, 26, 27, 25], grafito),
        ],
        centro=(1.5, 0.0, -0.8),
    )

    caras_colas = [
        ([28, 29, 30], mezclar(titanio, cian, 0.25)),
        ([31, 33, 32], mezclar(titanio, cian, 0.25)),
        ([34, 35, 10, 8], cian, {'emisivo': True}),
        ([36, 37, 9, 10], cian, {'emisivo': True}),
    ]

    return verts, caras_fuselaje + caras_ala_l + caras_ala_r + caras_cabina + caras_colas


def _banda_anillo(
    centro: tuple[float, float],
    rx_ext: float,
    ry_ext: float,
    rx_int: float,
    ry_int: float,
    ang_ini: float,
    ang_fin: float,
    rotacion: float,
    pasos: int = 24,
) -> list[tuple[float, float]]:
    angulos = np.linspace(ang_ini, ang_fin, pasos)
    cr, sr = math.cos(rotacion), math.sin(rotacion)
    pts_ext = []
    pts_int = []
    for a in angulos:
        lx1, ly1 = rx_ext * math.cos(a), ry_ext * math.sin(a)
        lx0, ly0 = rx_int * math.cos(a), ry_int * math.sin(a)
        pts_ext.append((centro[0] + lx1 * cr - ly1 * sr, centro[1] + lx1 * sr + ly1 * cr))
        pts_int.append((centro[0] + lx0 * cr - ly0 * sr, centro[1] + lx0 * sr + ly0 * cr))
    return pts_ext + list(reversed(pts_int))


def _dibujar_planeta_lowpoly(
    L: Lienzo,
    centro: tuple[float, float],
    radio: float,
    *,
    col_luz: tuple[int, int, int],
    col_sombra: tuple[int, int, int],
    col_atmosfera: str,
    con_anillo: bool = True,
    semilla: int = 7,
) -> None:
    rng = np.random.default_rng(semilla)
    seg_lon, seg_lat = 18, 10
    verts: list[tuple[float, float, float]] = [(0.0, 1.0, 0.0)]
    for i in range(1, seg_lat):
        phi = math.pi * (0.5 - i / seg_lat)
        cp, sp = math.cos(phi), math.sin(phi)
        for j in range(seg_lon):
            th = 2.0 * math.pi * j / seg_lon
            r_jit = 1.0 + float(rng.uniform(-0.025, 0.025))
            verts.append((r_jit * cp * math.cos(th), r_jit * sp, r_jit * cp * math.sin(th)))
    verts.append((0.0, -1.0, 0.0))
    idx_sur = len(verts) - 1

    caras = []
    # Casquete norte
    for j in range(seg_lon):
        jn = (j + 1) % seg_lon
        col = mezclar(col_sombra, col_luz, float(rng.uniform(0.35, 0.95)))
        caras.append(([0, 1 + jn, 1 + j], col))
    # Bandas medias
    for i in range(seg_lat - 2):
        b0 = 1 + i * seg_lon
        b1 = 1 + (i + 1) * seg_lon
        for j in range(seg_lon):
            jn = (j + 1) % seg_lon
            t1 = float(rng.uniform(0.15, 1.0))
            t2 = float(rng.uniform(0.15, 1.0))
            caras.append(([b0 + j, b0 + jn, b1 + jn], mezclar(col_sombra, col_luz, t1)))
            caras.append(([b0 + j, b1 + jn, b1 + j], mezclar(col_sombra, col_luz, t2)))
    # Casquete sur
    b_ult = 1 + (seg_lat - 2) * seg_lon
    for j in range(seg_lon):
        jn = (j + 1) % seg_lon
        col = mezclar(col_sombra, col_luz, float(rng.uniform(0.15, 0.75)))
        caras.append(([idx_sur, b_ult + j, b_ult + jn], col))

    caras = _asegurar_winding_exterior(verts, caras, centro=(0.0, 0.0, 0.0))

    # Halo atmosferico detras del planeta
    brillo = Lienzo(L.ancho, L.alto)
    brillo.elipse_poli(centro[0], centro[1], radio * 1.09, radio * 1.09, hex_rgba(col_atmosfera, 145), lados=24)
    L.agregar_brillo(brillo, radio=26.0, intensidad=0.75, aditivo=True)

    # Parte trasera del anillo orbital
    if con_anillo:
        anillo_atras = _banda_anillo(
            centro, radio * 1.78, radio * 0.46, radio * 1.46, radio * 0.36,
            math.pi, 2.0 * math.pi, -0.26,
        )
        L.poli(anillo_atras, hex_rgba(col_atmosfera, 95), borde=hex_rgba(BLANCO_PURO, 65), ancho_borde=1)

    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=centro,
        escala=radio,
        yaw=0.42,
        pitch=-0.22,
        y_arriba=True,
        dir_luz=(-0.78, 0.45, 0.42),
        dir_rim=(0.75, -0.20, -0.55),
        color_rim=col_atmosfera,
        fuerza_rim=0.55,
        cuantizar_tonos=3,
        cull_back=True,
    )

    # Arco delantero del anillo orbital
    if con_anillo:
        poly_anillo = _banda_anillo(
            centro, radio * 1.78, radio * 0.46, radio * 1.46, radio * 0.36,
            0.0, math.pi, -0.26,
        )
        L.poli(poly_anillo, hex_rgba(col_atmosfera, 140), borde=hex_rgba(BLANCO_PURO, 105), ancho_borde=1)


def _dibujar_cielo(w: int, h: int, modo: str, semilla: int) -> Lienzo:
    """Genera cielo espacial degradado, nebulosa low-poly y estrellas deterministas."""
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None]
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :]

    c_osc = np.array(hex_rgb(ESPACIO_OSCURO), dtype=np.float32)
    c_noche = np.array(hex_rgb(AZUL_NOCHE), dtype=np.float32)
    if modo == 'portada':
        c_violeta = np.array((74.0, 37.0, 69.0), dtype=np.float32)
        c_naranja = np.array((217.0, 107.0, 56.0), dtype=np.float32)
        t_horiz = np.clip((xx * 0.55 + yy * 0.65 - 0.25) / 0.85, 0.0, 1.0)
        rgb = c_osc * (1.0 - t_horiz[:, :, None]) + c_noche * t_horiz[:, :, None]
        t_crep = np.clip((xx * 0.72 + yy * 0.55 - 0.55) / 0.65, 0.0, 1.0) ** 1.4
        rgb = rgb * (1.0 - t_crep[:, :, None] * 0.72) + c_violeta * (t_crep[:, :, None] * 0.45) + c_naranja * (t_crep[:, :, None] * 0.35)
    else:
        c_prof = np.array((18.0, 38.0, 62.0), dtype=np.float32)
        t_horiz = np.clip((xx * 0.75 + yy * 0.35 - 0.15) / 0.95, 0.0, 1.0)
        rgb = c_osc * (1.0 - t_horiz[:, :, None]) + c_prof * (t_horiz[:, :, None] * 0.65) + c_noche * (t_horiz[:, :, None] * 0.35)

    arr = np.zeros((h, w, 4), dtype=np.uint8)
    arr[:, :, :3] = np.clip(rgb, 0.0, 255.0).astype(np.uint8)
    arr[:, :, 3] = 255

    L = Lienzo(w, h)
    from PIL import Image, ImageDraw
    L.img = Image.fromarray(arr, 'RGBA')
    L.draw = ImageDraw.Draw(L.img)

    rng = np.random.default_rng(semilla)
    # Triangulos de nebulosa facetada tenue
    col_neb_1 = hex_rgb(CIAN_PULSO)
    col_neb_2 = hex_rgb(NARANJA_AVISO) if modo == 'portada' else hex_rgb(AZUL_ESCUDO)
    for k in range(26):
        cx = float(rng.uniform(w * 0.15, w * 0.95))
        cy = float(rng.uniform(h * 0.08, h * 0.88))
        rad = float(rng.uniform(90.0, 290.0))
        pts = [
            (cx + math.cos(a) * rad * float(rng.uniform(0.5, 1.2)), cy + math.sin(a) * rad * 0.55)
            for a in (0.0, 2.1, 4.2)
        ]
        c_n = col_neb_1 if k % 2 == 0 else col_neb_2
        L.poli(pts, (*c_n, int(rng.integers(10, 24))))

    # Estrellas deterministas
    n_estrellas = 260 if modo == 'portada' else 220
    for _ in range(n_estrellas):
        sx = float(rng.uniform(8.0, w - 8.0))
        sy = float(rng.uniform(8.0, h - 8.0))
        r = float(rng.uniform(1.0, 2.6))
        a = int(rng.integers(110, 245))
        col_e = hex_rgb(BLANCO_PURO) if rng.random() > 0.25 else hex_rgb(CIAN_PULSO)
        if r > 2.15:
            L.poli([(sx, sy - r * 2.1), (sx + r * 0.7, sy), (sx, sy + r * 2.1), (sx - r * 0.7, sy)], (*col_e, a))
            L.poli([(sx - r * 2.1, sy), (sx, sy - r * 0.7), (sx + r * 2.1, sy), (sx, sy + r * 0.7)], (*col_e, a))
        else:
            L.elipse_poli(sx, sy, r, r, (*col_e, a), lados=4)
    return L


def _dibujar_asteroide(L: Lienzo, cx: float, cy: float, escala: float, semilla: int, color_rim: str) -> None:
    rng = np.random.default_rng(semilla)
    verts = []
    # Icosaedro aproximado perturbado
    phi = (1.0 + math.sqrt(5.0)) * 0.5
    base = [
        (-1, phi, 0), (1, phi, 0), (-1, -phi, 0), (1, -phi, 0),
        (0, -1, phi), (0, 1, phi), (0, -1, -phi), (0, 1, -phi),
        (phi, 0, -1), (phi, 0, 1), (-phi, 0, -1), (-phi, 0, 1),
    ]
    for vx, vy, vz in base:
        f = float(rng.uniform(0.74, 1.18))
        verts.append((vx * f, vy * f, vz * f))
    caras_idx = [
        [0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
        [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
        [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
        [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
    ]
    col_roca = (64, 60, 68)
    caras = _asegurar_winding_exterior(verts, [(c, col_roca) for c in caras_idx])
    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=(cx, cy),
        escala=escala,
        yaw=float(rng.uniform(0.0, 3.0)),
        pitch=float(rng.uniform(-0.8, 0.8)),
        dir_luz=(-0.75, 0.45, 0.45),
        color_rim=color_rim,
        fuerza_rim=0.45,
        cull_back=True,
    )


def _dibujar_flota_enemiga(L: Lienzo) -> None:
    """Dibuja crucero gigante y escuadrilla de cazas de La Forja (rojo/grafito)."""
    obs = hex_rgb(GRAFITO_OBSIDIANA)
    obs_m = (42, 46, 56)
    rojo = hex_rgb(ROJO_AMENAZA)
    nar = hex_rgb(NARANJA_AVISO)
    brillo = Lienzo(L.ancho, L.alto)

    # Crucero nodriza de La Forja al fondo izquierda (280..760, 260..480)
    L.poli([(200, 340), (490, 250), (770, 290), (710, 345), (360, 390)], (*obs_m, 255), borde=(*obs, 255))
    L.poli([(200, 340), (360, 390), (695, 365), (610, 442), (240, 412)], (*obs, 255), borde=(18, 20, 28, 255))
    # Puentes y torre superior
    L.poli([(310, 285), (410, 224), (478, 232), (465, 295)], (*obs_m, 255))
    # Nucleo y lineas emisivas carmesi/naranja
    L.poli([(520, 315), (725, 305), (695, 336), (510, 342)], (*rojo, 255))
    L.poli([(525, 360), (675, 355), (630, 382), (510, 378)], (*nar, 240))
    L.elipse_poli(455, 342, 26, 16, (*rojo, 255), lados=8)
    brillo.poli([(520, 315), (725, 305), (695, 336), (510, 342)], (*rojo, 210))
    brillo.elipse_poli(455, 342, 30, 20, (*rojo, 220), lados=8)

    # Escuadrilla de cazas/drones rojos en formacion
    cazas_pos = [
        (820, 250, 1.05),
        (930, 315, 0.88),
        (735, 455, 1.15),
        (595, 515, 0.92),
        (885, 435, 0.72),
        (1035, 240, 0.68),
        (450, 490, 0.75),
    ]
    for cx, cy, esc in cazas_pos:
        # Estela roja hacia atras-izquierda
        estela = [(cx - 12 * esc, cy - 3 * esc), (cx - 125 * esc, cy - 28 * esc), (cx - 115 * esc, cy - 16 * esc), (cx - 12 * esc, cy + 5 * esc)]
        L.poli(estela, (*rojo, 165))
        brillo.poli(estela, (*rojo, 140))
        # Silueta caza de La Forja (alas en pinza hacia adelante)
        cuerpo = [
            (cx + 34 * esc, cy + 6 * esc),
            (cx - 10 * esc, cy - 16 * esc),
            (cx - 22 * esc, cy - 4 * esc),
            (cx - 10 * esc, cy + 16 * esc),
        ]
        ala_sup = [(cx - 4 * esc, cy - 8 * esc), (cx + 22 * esc, cy - 28 * esc), (cx - 18 * esc, cy - 20 * esc)]
        ala_inf = [(cx - 4 * esc, cy + 8 * esc), (cx + 20 * esc, cy + 26 * esc), (cx - 18 * esc, cy + 18 * esc)]
        L.poli(ala_sup, (*obs_m, 255), borde=(*rojo, 180))
        L.poli(ala_inf, (*obs, 255), borde=(*rojo, 180))
        L.poli(cuerpo, (*obs_m, 255), borde=(*nar, 200))
        L.elipse_poli(cx + 8 * esc, cy + 2 * esc, 6 * esc, 3.5 * esc, (*rojo, 255), lados=6)
        brillo.elipse_poli(cx + 8 * esc, cy + 2 * esc, 7 * esc, 4 * esc, (*rojo, 200), lados=6)

    # Rafagas laser enemigas lejanas en vuelo diagonal
    rafagas = [
        ((760, 455), (1050, 520)),
        ((940, 318), (1185, 375)),
        ((835, 254), (1065, 305)),
    ]
    for p0, p1 in rafagas:
        L.linea(p0, p1, (*nar, 220), ancho=4)
        L.linea(p0, p1, (*hex_rgb(BLANCO_PURO), 190), ancho=2)
        brillo.linea(p0, p1, (*rojo, 190), ancho=8)

    L.agregar_brillo(brillo, radio=12.0, intensidad=0.85, aditivo=True)


# ============================================================================
# Generadores finales de los 5 archivos de assets/ui/
# ============================================================================
def generar_icono() -> tuple[Lienzo, Lienzo]:
    """Genera icono.png (256x256) y prepara icono.ico."""
    S = 512
    L = Lienzo(S, S)
    glow = Lienzo(S, S)

    cian = hex_rgb(CIAN_PULSO)
    azul = hex_rgb(AZUL_ESCUDO)
    ambar = hex_rgb(AMBAR_CONTENEDOR)
    osc = hex_rgb(ESPACIO_OSCURO)

    # Insignia octogonal (mantiene transparencia por fuera)
    ext = puntos_octagono(24, 24, S - 24, S - 24, 96)
    mid = puntos_octagono(40, 40, S - 40, S - 40, 86)
    L.poli(ext, (*hex_rgb(GRAFITO_OBSIDIANA), 255), borde=(*cian, 255), ancho_borde=8)
    L.poli(mid, (*osc, 255), borde=(*azul, 200), ancho_borde=4)
    # Acento ambar en muesca inferior
    L.poli([(180, S - 42), (332, S - 42), (316, S - 26), (196, S - 26)], (*ambar, 255))
    glow.poli(ext, (*cian, 90))

    # Estela cian saliendo exactamente desde las toberas del caza
    c_icono = (272.0, 242.0)
    esc_icono = 64.0
    yaw_i, pitch_i, roll_i = 2.28, 0.36, -0.35
    tob_l = _proyectar_punto_3d((-0.24, 0.02, -2.28), centro_pantalla=c_icono, escala=esc_icono, yaw=yaw_i, pitch=pitch_i, roll=roll_i)
    tob_r = _proyectar_punto_3d((0.24, 0.02, -2.28), centro_pantalla=c_icono, escala=esc_icono, yaw=yaw_i, pitch=pitch_i, roll=roll_i)
    cola_l = _proyectar_punto_3d((-0.34, -0.04, -5.80), centro_pantalla=c_icono, escala=esc_icono, yaw=yaw_i, pitch=pitch_i, roll=roll_i)
    cola_r = _proyectar_punto_3d((0.34, -0.04, -5.80), centro_pantalla=c_icono, escala=esc_icono, yaw=yaw_i, pitch=pitch_i, roll=roll_i)
    estela_l = [tob_l, cola_l, (cola_l[0] + 18, cola_l[1] + 18), (tob_l[0] + 10, tob_l[1] + 10)]
    estela_r = [tob_r, cola_r, (cola_r[0] + 18, cola_r[1] + 18), (tob_r[0] + 10, tob_r[1] + 10)]
    L.poli(estela_l, (*cian, 235))
    L.poli(estela_r, (*azul, 220))
    glow.poli(estela_l, (*cian, 220))
    glow.poli(estela_r, (*cian, 180))

    # Silueta iconica y bold del caza low-poly en primer plano
    verts, caras = _malla_caza_vz01(escala_cabina_brillo=True)
    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=c_icono,
        escala=esc_icono,
        yaw=yaw_i,
        pitch=pitch_i,
        roll=roll_i,
        y_arriba=True,
        dir_luz=(-0.70, 0.55, 0.45),
        color_rim=CIAN_PULSO,
        fuerza_rim=0.65,
        cuantizar_tonos=2,
        cull_back=False,
    )

    L.agregar_brillo(glow, radio=14.0, intensidad=0.85, aditivo=True)
    return L.redimensionar(256, 256), L


def generar_portada(logo_1600: Lienzo) -> Lienzo:
    """Genera portada.png (1920x1080) con caza, flota roja, planeta y cielo dramatico."""
    W, H = 1920, 1080
    L = _dibujar_cielo(W, H, modo='portada', semilla=42)

    # Planeta low-poly en cuadrante inferior derecho
    _dibujar_planeta_lowpoly(
        L,
        centro=(1515.0, 765.0),
        radio=320.0,
        col_luz=hex_rgb(AMBAR_CONTENEDOR),
        col_sombra=(42, 34, 64),
        col_atmosfera=NARANJA_AVISO,
        con_anillo=True,
        semilla=19,
    )

    # Flota enemiga roja al fondo
    _dibujar_flota_enemiga(L)

    # Parametros del caza VZ-01 Albatros en primer plano (apuntando hacia la flota)
    c_caza = (1220.0, 615.0)
    esc_caza = 166.0
    fov_caza = 1350.0
    yaw_c, pitch_c, roll_c = -0.88, -0.24, 0.34

    # Estela cian calculada desde las toberas reales hacia atras-derecha
    brillo_caza = Lienzo(W, H)
    t_l0 = _proyectar_punto_3d((-0.26, 0.02, -2.28), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    t_r0 = _proyectar_punto_3d((0.26, 0.02, -2.28), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    t_l1 = _proyectar_punto_3d((-0.42, 0.05, -7.20), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    t_r1 = _proyectar_punto_3d((0.42, 0.05, -7.20), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    t_l_med = _proyectar_punto_3d((-0.30, 0.03, -4.30), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    t_r_med = _proyectar_punto_3d((0.30, 0.03, -4.30), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)

    estela_1 = [(t_l0[0], t_l0[1] - 12), (t_l1[0], t_l1[1] - 32), (t_l1[0], t_l1[1] + 24), (t_l0[0], t_l0[1] + 14)]
    estela_2 = [(t_r0[0], t_r0[1] - 12), (t_r1[0], t_r1[1] - 28), (t_r1[0], t_r1[1] + 28), (t_r0[0], t_r0[1] + 14)]
    L.poli(estela_1, hex_rgba(CIAN_PULSO, 185))
    L.poli(estela_2, hex_rgba(AZUL_ESCUDO, 175))
    brillo_caza.poli(estela_1, hex_rgba(CIAN_PULSO, 220))
    brillo_caza.poli(estela_2, hex_rgba(CIAN_PULSO, 195))

    nucleo_1 = [(t_l0[0], t_l0[1] - 5), (t_l_med[0], t_l_med[1] - 10), (t_l_med[0], t_l_med[1] + 10), (t_l0[0], t_l0[1] + 6)]
    nucleo_2 = [(t_r0[0], t_r0[1] - 5), (t_r_med[0], t_r_med[1] - 10), (t_r_med[0], t_r_med[1] + 10), (t_r0[0], t_r0[1] + 6)]
    L.poli(nucleo_1, hex_rgba(BLANCO_HALO, 235))
    L.poli(nucleo_2, hex_rgba(BLANCO_HALO, 235))
    brillo_caza.poli(nucleo_1, hex_rgba(BLANCO_PURO, 220))
    brillo_caza.poli(nucleo_2, hex_rgba(BLANCO_PURO, 220))
    L.agregar_brillo(brillo_caza, radio=24.0, intensidad=0.9, aditivo=True)

    # Caza VZ-01 Albatros en primer plano
    verts, caras = _malla_caza_vz01(escala_cabina_brillo=True)
    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=c_caza,
        escala=esc_caza,
        fov_px=fov_caza,
        yaw=yaw_c,
        pitch=pitch_c,
        roll=roll_c,
        traslacion=(0.0, 0.0, 0.0),
        y_arriba=True,
        dir_luz=(0.72, 0.45, 0.52),
        dir_rim=(-0.78, 0.25, -0.55),
        color_rim=CIAN_PULSO,
        fuerza_rim=0.72,
        cuantizar_tonos=3,
        cull_back=False,
    )

    # Rayo laser cian disparado desde los canones alares hacia la flota
    brillo_laser = Lienzo(W, H)
    b_l = _proyectar_punto_3d((-1.15, 0.04, 0.65), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    d_l = _proyectar_punto_3d((-1.15, 0.04, 5.20), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    b_r = _proyectar_punto_3d((1.15, 0.04, 0.65), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    d_r = _proyectar_punto_3d((1.15, 0.04, 5.20), centro_pantalla=c_caza, escala=esc_caza, yaw=yaw_c, pitch=pitch_c, roll=roll_c, fov_px=fov_caza)
    for (p0, p1) in [(b_l, d_l), (b_r, d_r)]:
        L.linea(p0, p1, hex_rgba(CIAN_PULSO, 230), ancho=5)
        L.linea(p0, p1, hex_rgba(BLANCO_PURO, 240), ancho=2)
        brillo_laser.linea(p0, p1, hex_rgba(CIAN_PULSO, 210), ancho=12)
    L.agregar_brillo(brillo_laser, radio=10.0, intensidad=0.85, aditivo=True)

    # Asteroides oscuros en esquinas inferiores para encuadre
    _dibujar_asteroide(L, 145.0, 965.0, 92.0, semilla=71, color_rim=CIAN_PULSO)
    _dibujar_asteroide(L, 1810.0, 990.0, 105.0, semilla=72, color_rim=NARANJA_AVISO)

    # Logo compuesto en esquina superior izquierda despejada
    logo_mini = logo_1600.redimensionar(720, 180)
    L.componer(logo_mini, (54, 42))
    return L


def generar_fondo_menu() -> Lienzo:
    """Genera fondo_menu.png (1920x1080) orbital limpio, SIN texto."""
    W, H = 1920, 1080
    L = _dibujar_cielo(W, H, modo='menu', semilla=88)

    # Planeta azul-cian sobrio a la derecha
    _dibujar_planeta_lowpoly(
        L,
        centro=(1440.0, 620.0),
        radio=360.0,
        col_luz=(56, 132, 198),
        col_sombra=(16, 28, 48),
        col_atmosfera=CIAN_PULSO,
        con_anillo=True,
        semilla=31,
    )

    # Estacion orbital anular (Aether-1) en orbita alta. v1.3 M: antes era un rectangulo, un anillo plano y dos bloques
    # amarillos; ahora es un toro segmentado con sombreado y ventanas, radios, eje central con modulos, paneles solares
    # con celdas y luces de navegacion (todo 2D, sin coste en el juego).
    _dibujar_estacion(L, 1080.0, 330.0)

    # Asteroides discretos a la derecha
    _dibujar_asteroide(L, 1740.0, 210.0, 52.0, semilla=91, color_rim=CIAN_PULSO)
    _dibujar_asteroide(L, 1795.0, 930.0, 74.0, semilla=92, color_rim=AZUL_ESCUDO)

    # Oscurecer suavemente el tercio izquierdo para legibilidad de los botones del menu
    arr = np.asarray(L.img, dtype=np.float32).copy()
    x_norm = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :, None]
    sombra_izq = np.clip(0.58 + 0.42 * (x_norm / 0.48), 0.58, 1.0)
    arr[:, :, :3] = np.clip(arr[:, :, :3] * sombra_izq, 0.0, 255.0)
    from PIL import Image, ImageDraw
    L.img = Image.fromarray(arr.astype(np.uint8), 'RGBA')
    L.draw = ImageDraw.Draw(L.img)
    return L


def _segmento_toro(cx, cy, rx_e, ry_e, rx_i, ry_i, a0, a1, rot):
    """Cuadrilatero de la banda del anillo entre los angulos a0 y a1 (elipses exterior e interior, giradas rot)."""
    cr, sr = math.cos(rot), math.sin(rot)

    def p(rx, ry, a):
        lx, ly = rx * math.cos(a), ry * math.sin(a)
        return (cx + lx * cr - ly * sr, cy + lx * sr + ly * cr)

    return [p(rx_e, ry_e, a0), p(rx_e, ry_e, a1), p(rx_i, ry_i, a1), p(rx_i, ry_i, a0)]


def _punto_elipse(cx, cy, rx, ry, a, rot):
    cr, sr = math.cos(rot), math.sin(rot)
    lx, ly = rx * math.cos(a), ry * math.sin(a)
    return (cx + lx * cr - ly * sr, cy + lx * sr + ly * cr)


def _dibujar_estacion(L: Lienzo, sx: float, sy: float) -> None:
    """Estacion anular low-poly con volumen: toro segmentado (mitad de atras mas oscura), radios, eje con modulos,
    paneles solares con celdas, ventanas y luces de navegacion con halo."""
    brillo = Lienzo(L.ancho, L.alto)
    rot = -0.16
    acero = (70, 96, 128)
    titanio = hex_rgb(BLANCO_TITANIO)
    cian = hex_rgb(CIAN_PULSO)
    ambar = hex_rgb(AMBAR_CONTENEDOR)
    rx_e, ry_e, rx_i, ry_i = 236.0, 74.0, 200.0, 56.0
    # Tubo del toro: banda exterior (pared) y una tira superior (techo) un poco desplazada hacia arriba.
    alto_tubo = 16.0
    n = 40
    luz = -2.3  # la luz viene de arriba a la izquierda

    def tono(a, base, fuerza):
        f = 0.68 + fuerza * max(0.0, math.cos(a - luz))
        return escalar_color(base, f)

    def mitad(desde, hasta, atras):
        for k in range(n):
            a0 = desde + (hasta - desde) * k / n
            a1 = desde + (hasta - desde) * (k + 1) / n
            base = escalar_color(acero, 0.62 if atras else 1.0)
            # Pared exterior del tubo (cara que mira hacia fuera) y techo.
            pared = _segmento_toro(sx, sy + alto_tubo * 0.5, rx_e, ry_e, rx_e, ry_e, a0, a1, rot)
            pared = [pared[0], pared[1], (pared[1][0], pared[1][1] - alto_tubo), (pared[0][0], pared[0][1] - alto_tubo)]
            techo = _segmento_toro(sx, sy - alto_tubo * 0.5, rx_e, ry_e, rx_i, ry_i, a0, a1, rot)
            col_pared = tono((a0 + a1) * 0.5, base, 0.35)
            col_techo = tono((a0 + a1) * 0.5, escalar_color(base, 1.25), 0.55)
            # Juntas cada 5 segmentos: un modulo mas claro.
            if k % 5 == 0:
                col_techo = mezclar(col_techo, titanio, 0.25)
            L.poli(pared, (*col_pared, 255), borde=(*escalar_color(col_pared, 0.7), 255))
            L.poli(techo, (*col_techo, 255), borde=(*escalar_color(col_techo, 0.75), 255))
            # Ventanas en la pared (solo la mitad de delante, que se ve).
            if not atras and k % 2 == 1:
                c = ((pared[0][0] + pared[1][0]) * 0.5, (pared[0][1] + pared[1][1]) * 0.5 - alto_tubo * 0.5)
                col_v = ambar if k % 6 == 1 else cian
                L.elipse_poli(c[0], c[1], 2.2, 1.6, (*col_v, 235), lados=6)
                brillo.elipse_poli(c[0], c[1], 3.5, 2.6, (*col_v, 200), lados=6)

    # 1. Mitad de atras del anillo (arriba en pantalla).
    mitad(math.pi, 2.0 * math.pi, True)
    # 2. Radios de atras.
    for a in (1.25 * math.pi, 1.75 * math.pi):
        extremo = _punto_elipse(sx, sy - alto_tubo * 0.5, rx_i, ry_i, a, rot)
        L.linea((sx, sy), extremo, (*escalar_color(acero, 0.7), 255), ancho=5)
        L.linea((sx, sy - 1), extremo, (*escalar_color(acero, 1.1), 200), ancho=2)
    # 3. Paneles solares en una celosia sobre el eje.
    yp = sy - 112.0
    L.linea((sx - 196, yp), (sx + 196, yp), (*escalar_color(acero, 1.2), 255), ancho=4)
    for lado in (-1, 1):
        for j in range(2):
            x0 = sx + lado * (34 + j * 82)
            x1 = x0 + lado * 74
            panel = [(x0, yp - 20), (x1, yp - 26), (x1, yp + 16), (x0, yp + 22)]
            L.poli(panel, (16, 38, 70, 255), borde=(*escalar_color(acero, 1.3), 255), ancho_borde=2)
            # Celdas y brillo especular en diagonal.
            for c in range(1, 4):
                t = c / 4.0
                xa = x0 + (x1 - x0) * t
                L.linea((xa, yp - 20 - 6 * t), (xa, yp + 22 - 6 * t), (70, 130, 190, 150), ancho=1)
            L.linea((x0, yp + 1), (x1, yp - 5), (70, 130, 190, 150), ancho=1)
            L.poli([(x0 + (x1 - x0) * 0.15, yp - 19), (x0 + (x1 - x0) * 0.35, yp - 21), (x0 + (x1 - x0) * 0.2, yp + 20),
                    (x0 + (x1 - x0) * 0.02, yp + 21)], (150, 200, 240, 40))
    # 4. Eje central: huso con modulos, sombreado en dos mitades, anillo de atraque y antenas.
    alto = 132.0
    izq = [(sx - 10, sy - alto), (sx, sy - alto - 8), (sx, sy + alto + 8), (sx - 10, sy + alto)]
    for (y0, y1, ancho) in ((-alto, -40, 16), (-40, 40, 30), (40, alto, 18)):
        L.poli([(sx - ancho, sy + y0), (sx, sy + y0 - 4), (sx, sy + y1 + 4), (sx - ancho, sy + y1)], (*escalar_color(acero, 1.35), 255),
               borde=(*escalar_color(acero, 0.8), 255))
        L.poli([(sx, sy + y0 - 4), (sx + ancho, sy + y0), (sx + ancho, sy + y1), (sx, sy + y1 + 4)], (*escalar_color(acero, 0.7), 255),
               borde=(*escalar_color(acero, 0.5), 255))
    del izq
    L.elipse_poli(sx, sy - 40, 38, 10, (*escalar_color(acero, 1.1), 255), lados=14, borde=(*titanio, 160))
    L.linea((sx, sy - alto - 8), (sx, sy - alto - 46), (*titanio, 200), ancho=2)
    L.linea((sx, sy + alto + 8), (sx, sy + alto + 30), (*titanio, 160), ancho=2)
    # Nucleo luminoso del eje.
    L.elipse_poli(sx, sy, 11.0, 11.0, (*cian, 255), lados=10)
    brillo.elipse_poli(sx, sy, 20.0, 20.0, (*cian, 230), lados=10)
    # 5. Radios de delante.
    for a in (0.25 * math.pi, 0.75 * math.pi):
        extremo = _punto_elipse(sx, sy - alto_tubo * 0.5, rx_i, ry_i, a, rot)
        L.linea((sx, sy), extremo, (*escalar_color(acero, 0.85), 255), ancho=6)
        L.linea((sx, sy - 2), extremo, (*escalar_color(acero, 1.35), 220), ancho=2)
    # 6. Mitad de delante del anillo.
    mitad(0.0, math.pi, False)
    # 7. Luces de navegacion: roja y verde en los extremos de la celosia, blanca en la antena.
    for (x, y, col) in ((sx - 196, yp, (255, 70, 60)), (sx + 196, yp, (80, 255, 140)), (sx, sy - alto - 46, (255, 255, 255))):
        L.elipse_poli(x, y, 3.0, 3.0, (*col, 255), lados=8)
        brillo.elipse_poli(x, y, 7.0, 7.0, (*col, 230), lados=8)
    L.agregar_brillo(brillo, radio=7.0, intensidad=1.1, aditivo=True)


def generar_todos() -> list[Path]:
    DIR_UI.mkdir(parents=True, exist_ok=True)
    generados: list[Path] = []

    icono_256, _ = generar_icono()
    ruta_icono_png = DIR_UI / 'icono.png'
    icono_256.guardar(ruta_icono_png)
    generados.append(ruta_icono_png)

    ruta_icono_ico = DIR_UI / 'icono.ico'
    icono_256.img.save(ruta_icono_ico, format='ICO', sizes=TAMANOS_ICO)
    generados.append(ruta_icono_ico)

    logo = renderizar_logo(1600, 400)
    ruta_logo = DIR_UI / 'logo.png'
    logo.guardar(ruta_logo)
    generados.append(ruta_logo)

    portada = generar_portada(logo)
    ruta_portada = DIR_UI / 'portada.png'
    portada.guardar(ruta_portada)
    generados.append(ruta_portada)

    fondo = generar_fondo_menu()
    ruta_fondo = DIR_UI / 'fondo_menu.png'
    fondo.guardar(ruta_fondo)
    generados.append(ruta_fondo)

    return generados


def main() -> None:
    configurar_stdout()
    rutas = generar_todos()
    print(f'UI generada ({len(rutas)} archivos en {DIR_UI}):')
    for ruta in rutas:
        print(f'  - {ruta.name}')


if __name__ == '__main__':
    main()

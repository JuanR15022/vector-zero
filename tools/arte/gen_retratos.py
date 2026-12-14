"""Genera los retratos de radio (256x256, RGBA, low-poly facetado) para VECTOR ZERO.

Fase 11: 6 personajes x 3 expresiones (normal, alerta, herido) x 2 (reposo, habla) = 36 archivos.
  <id>.png / <id>_habla.png                 normal
  <id>_alerta.png / <id>_alerta_habla.png    alerta (cejas tensas, luz de emergencia roja, distintivo de aviso)
  <id>_herido.png / <id>_herido_habla.png    herido (gesto de dolor, desaturado, rasguños, cristal roto, señal con fallos)
Todos pasan por un pase de iluminación y legibilidad (luz principal, viñeta, contorno de silueta, contraste local)
para que se lean bien a 96 px de alto.

Uso: py -3.13 tools/arte/gen_retratos.py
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
    DIR_RETRATOS,
    ESPACIO_OSCURO,
    GRAFITO_OBSIDIANA,
    NARANJA_AVISO,
    ROJO_AMENAZA,
    VERDE_VITAL,
    Lienzo,
    configurar_stdout,
    escalar_color,
    hex_rgb,
    hex_rgba,
    mezclar,
    proyectar_y_dibujar_malla,
    rotar_punto,
)
from comun import aplicar_marco_radio as _marco_radio_base  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

TAM_TRABAJO = 512
TAM_FINAL = 256
YAW_BASE = -0.09
PITCH_BASE = 0.03
EXPRESIONES = ('normal', 'alerta', 'herido')

# Expresión y personaje que se están generando (los constructores de cada personaje no cambian de firma).
_EXPR = 'normal'
_PERSONAJE = ''

# Desplazamientos de rasgos por expresión (y crece hacia abajo): alerta = cejas fruncidas; herido = cejas de dolor
# (interior arriba) y comisuras caídas.
_AJUSTES_EXPR = {
    'normal': {'ceja_in': 0.0, 'ceja_out': 0.0, 'boca': 0.0},
    'alerta': {'ceja_in': 7.0, 'ceja_out': -4.0, 'boca': 2.5},
    'herido': {'ceja_in': -7.0, 'ceja_out': 5.0, 'boca': 7.0},
}


def _proy_punto(p: tuple[float, float, float], yaw: float = YAW_BASE, pitch: float = PITCH_BASE) -> tuple[float, float]:
    vr = rotar_punto(p, yaw=yaw, pitch=pitch, roll=0.0)
    return (256.0 + vr[0], 256.0 + vr[1])


def _fondo_interior(color_acento: str, semilla: int) -> Lienzo:
    """Fondo espacial oscuro con facetas geometricas sutiles y halo detras del busto."""
    L = Lienzo(TAM_TRABAJO, TAM_TRABAJO, fondo=hex_rgba(ESPACIO_OSCURO, 255))
    rng = np.random.default_rng(semilla)
    col_a = hex_rgb(color_acento)
    base_osc = hex_rgb(ESPACIO_OSCURO)
    base_med = hex_rgb(AZUL_NOCHE)

    # Malla irregular de triangulos tenues en el fondo
    cols, filas = 6, 6
    grid = []
    for fy in range(filas + 1):
        fila = []
        for fx in range(cols + 1):
            px = fx * (TAM_TRABAJO / cols)
            py = fy * (TAM_TRABAJO / filas)
            if 0 < fx < cols:
                px += float(rng.uniform(-22.0, 22.0))
            if 0 < fy < filas:
                py += float(rng.uniform(-22.0, 22.0))
            fila.append((px, py))
        grid.append(fila)

    for fy in range(filas):
        for fx in range(cols):
            p00 = grid[fy][fx]
            p10 = grid[fy][fx + 1]
            p01 = grid[fy + 1][fx]
            p11 = grid[fy + 1][fx + 1]
            t1 = float(rng.uniform(0.0, 0.75))
            t2 = float(rng.uniform(0.0, 0.75))
            c1 = mezclar(base_osc, base_med, t1)
            c2 = mezclar(base_osc, base_med, t2)
            dist_c = math.hypot((p00[0] + p11[0]) * 0.5 - 256.0, (p00[1] + p11[1]) * 0.5 - 235.0)
            if dist_c < 185.0:
                c1 = mezclar(c1, col_a, 0.14 * (1.0 - dist_c / 185.0))
                c2 = mezclar(c2, col_a, 0.14 * (1.0 - dist_c / 185.0))
            L.poli([p00, p10, p11], (*c1, 255), borde=(*escalar_color(c1, 0.9), 255))
            L.poli([p00, p11, p01], (*c2, 255), borde=(*escalar_color(c2, 0.9), 255))

    # Halo poligonal suave centrado detras de la cabeza
    halo = Lienzo(TAM_TRABAJO, TAM_TRABAJO)
    halo.elipse_poli(256.0, 222.0, 138.0, 148.0, (*col_a, 62), lados=10)
    halo.elipse_poli(256.0, 222.0, 82.0, 92.0, (*col_a, 78), lados=8)
    L.agregar_brillo(halo, radio=28.0, intensidad=0.65, aditivo=True)
    return L


def _dibujar_busto_base(
    L: Lienzo,
    *,
    piel_rgb: tuple[int, int, int],
    traje_rgb: tuple[int, int, int],
    traje_sec_rgb: tuple[int, int, int],
    acento_rgb: tuple[int, int, int],
    color_rim: str,
    habla: bool,
    ceja_in_dy: float = 0.0,
    ceja_out_dy: float = 0.0,
    boca_esq_dy: float = 0.0,
    ancho_mandibula: float = 1.0,
    color_labio_rgb: tuple[int, int, int] | None = None,
    yaw: float = YAW_BASE,
    pitch: float = PITCH_BASE,
) -> dict[str, tuple[float, float]]:
    """Construye cabeza, cuello y hombros en low-poly 2.5D con proporciones anatomicas."""
    aj = _AJUSTES_EXPR[_EXPR]
    ceja_in_dy += aj['ceja_in']
    ceja_out_dy += aj['ceja_out']
    boca_esq_dy += aj['boca']
    boca_ap = 14.0 if habla else 0.0
    wm = ancho_mandibula
    labio_col = color_labio_rgb or escalar_color(mezclar(piel_rgb, (165, 78, 76), 0.35), 0.92)
    cuello_col = escalar_color(piel_rgb, 0.88)

    verts: list[tuple[float, float, float]] = []
    idx: dict[str, int] = {}

    def add(nombre: str, x: float, y: float, z: float) -> int:
        i = len(verts)
        verts.append((x, y, z))
        idx[nombre] = i
        return i

    def add_par(nombre: str, x: float, y: float, z: float) -> tuple[int, int]:
        return (add(f'{nombre}_L', -x, y, z), add(f'{nombre}_R', x, y, z))

    # Linea media (x = 0)
    add('c_tope', 0.0, -172.0, 18.0)
    add('c_frente', 0.0, -124.0, 52.0)
    add('c_entrecejo', 0.0, -72.0, 64.0)
    add('c_puente', 0.0, -44.0, 63.0)
    add('c_punta', 0.0, 8.0, 88.0)
    add('c_base_nariz', 0.0, 19.0, 67.0)
    add('c_labio_sup', 0.0, 36.0, 66.0)
    add('c_boca_sup', 0.0, 42.0, 62.0)
    add('c_boca_inf', 0.0, 45.0 + boca_ap, 61.0)
    add('c_labio_inf', 0.0, 52.0 + boca_ap, 62.0)
    add('c_surco', 0.0, 63.0 + boca_ap * 0.7, 56.0)
    add('c_menton', 0.0, 82.0 + boca_ap * 0.45, 55.0)
    add('c_cuello_top', 0.0, 96.0, 27.0)
    add('c_clav_c', 0.0, 152.0, 30.0)
    add('c_pecho_c', 0.0, 256.0, 38.0)

    # Pares simetricos
    add_par('frente_m', 36.0, -158.0, 24.0)
    add_par('sien_sup', 66.0, -120.0, 14.0)
    add_par('ceja_in', 18.0, -68.0 + ceja_in_dy, 62.0)
    add_par('ceja_mid', 44.0, -73.0 + (ceja_in_dy + ceja_out_dy) * 0.4, 54.0)
    add_par('ceja_out', 68.0, -62.0 + ceja_out_dy, 35.0)
    add_par('ojo_in', 17.0, -46.0, 55.0)
    add_par('ojo_out', 54.0, -46.0, 44.0)
    add_par('pomulo', 61.0, -15.0, 46.0)
    add_par('sien_inf', 74.0, -16.0, 10.0)
    add_par('ala_nariz', 16.0, 15.0, 63.0)
    add_par('mejilla', 46.0, 17.0, 47.0)
    add_par('mand_up', 66.0 * wm, 24.0, 14.0)
    add_par('boca_esq', 23.0, 44.0 + boca_esq_dy + boca_ap * 0.25, 54.0)
    add_par('mandibula', 50.0 * wm, 57.0 + boca_ap * 0.2, 26.0)
    add_par('menton_lat', 22.0 * wm, 78.0 + boca_ap * 0.38, 46.0)
    add_par('cuello_top', 35.0, 88.0, 14.0)
    add_par('cuello_bot', 39.0, 144.0, 16.0)
    add_par('clavicula', 74.0, 154.0, 20.0)
    add_par('hombro', 158.0, 178.0, 2.0)
    add_par('torax_bajo', 170.0, 258.0, 14.0)
    add_par('pecho_in', 50.0, 258.0, 34.0)

    caras: list[tuple] = []

    def tri(a: str, b: str, c: str, col, **opts) -> None:
        caras.append(([idx[a], idx[b], idx[c]], col, opts))

    def tri_sim(a: str, b: str, c: str, col, **opts) -> None:
        # Sustituye prefijo o sufijo simetrico para ambos lados
        for suf in ('_L', '_R'):
            na = a if a.startswith('c_') else a + suf
            nb = b if b.startswith('c_') else b + suf
            nc = c if c.startswith('c_') else c + suf
            tri(na, nb, nc, col, **opts)

    # Torso y hombros (traje)
    tri_sim('c_clav_c', 'cuello_bot', 'clavicula', traje_sec_rgb)
    tri_sim('c_clav_c', 'clavicula', 'pecho_in', traje_rgb)
    tri_sim('c_clav_c', 'pecho_in', 'c_pecho_c', traje_sec_rgb)
    tri_sim('clavicula', 'hombro', 'torax_bajo', traje_rgb)
    tri_sim('clavicula', 'torax_bajo', 'pecho_in', traje_sec_rgb)
    # Franja acento en clavicula / hombro
    tri_sim('cuello_bot', 'hombro', 'clavicula', acento_rgb, fuerza_rim=0.25)

    # Cuello
    tri_sim('c_cuello_top', 'cuello_top', 'cuello_bot', cuello_col)
    tri_sim('c_cuello_top', 'cuello_bot', 'c_clav_c', cuello_col)
    tri_sim('c_menton', 'menton_lat', 'cuello_top', escalar_color(cuello_col, 0.80))
    tri_sim('c_menton', 'cuello_top', 'c_cuello_top', escalar_color(cuello_col, 0.78))

    # Frente y sienes
    tri_sim('c_tope', 'frente_m', 'c_frente', piel_rgb)
    tri_sim('frente_m', 'sien_sup', 'ceja_mid', piel_rgb)
    tri_sim('frente_m', 'ceja_mid', 'c_frente', piel_rgb)
    tri_sim('c_frente', 'ceja_mid', 'ceja_in', piel_rgb)
    tri_sim('c_frente', 'ceja_in', 'c_entrecejo', piel_rgb)
    tri_sim('sien_sup', 'ceja_out', 'ceja_mid', piel_rgb)
    tri_sim('ceja_out', 'sien_inf', 'pomulo', piel_rgb)

    # Zona ojos y pomulos
    tri_sim('c_entrecejo', 'ceja_in', 'ojo_in', piel_rgb)
    tri_sim('c_entrecejo', 'ojo_in', 'c_puente', piel_rgb)
    tri_sim('ceja_in', 'ceja_mid', 'ojo_out', piel_rgb)
    tri_sim('ceja_in', 'ojo_out', 'ojo_in', escalar_color(piel_rgb, 0.88))
    tri_sim('ceja_mid', 'ceja_out', 'ojo_out', piel_rgb)
    tri_sim('ceja_out', 'pomulo', 'ojo_out', piel_rgb)
    tri_sim('ojo_in', 'ojo_out', 'pomulo', piel_rgb)
    tri_sim('ojo_in', 'pomulo', 'mejilla', piel_rgb)

    # Nariz
    tri_sim('c_puente', 'ojo_in', 'ala_nariz', piel_rgb)
    tri_sim('c_puente', 'ala_nariz', 'c_punta', piel_rgb)
    tri_sim('c_punta', 'ala_nariz', 'c_base_nariz', escalar_color(piel_rgb, 0.90))
    tri_sim('ojo_in', 'mejilla', 'ala_nariz', piel_rgb)

    # Mejillas y mandibula
    tri_sim('pomulo', 'sien_inf', 'mand_up', piel_rgb)
    tri_sim('pomulo', 'mand_up', 'mejilla', piel_rgb)
    tri_sim('ala_nariz', 'mejilla', 'boca_esq', piel_rgb)
    tri_sim('mejilla', 'mand_up', 'mandibula', piel_rgb)
    tri_sim('mejilla', 'mandibula', 'boca_esq', piel_rgb)

    # Boca y menton
    tri_sim('c_base_nariz', 'ala_nariz', 'c_labio_sup', piel_rgb)
    tri_sim('ala_nariz', 'boca_esq', 'c_labio_sup', piel_rgb)
    tri_sim('c_labio_sup', 'boca_esq', 'c_boca_sup', labio_col)
    if habla:
        boca_int = (28, 14, 22)
        dientes = (232, 238, 244)
        tri_sim('c_boca_sup', 'boca_esq', 'c_boca_inf', boca_int, emisivo=False)
        # Dientes superiores facetados en el tercio alto de la apertura
        verts.append((0.0, 47.0, 62.5))
        idx['c_dientes'] = len(verts) - 1
        verts.append((-15.0, 46.0, 58.0))
        idx['dientes_L'] = len(verts) - 1
        verts.append((15.0, 46.0, 58.0))
        idx['dientes_R'] = len(verts) - 1
        tri('c_boca_sup', 'dientes_L', 'c_dientes', dientes, emisivo=True)
        tri('c_boca_sup', 'c_dientes', 'dientes_R', dientes, emisivo=True)
    else:
        tri_sim('c_boca_sup', 'boca_esq', 'c_boca_inf', escalar_color(labio_col, 0.62))

    tri_sim('c_boca_inf', 'boca_esq', 'c_labio_inf', labio_col)
    tri_sim('c_labio_inf', 'boca_esq', 'menton_lat', piel_rgb)
    tri_sim('c_labio_inf', 'menton_lat', 'c_surco', piel_rgb)
    tri_sim('c_surco', 'menton_lat', 'c_menton', piel_rgb)
    tri_sim('boca_esq', 'mandibula', 'menton_lat', piel_rgb)
    tri_sim('mand_up', 'cuello_top', 'mandibula', escalar_color(piel_rgb, 0.85))
    tri_sim('mandibula', 'cuello_top', 'menton_lat', escalar_color(piel_rgb, 0.86))

    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=(256.0, 256.0),
        escala=1.0,
        yaw=yaw,
        pitch=pitch,
        roll=0.0,
        y_arriba=False,
        dir_luz=(-0.72, -0.35, 0.58),
        dir_rim=(0.86, -0.15, -0.48),
        color_rim=color_rim,
        fuerza_rim=0.42,
        cuantizar_tonos=3,
        orientar_al_frente=True,
        cull_back=False,
    )

    return {
        'ojo_L': _proy_punto((-35.0, -46.0, 53.0), yaw, pitch),
        'ojo_R': _proy_punto((35.0, -46.0, 53.0), yaw, pitch),
        'ceja_in_L': _proy_punto((-18.0, -68.0 + ceja_in_dy, 62.0), yaw, pitch),
        'ceja_out_L': _proy_punto((-60.0, -64.0 + ceja_out_dy, 42.0), yaw, pitch),
        'ceja_in_R': _proy_punto((18.0, -68.0 + ceja_in_dy, 62.0), yaw, pitch),
        'ceja_out_R': _proy_punto((60.0, -64.0 + ceja_out_dy, 42.0), yaw, pitch),
        'nariz_punta': _proy_punto((0.0, 8.0, 88.0), yaw, pitch),
        'boca_c': _proy_punto((0.0, 44.0, 62.0), yaw, pitch),
        'boca_L': _proy_punto((-23.0, 44.0 + boca_esq_dy, 54.0), yaw, pitch),
        'boca_R': _proy_punto((23.0, 44.0 + boca_esq_dy, 54.0), yaw, pitch),
    }


def _dibujar_ojos_humanos(
    L: Lienzo,
    anclas: dict[str, tuple[float, float]],
    *,
    iris_rgb: tuple[int, int, int],
    ceja_rgb: tuple[int, int, int],
    ceja_gruesa: float = 5.0,
    expresion: str = 'firme',
) -> None:
    """Dibuja ojos geometricos expresivos a media altura de la cabeza."""
    for lado in ('L', 'R'):
        ox, oy = anclas[f'ojo_{lado}']
        dx = 14.0 if lado == 'R' else 13.5
        dy_sup = -5.5 if expresion != 'dura' else -4.2
        dy_inf = 5.0
        if _EXPR == 'alerta':
            dy_sup -= 1.8  # ojos muy abiertos
        elif _EXPR == 'herido' and lado == 'R':
            dy_sup += 3.2  # un ojo entrecerrado por el dolor
            dy_inf -= 1.5
        # Esclerotica facetada
        esclera = [
            (ox - dx, oy + 0.5),
            (ox - dx * 0.4, oy + dy_sup),
            (ox + dx * 0.45, oy + dy_sup),
            (ox + dx, oy + 0.5),
            (ox + dx * 0.4, oy + dy_inf),
            (ox - dx * 0.45, oy + dy_inf),
        ]
        L.poli(esclera, hex_rgba(BLANCO_PURO, 255), borde=(32, 38, 52, 255))
        # Iris hexagonal + pupila + destello
        L.elipse_poli(ox, oy + 0.2, 6.2, 5.2, (*iris_rgb, 255), lados=6)
        L.elipse_poli(ox, oy + 0.2, 2.8, 2.8, (18, 22, 32, 255), lados=6)
        L.poli([(ox - 2.5, oy - 2.5), (ox - 0.5, oy - 2.5), (ox - 1.5, oy - 0.5)], (255, 255, 255, 240))
        # Parpado superior marcado
        L.polilinea(
            [(ox - dx, oy + 0.5), (ox - dx * 0.4, oy + dy_sup - 0.5), (ox + dx * 0.45, oy + dy_sup - 0.5), (ox + dx, oy + 0.5)],
            (22, 26, 36, 255),
            ancho=3,
        )
        # Ceja geometrica
        cx0, cy0 = anclas[f'ceja_in_{lado}']
        cx1, cy1 = anclas[f'ceja_out_{lado}']
        cxm = (cx0 + cx1) * 0.5
        cym = (cy0 + cy1) * 0.5 - (3.0 if expresion == 'calida' else 1.0)
        L.polilinea([(cx0, cy0), (cxm, cym), (cx1, cy1)], (*ceja_rgb, 255), ancho=int(ceja_gruesa))


def _retrato_mateo(habla: bool) -> Lienzo:
    L = _fondo_interior(CIAN_PULSO, semilla=101)
    anclas = _dibujar_busto_base(
        L,
        piel_rgb=(218, 174, 144),
        traje_rgb=hex_rgb(BLANCO_TITANIO),
        traje_sec_rgb=(44, 62, 86),
        acento_rgb=hex_rgb(CIAN_PULSO),
        color_rim=CIAN_PULSO,
        habla=habla,
        ceja_in_dy=2.0,
        ceja_out_dy=-2.0,
        boca_esq_dy=-1.0,
    )
    _dibujar_ojos_humanos(L, anclas, iris_rgb=(42, 138, 185), ceja_rgb=(46, 38, 36), ceja_gruesa=5.0, expresion='firme')

    # Mechones oscuros saliendo bajo el casco
    pelo = [
        [_proy_punto((-58, -112, 34)), _proy_punto((-12, -124, 54)), _proy_punto((-28, -86, 62)), _proy_punto((-62, -78, 38))],
        [_proy_punto((-12, -124, 54)), _proy_punto((28, -116, 48)), _proy_punto((4, -84, 60)), _proy_punto((-28, -86, 62))],
        [_proy_punto((28, -116, 48)), _proy_punto((60, -104, 30)), _proy_punto((42, -76, 48)), _proy_punto((4, -84, 60))],
    ]
    for i, poly in enumerate(pelo):
        col = (44, 48, 60) if i == 0 else ((32, 36, 48) if i == 1 else (26, 30, 42))
        L.poli(poly, (*col, 255), borde=(18, 22, 30, 255))

    # Casco abierto blanco titanio (3D proyectado)
    titanio = hex_rgb(BLANCO_TITANIO)
    grafito = hex_rgb(GRAFITO_OBSIDIANA)
    cian = hex_rgb(CIAN_PULSO)
    verts_casco = [
        (0.0, -196.0, 20.0),     # 0 tope
        (-54.0, -184.0, 14.0),   # 1 L
        (54.0, -184.0, 14.0),    # 2 R
        (-88.0, -132.0, 6.0),    # 3 L
        (88.0, -132.0, 6.0),     # 4 R
        (0.0, -142.0, 58.0),     # 5 frente borde
        (-58.0, -126.0, 42.0),   # 6 L borde
        (58.0, -126.0, 42.0),    # 7 R borde
        (-92.0, -56.0, 10.0),    # 8 orejera L
        (92.0, -56.0, 10.0),     # 9 orejera R
        (-80.0, 24.0, 12.0),     # 10 mejilla casco L
        (80.0, 24.0, 12.0),      # 11 mejilla casco R
        (-66.0, -56.0, 38.0),    # 12 interno L
        (66.0, -56.0, 38.0),     # 13 interno R
    ]
    caras_casco = [
        ([0, 1, 5], titanio),
        ([0, 5, 2], titanio),
        ([1, 6, 5], mezclar(titanio, cian, 0.16)),
        ([5, 6, 7], cian, {'emisivo': False}),
        ([2, 5, 7], titanio),
        ([1, 3, 6], titanio),
        ([2, 7, 4], titanio),
        ([3, 8, 12, 6], grafito),
        ([4, 7, 13, 9], grafito),
        ([8, 10, 12], titanio),
        ([9, 13, 11], titanio),
    ]
    proyectar_y_dibujar_malla(
        L,
        verts_casco,
        caras_casco,
        centro_pantalla=(256.0, 256.0),
        escala=1.0,
        yaw=YAW_BASE,
        pitch=PITCH_BASE,
        y_arriba=False,
        color_rim=CIAN_PULSO,
        fuerza_rim=0.55,
        orientar_al_frente=True,
    )

    # Visor cian translucido sobre frente/ojos (deja ver los ojos debajo)
    visor = [
        _proy_punto((-64, -92, 48)),
        _proy_punto((0, -98, 68)),
        _proy_punto((64, -92, 48)),
        _proy_punto((60, -34, 50)),
        _proy_punto((16, -28, 66)),
        _proy_punto((0, -36, 72)),
        _proy_punto((-16, -28, 66)),
        _proy_punto((-60, -34, 50)),
    ]
    L.poli(visor, hex_rgba(CIAN_PULSO, 68), borde=hex_rgba(CIAN_PULSO, 225), ancho_borde=2)
    L.linea(_proy_punto((-48, -74, 54)), _proy_punto((-20, -40, 64)), hex_rgba(BLANCO_PURO, 135), ancho=3)

    # Microfono de casco junto a la comisura izquierda
    L.polilinea([_proy_punto((-76, 18, 22)), _proy_punto((-52, 42, 46)), _proy_punto((-28, 48, 56))], (*grafito, 255), ancho=5)
    L.elipse_poli(*_proy_punto((-26, 48, 57)), 6.0, 4.5, (*cian, 255), lados=6)

    return aplicar_marco_radio(L, CIAN_PULSO, habla=habla, semilla=11)


def _retrato_clara(habla: bool) -> Lienzo:
    L = _fondo_interior(AMBAR_CONTENEDOR, semilla=202)
    anclas = _dibujar_busto_base(
        L,
        piel_rgb=(210, 158, 126),
        traje_rgb=(46, 60, 82),
        traje_sec_rgb=(228, 150, 56),
        acento_rgb=hex_rgb(AMBAR_CONTENEDOR),
        color_rim=AMBAR_CONTENEDOR,
        habla=habla,
        ceja_in_dy=-2.5,
        ceja_out_dy=-2.0,
        boca_esq_dy=-5.0,
        ancho_mandibula=0.92,
        color_labio_rgb=(176, 88, 86),
    )
    _dibujar_ojos_humanos(L, anclas, iris_rgb=(196, 126, 46), ceja_rgb=(68, 42, 32), ceja_gruesa=4.0, expresion='calida')

    # Cabello castano facetado detras/sobre la frente
    pelo_c = (94, 56, 40)
    pelo_cl = (132, 82, 56)
    pelo_os = (56, 34, 26)
    mechones = [
        ([_proy_punto((-72, -124, 18)), _proy_punto((-22, -178, 24)), _proy_punto((28, -172, 22)), _proy_punto((-12, -112, 54))], pelo_cl),
        ([_proy_punto((28, -172, 22)), _proy_punto((74, -120, 16)), _proy_punto((56, -78, 42)), _proy_punto((-12, -112, 54))], pelo_c),
        ([_proy_punto((-72, -124, 18)), _proy_punto((-12, -112, 54)), _proy_punto((-52, -78, 46)), _proy_punto((-82, -62, 16))], pelo_cl),
        ([_proy_punto((-82, -62, 16)), _proy_punto((-58, -50, 36)), _proy_punto((-66, 36, 18)), _proy_punto((-86, 22, 8))], pelo_os),
        ([_proy_punto((68, -68, 24)), _proy_punto((84, -46, 10)), _proy_punto((80, 42, 10)), _proy_punto((62, 22, 26))], pelo_os),
    ]
    for poly, col in mechones:
        L.poli(poly, (*col, 255), borde=(38, 22, 18, 255))

    # Diadema y grandes auriculares de ingeniera
    grafito = hex_rgb(GRAFITO_OBSIDIANA)
    ambar = hex_rgb(AMBAR_CONTENEDOR)
    cian = hex_rgb(CIAN_PULSO)
    diadema = [
        _proy_punto((-84, -62, 18)),
        _proy_punto((-68, -148, 18)),
        _proy_punto((0, -186, 26)),
        _proy_punto((68, -148, 18)),
        _proy_punto((84, -62, 18)),
        _proy_punto((72, -62, 24)),
        _proy_punto((56, -138, 26)),
        _proy_punto((0, -172, 32)),
        _proy_punto((-56, -138, 26)),
        _proy_punto((-72, -62, 24)),
    ]
    L.poli(diadema, (*grafito, 255), borde=(*ambar, 255), ancho_borde=2)

    for signo in (-1, 1):
        cx, cy = _proy_punto((signo * 84.0, -32.0, 14.0))
        L.elipse_poli(cx, cy, 20.0, 36.0, (*grafito, 255), lados=8, borde=(*hex_rgb(BLANCO_TITANIO), 255), ancho_borde=2)
        L.elipse_poli(cx, cy, 11.0, 22.0, (*ambar, 255), lados=8)
        L.elipse_poli(cx, cy, 5.0, 11.0, (*cian, 255), lados=6)

    # Microfono articulado con punta luminosa
    L.polilinea([_proy_punto((82, -12, 18)), _proy_punto((58, 30, 44)), _proy_punto((28, 46, 56))], (*grafito, 255), ancho=5)
    L.elipse_poli(*_proy_punto((27, 46, 57)), 5.5, 4.5, (*cian, 255), lados=6)

    return aplicar_marco_radio(L, AMBAR_CONTENEDOR, habla=habla, semilla=22)


def _retrato_krane(habla: bool) -> Lienzo:
    L = _fondo_interior(ROJO_AMENAZA, semilla=303)
    _dibujar_busto_base(
        L,
        piel_rgb=(188, 152, 134),
        traje_rgb=hex_rgb(GRAFITO_OBSIDIANA),
        traje_sec_rgb=(42, 20, 26),
        acento_rgb=hex_rgb(ROJO_AMENAZA),
        color_rim=NARANJA_AVISO,
        habla=habla,
        ceja_in_dy=7.0,
        ceja_out_dy=-4.0,
        boca_esq_dy=3.5,
        ancho_mandibula=1.08,
        color_labio_rgb=(132, 74, 74),
    )

    # Cicatriz diagonal nitida en el rostro (ceja -> mejilla izquierda)
    L.polilinea(
        [_proy_punto((-48, -74, 50)), _proy_punto((-34, -36, 56)), _proy_punto((-26, 22, 58))],
        (124, 42, 46, 240),
        ancho=4,
    )
    L.polilinea(
        [_proy_punto((-46, -74, 50)), _proy_punto((-32, -36, 56)), _proy_punto((-24, 22, 58))],
        (232, 180, 168, 185),
        ancho=2,
    )

    # Casco negro obsidiana con guardamenton agresivo
    obs = hex_rgb(GRAFITO_OBSIDIANA)
    obs_cl = (54, 58, 68)
    rojo = hex_rgb(ROJO_AMENAZA)
    nar = hex_rgb(NARANJA_AVISO)
    verts_casco = [
        (0.0, -194.0, 22.0),     # 0
        (-56.0, -182.0, 14.0),   # 1
        (56.0, -182.0, 14.0),    # 2
        (-92.0, -124.0, 6.0),    # 3
        (92.0, -124.0, 6.0),     # 4
        (0.0, -118.0, 62.0),     # 5 pico frontal
        (-62.0, -110.0, 44.0),   # 6
        (62.0, -110.0, 44.0),    # 7
        (-94.0, -40.0, 12.0),    # 8
        (94.0, -40.0, 12.0),     # 9
        (-74.0, 46.0, 24.0),     # 10 guardamenton L
        (74.0, 46.0, 24.0),      # 11 guardamenton R
        (-56.0, 62.0, 38.0),     # 12
        (56.0, 62.0, 38.0),      # 13
    ]
    caras_casco = [
        ([0, 1, 5], obs_cl),
        ([0, 5, 2], obs),
        ([1, 6, 5], obs),
        ([2, 5, 7], obs),
        ([1, 3, 6], obs),
        ([2, 7, 4], obs),
        ([3, 8, 6], obs_cl),
        ([4, 7, 9], obs),
        ([8, 10, 12], obs),
        ([9, 13, 11], obs),
        ([3, 6, 8], rojo, {'fuerza_rim': 0.2}),
    ]
    proyectar_y_dibujar_malla(
        L,
        verts_casco,
        caras_casco,
        centro_pantalla=(256.0, 256.0),
        escala=1.0,
        yaw=YAW_BASE,
        pitch=PITCH_BASE,
        y_arriba=False,
        color_rim=NARANJA_AVISO,
        fuerza_rim=0.62,
        orientar_al_frente=True,
    )

    # Visor tactico rojo oscuro cubriendo los ojos
    visor = [
        _proy_punto((-66, -78, 48)),
        _proy_punto((0, -68, 68)),
        _proy_punto((66, -78, 48)),
        _proy_punto((62, -26, 50)),
        _proy_punto((16, -24, 68)),
        _proy_punto((0, -34, 74)),
        _proy_punto((-16, -24, 68)),
        _proy_punto((-62, -26, 50)),
    ]
    L.poli(visor, (124, 14, 24, 242), borde=(*rojo, 255), ancho_borde=2)
    # Reflejo carmesi en el visor + brillo
    L.poli(
        [_proy_punto((-48, -66, 54)), _proy_punto((-22, -62, 62)), _proy_punto((-34, -34, 60)), _proy_punto((-54, -38, 52))],
        (*rojo, 165),
    )
    L.linea(_proy_punto((22, -58, 60)), _proy_punto((46, -42, 52)), (*nar, 210), ancho=3)

    return aplicar_marco_radio(L, ROJO_AMENAZA, habla=habla, semilla=33)


def _retrato_mendez(habla: bool) -> Lienzo:
    L = _fondo_interior(AZUL_ESCUDO, semilla=404)
    anclas = _dibujar_busto_base(
        L,
        piel_rgb=(198, 152, 126),
        traje_rgb=(28, 42, 66),
        traje_sec_rgb=hex_rgb(BLANCO_TITANIO),
        acento_rgb=hex_rgb(AMARILLO_BALIZA),
        color_rim=CIAN_PULSO,
        habla=habla,
        ceja_in_dy=5.5,
        ceja_out_dy=-2.5,
        boca_esq_dy=2.5,
        ancho_mandibula=0.96,
        color_labio_rgb=(156, 76, 78),
    )
    _dibujar_ojos_humanos(L, anclas, iris_rgb=(74, 112, 154), ceja_rgb=(42, 44, 54), ceja_gruesa=4.5, expresion='dura')

    # Cabello oscuro recogido con mechas plateadas
    pelo_osc = (34, 38, 48)
    mecha_plata = (182, 194, 210)
    piezas = [
        ([_proy_punto((-68, -120, 20)), _proy_punto((-26, -176, 22)), _proy_punto((22, -176, 22)), _proy_punto((-8, -116, 54))], pelo_osc),
        ([_proy_punto((22, -176, 22)), _proy_punto((70, -118, 18)), _proy_punto((56, -74, 42)), _proy_punto((-8, -116, 54))], pelo_osc),
        ([_proy_punto((-68, -120, 20)), _proy_punto((-8, -116, 54)), _proy_punto((-54, -76, 44)), _proy_punto((-78, -56, 16))], pelo_osc),
        ([_proy_punto((-46, -162, 26)), _proy_punto((-18, -168, 30)), _proy_punto((-30, -124, 48)), _proy_punto((-52, -124, 38))], mecha_plata),
        ([_proy_punto((34, -158, 24)), _proy_punto((54, -142, 20)), _proy_punto((42, -104, 42)), _proy_punto((24, -122, 46))], mecha_plata),
    ]
    for poly, col in piezas:
        L.poli(poly, (*col, 255), borde=(20, 24, 32, 255))

    # Cuello alto de uniforme comandante e insignias doradas en hombros
    oro = hex_rgb(AMARILLO_BALIZA)
    azul_m = (24, 36, 58)
    cuello_u = [
        _proy_punto((-48, 92, 26)),
        _proy_punto((-38, 152, 34)),
        _proy_punto((0, 168, 38)),
        _proy_punto((38, 152, 34)),
        _proy_punto((48, 92, 26)),
        _proy_punto((32, 128, 34)),
        _proy_punto((0, 138, 38)),
        _proy_punto((-32, 128, 34)),
    ]
    L.poli(cuello_u, (*azul_m, 255), borde=(*hex_rgb(BLANCO_TITANIO), 255), ancho_borde=2)

    for sgn in (-1, 1):
        charretera = [
            _proy_punto((sgn * 66, 150, 24)),
            _proy_punto((sgn * 136, 168, 12)),
            _proy_punto((sgn * 130, 192, 14)),
            _proy_punto((sgn * 62, 174, 24)),
        ]
        L.poli(charretera, (*oro, 255), borde=(*azul_m, 255), ancho_borde=2)

    # Auricular tactico en oido derecho
    L.elipse_poli(*_proy_punto((74, -26, 16)), 9.0, 14.0, (*hex_rgb(GRAFITO_OBSIDIANA), 255), lados=6, borde=(*hex_rgb(AZUL_ESCUDO), 255))

    return aplicar_marco_radio(L, AZUL_ESCUDO, habla=habla, semilla=44)


def _retrato_abaco(habla: bool) -> Lienzo:
    """IA enemiga: rostro poliedrico abstracto de luz roja/blanca con gran ojo central."""
    L = _fondo_interior(ALERTA_CARMESI, semilla=505)
    obs = hex_rgb(GRAFITO_OBSIDIANA)
    obs_cl = (46, 50, 62)
    blanco = hex_rgb(BLANCO_PURO)
    rojo = hex_rgb(ROJO_AMENAZA)
    carmesi = hex_rgb(ALERTA_CARMESI)
    sep = 16.0 if habla else 0.0

    # Mascara geometrica poliedrica en 3D
    verts = [
        (0.0, -182.0, 32.0),          # 0 corona
        (-62.0, -148.0, 18.0),        # 1
        (62.0, -148.0, 18.0),         # 2
        (-98.0, -56.0, 8.0),          # 3
        (98.0, -56.0, 8.0),           # 4
        (-86.0, 32.0, 14.0),          # 5
        (86.0, 32.0, 14.0),           # 6
        (0.0, -32.0, 74.0),           # 7 anillo sup ojo
        (-46.0, -32.0, 56.0),         # 8
        (46.0, -32.0, 56.0),          # 9
        # Placas inferiores (se abren cuando habla)
        (-64.0, 44.0 + sep, 26.0),    # 10
        (64.0, 44.0 + sep, 26.0),     # 11
        (0.0, 96.0 + sep, 56.0),      # 12 menton agudo
        (-42.0, 148.0, 18.0),         # 13 cuello/pilon
        (42.0, 148.0, 18.0),          # 14
        (-148.0, 182.0, 4.0),         # 15 hombreras monolito
        (148.0, 182.0, 4.0),          # 16
        (0.0, 256.0, 28.0),           # 17 base pecho
    ]
    caras = [
        ([0, 1, 7], blanco),
        ([0, 7, 2], mezclar(blanco, obs, 0.15)),
        ([1, 3, 8, 7], obs_cl),
        ([2, 7, 9, 4], obs),
        ([3, 5, 8], obs),
        ([4, 9, 6], obs_cl),
        ([5, 10, 8], blanco),
        ([6, 9, 11], mezclar(blanco, obs, 0.2)),
        ([8, 10, 12], obs_cl),
        ([9, 12, 11], obs),
        ([10, 13, 12], obs),
        ([11, 12, 14], obs),
        ([13, 15, 17], obs_cl),
        ([14, 17, 16], obs),
        ([12, 13, 17, 14], mezclar(obs, rojo, 0.2)),
    ]
    proyectar_y_dibujar_malla(
        L,
        verts,
        caras,
        centro_pantalla=(256.0, 256.0),
        escala=1.0,
        yaw=0.0,
        pitch=0.0,
        y_arriba=False,
        color_rim=ROJO_AMENAZA,
        fuerza_rim=0.72,
        orientar_al_frente=True,
    )

    # Fisuras luminosas y ojo central
    brillo = Lienzo(TAM_TRABAJO, TAM_TRABAJO)
    cx, cy = 256.0, 214.0
    L.elipse_poli(cx, cy, 52.0, 52.0, (18, 20, 28, 255), lados=8, borde=(*blanco, 255), ancho_borde=3)
    L.elipse_poli(cx, cy, 38.0, 38.0, (*carmesi, 255), lados=8)
    L.elipse_poli(cx, cy, 22.0 if not habla else 26.0, 22.0 if not habla else 26.0, (*blanco, 255), lados=8)
    L.elipse_poli(cx, cy, 9.0, 9.0, (*rojo, 255), lados=6)
    brillo.elipse_poli(cx, cy, 44.0, 44.0, (*rojo, 190), lados=8)

    # Hendidura vocal luminosa en la base de la mascara
    y_boca = 292.0 + sep * 0.4
    if habla:
        pts_voz = [(204, y_boca), (256, y_boca - 14), (308, y_boca), (294, y_boca + 26), (256, y_boca + 34), (218, y_boca + 26)]
        L.poli(pts_voz, (*rojo, 255), borde=(*blanco, 255), ancho_borde=2)
        L.poli([(226, y_boca + 2), (256, y_boca - 4), (286, y_boca + 2), (256, y_boca + 18)], (*blanco, 255))
        brillo.poli(pts_voz, (*carmesi, 220))
    else:
        L.polilinea([(212, y_boca), (256, y_boca + 6), (300, y_boca)], (*rojo, 240), ancho=4)
        brillo.polilinea([(212, y_boca), (256, y_boca + 6), (300, y_boca)], (*rojo, 180), ancho=6)

    # Lineas de energia laterales en las placas
    L.polilinea([(170, 200), (196, 214), (176, 280)], (*rojo, 220), ancho=3)
    L.polilinea([(342, 200), (316, 214), (336, 280)], (*rojo, 220), ancho=3)
    L.agregar_brillo(brillo, radio=12.0, intensidad=0.95, aditivo=True)

    return aplicar_marco_radio(L, ALERTA_CARMESI, habla=habla, semilla=55)


def _retrato_piloto_rescatado(habla: bool) -> Lienzo:
    L = _fondo_interior(VERDE_VITAL, semilla=606)
    _dibujar_busto_base(
        L,
        piel_rgb=(206, 166, 138),
        traje_rgb=hex_rgb(BLANCO_TITANIO),
        traje_sec_rgb=(36, 74, 68),
        acento_rgb=hex_rgb(VERDE_VITAL),
        color_rim=VERDE_VITAL,
        habla=habla,
        boca_esq_dy=-2.0 if habla else 0.0,
    )

    # Casco aliado cerrado en la parte superior con visor reflectante verde-cian
    titanio = hex_rgb(BLANCO_TITANIO)
    verde = hex_rgb(VERDE_VITAL)
    grafito = hex_rgb(GRAFITO_OBSIDIANA)
    verts_casco = [
        (0.0, -194.0, 22.0),
        (-56.0, -182.0, 14.0),
        (56.0, -182.0, 14.0),
        (-90.0, -126.0, 6.0),
        (90.0, -126.0, 6.0),
        (0.0, -116.0, 64.0),
        (-62.0, -104.0, 44.0),
        (62.0, -104.0, 44.0),
        (-92.0, -44.0, 10.0),
        (92.0, -44.0, 10.0),
        (-78.0, 28.0, 16.0),
        (78.0, 28.0, 16.0),
    ]
    caras_casco = [
        ([0, 1, 5], titanio),
        ([0, 5, 2], titanio),
        ([1, 6, 5], verde),
        ([2, 5, 7], verde),
        ([1, 3, 6], titanio),
        ([2, 7, 4], titanio),
        ([3, 8, 6], grafito),
        ([4, 7, 9], grafito),
        ([8, 10, 6], titanio),
        ([9, 7, 11], titanio),
    ]
    proyectar_y_dibujar_malla(
        L,
        verts_casco,
        caras_casco,
        centro_pantalla=(256.0, 256.0),
        escala=1.0,
        yaw=YAW_BASE,
        pitch=PITCH_BASE,
        y_arriba=False,
        color_rim=VERDE_VITAL,
        fuerza_rim=0.55,
        orientar_al_frente=True,
    )

    # Visor opaco reflectante cubriendo ojos y puente nasal
    visor = [
        _proy_punto((-66, -88, 48)),
        _proy_punto((0, -94, 68)),
        _proy_punto((66, -88, 48)),
        _proy_punto((64, -14, 50)),
        _proy_punto((16, -6, 68)),
        _proy_punto((0, -18, 76)),
        _proy_punto((-16, -6, 68)),
        _proy_punto((-64, -14, 50)),
    ]
    L.poli(visor, (24, 118, 110, 245), borde=(*verde, 255), ancho_borde=2)
    L.poli(
        [_proy_punto((-50, -72, 54)), _proy_punto((-18, -76, 64)), _proy_punto((-34, -28, 62)), _proy_punto((-54, -34, 52))],
        (*hex_rgb(BLANCO_HALO), 155),
    )

    return aplicar_marco_radio(L, VERDE_VITAL, habla=habla, semilla=66)


PERSONAJES = {
    'mateo': _retrato_mateo,
    'clara': _retrato_clara,
    'krane': _retrato_krane,
    'mendez': _retrato_mendez,
    'abaco': _retrato_abaco,
    'piloto_rescatado': _retrato_piloto_rescatado,
}


def generar_todos() -> list[Path]:
    global _EXPR, _PERSONAJE
    DIR_RETRATOS.mkdir(parents=True, exist_ok=True)
    generados: list[Path] = []
    for nombre, constructor in PERSONAJES.items():
        _PERSONAJE = nombre
        for expr in EXPRESIONES:
            _EXPR = expr
            pre = '' if expr == 'normal' else f'_{expr}'
            for habla, sufijo in ((False, ''), (True, '_habla')):
                lienzo_512 = constructor(habla)
                lienzo_256 = lienzo_512.redimensionar(TAM_FINAL, TAM_FINAL)
                # Nitidez final: a 96 px los bordes de las facetas siguen leyéndose.
                lienzo_256.img = lienzo_256.img.filter(ImageFilter.UnsharpMask(radius=1.2, percent=70, threshold=2))
                lienzo_256.draw = ImageDraw.Draw(lienzo_256.img)
                ruta = DIR_RETRATOS / f'{nombre}{pre}{sufijo}.png'
                lienzo_256.guardar(ruta)
                generados.append(ruta)
    _EXPR = 'normal'
    return generados


# --- Pase de iluminación, expresión y marco (fase 11) -----------------------------------------------------------

def aplicar_marco_radio(contenido: Lienzo, color_marco: str, *, habla: bool = False, semilla: int = 1) -> Lienzo:
    """Ilumina y marca la expresión sobre el retrato 512 y luego lo enmarca (comun.aplicar_marco_radio)."""
    contenido.img = _iluminar(contenido.img, color_marco)
    if _EXPR == 'alerta':
        contenido.img = _capa_alerta(contenido.img)
    elif _EXPR == 'herido':
        contenido.img = _capa_herido(contenido.img, semilla)
    contenido.draw = ImageDraw.Draw(contenido.img)
    salida = _marco_radio_base(contenido, color_marco, habla=habla, semilla=semilla)
    if _EXPR != 'normal':
        _distintivo(salida, _EXPR)
    return salida


def _rejilla(h: int, w: int) -> tuple[np.ndarray, np.ndarray]:
    ys, xs = np.indices((h, w), dtype=np.float32)
    return xs / float(w - 1), ys / float(h - 1)


def _iluminar(img: Image.Image, color_marco: str) -> Image.Image:
    """Luz principal desde arriba a la izquierda, viñeta, contorno oscuro de la silueta y contraste en S."""
    arr = np.asarray(img.convert('RGBA'), dtype=np.float32) / 255.0
    h, w = arr.shape[:2]
    xs, ys = _rejilla(h, w)
    rgb = arr[:, :, :3]
    # Luz principal cálida arriba-izquierda y caída suave abajo-derecha.
    caida = np.clip(xs * 0.55 + ys * 0.75 - 0.25, 0.0, 1.0)
    luz = (1.14 - 0.26 * caida)[:, :, None]
    calido = np.array([1.03, 1.0, 0.96], dtype=np.float32)
    rgb = rgb * luz * calido
    # Relleno frío del color del marco en las zonas oscuras.
    acento = np.array(hex_rgb(color_marco), dtype=np.float32) / 255.0
    lum = (rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114)[:, :, None]
    rgb = rgb + acento * 0.07 * np.clip(0.45 - lum, 0.0, 0.45)
    # Viñeta centrada en el rostro.
    r = np.hypot(xs - 0.5, (ys - 0.43) * 1.1)
    vig = 1.0 - 0.38 * np.clip((r - 0.34) / 0.34, 0.0, 1.0) ** 1.6
    rgb = rgb * vig[:, :, None]
    # Contraste en S suave.
    rgb = np.clip(rgb, 0.0, 1.0)
    rgb = rgb + (rgb - 0.5) * 0.10 * (1.0 - np.abs(rgb - 0.5) * 2.0)
    arr[:, :, :3] = np.clip(rgb, 0.0, 1.0)
    salida = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), 'RGBA')
    # Silueta: lo que destaca del fondo oscuro. Contorno exterior oscuro + filo interior con el color del marco.
    gris = salida.convert('L').filter(ImageFilter.GaussianBlur(1.5))
    figura = gris.point(lambda v: 255 if v > 62 else 0).filter(ImageFilter.MedianFilter(5))
    fuera = figura.filter(ImageFilter.MaxFilter(5))
    dentro = figura.filter(ImageFilter.MinFilter(5))
    f = np.asarray(figura, dtype=np.float32) / 255.0
    contorno = np.clip(np.asarray(fuera, dtype=np.float32) / 255.0 - f, 0.0, 1.0)[:, :, None]
    filo = np.clip(f - np.asarray(dentro, dtype=np.float32) / 255.0, 0.0, 1.0)
    # El filo solo a la derecha (luz de borde trasera).
    filo = (filo * np.clip((xs - 0.35) / 0.4, 0.0, 1.0))[:, :, None]
    a2 = np.asarray(salida, dtype=np.float32).copy()
    a2[:, :, :3] = a2[:, :, :3] * (1.0 - 0.55 * contorno) + acento * 255.0 * 0.45 * filo
    return Image.fromarray(np.clip(a2, 0, 255).astype(np.uint8), 'RGBA')


def _capa_alerta(img: Image.Image) -> Image.Image:
    """Luz de emergencia roja desde la derecha y tinte cálido en las sombras."""
    arr = np.asarray(img, dtype=np.float32).copy() / 255.0
    h, w = arr.shape[:2]
    xs, ys = _rejilla(h, w)
    rojo = np.array(hex_rgb(ROJO_AMENAZA), dtype=np.float32) / 255.0
    naranja = np.array(hex_rgb(NARANJA_AVISO), dtype=np.float32) / 255.0
    lum = arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114
    lado = np.clip((xs - 0.42) / 0.58, 0.0, 1.0) ** 1.4
    arriba = np.clip(1.0 - ys * 0.9, 0.2, 1.0)
    fuerza = (lado * arriba * (0.25 + 0.75 * np.clip(lum * 1.6, 0.0, 1.0)) * 0.55)[:, :, None]
    rgb = arr[:, :, :3] + rojo * fuerza
    rgb = rgb * (1.0 - 0.12 * (1.0 - lado))[:, :, None] + naranja * 0.05 * (1.0 - lum)[:, :, None]
    arr[:, :, :3] = np.clip(rgb, 0.0, 1.0)
    return Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), 'RGBA')


def _capa_herido(img: Image.Image, semilla: int) -> Image.Image:
    """Desaturado y más oscuro, rasguños, chispas, cristal de la pantalla roto y bandas de señal desplazadas."""
    rng = np.random.default_rng(semilla * 7 + 3)
    arr = np.asarray(img, dtype=np.float32).copy() / 255.0
    lum = (arr[:, :, 0] * 0.299 + arr[:, :, 1] * 0.587 + arr[:, :, 2] * 0.114)[:, :, None]
    rgb = arr[:, :, :3] * 0.55 + lum * 0.45
    rgb = rgb * np.array([0.92, 0.84, 0.84], dtype=np.float32)
    arr[:, :, :3] = np.clip(rgb, 0.0, 1.0)
    salida = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), 'RGBA')
    capa = Lienzo(salida.width, salida.height)
    if _PERSONAJE != 'abaco':
        # Rasguños en la mejilla y la frente (rojo oscuro con borde claro).
        for (x0, y0, x1, y1) in ((292, 258, 318, 284), (300, 252, 328, 270), (214, 176, 236, 192)):
            capa.linea((x0, y0), (x1, y1), (120, 18, 26, 235), ancho=4)
            capa.linea((x0 + 1, y0 - 2), (x1 + 1, y1 - 2), (230, 120, 110, 150), ancho=1)
    # Grietas en el cristal de la pantalla de radio (desde la esquina superior derecha).
    for rama in range(3):
        x, y = 392.0 + rama * 10.0, 78.0 + rama * 6.0
        puntos = [(x, y)]
        ang = 2.2 + rama * 0.45
        for _ in range(5):
            ang += float(rng.uniform(-0.5, 0.5))
            largo = float(rng.uniform(22.0, 44.0))
            x += math.cos(ang) * largo
            y += math.sin(ang) * largo
            puntos.append((x, y))
        capa.polilinea(puntos, (16, 20, 28, 200), ancho=4)
        capa.polilinea(puntos, (235, 245, 255, 210), ancho=2)
    # Chispas.
    for _ in range(9):
        cx, cy = float(rng.uniform(140, 380)), float(rng.uniform(330, 430))
        capa.elipse_poli(cx, cy, 3.0, 3.0, (255, 214, 90, 255), lados=5)
    salida.alpha_composite(capa.img)
    # Bandas horizontales desplazadas (señal con fallos).
    arr2 = np.asarray(salida).copy()
    for _ in range(4):
        y0 = int(rng.integers(60, 440))
        alto = int(rng.integers(5, 13))
        arr2[y0:y0 + alto] = np.roll(arr2[y0:y0 + alto], int(rng.integers(-14, 15)), axis=1)
    return Image.fromarray(arr2, 'RGBA')


def _distintivo(salida: Lienzo, expr: str) -> None:
    """Distintivo legible a 96 px en la esquina superior derecha: triángulo de aviso (alerta) o cruz roja (herido)."""
    cx, cy, r = 430.0, 92.0, 30.0
    if expr == 'alerta':
        tri = [(cx, cy - r), (cx + r * 0.95, cy + r * 0.72), (cx - r * 0.95, cy + r * 0.72)]
        salida.poli(tri, (*hex_rgb(AMARILLO_BALIZA), 255), borde=(20, 16, 10, 255), ancho_borde=4)
        salida.rect(cx - 3.5, cy - 13, cx + 3.5, cy + 6, (20, 16, 10, 255))
        salida.rect(cx - 3.5, cy + 10, cx + 3.5, cy + 17, (20, 16, 10, 255))
    else:
        salida.elipse_poli(cx, cy, r, r, (*hex_rgb(ROJO_AMENAZA), 255), lados=8, borde=(20, 10, 12, 255), ancho_borde=4)
        salida.rect(cx - 5, cy - 18, cx + 5, cy + 18, (250, 246, 246, 255))
        salida.rect(cx - 18, cy - 5, cx + 18, cy + 5, (250, 246, 246, 255))


def main() -> None:
    configurar_stdout()
    rutas = generar_todos()
    print(f'Retratos generados ({len(rutas)} archivos en {DIR_RETRATOS}):')
    for ruta in rutas:
        print(f'  - {ruta.name} ({TAM_FINAL}x{TAM_FINAL} RGBA)')


if __name__ == '__main__':
    main()

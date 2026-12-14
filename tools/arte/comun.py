"""Utilidades compartidas, paleta HEX y motor low-poly 2D/3D para arte de VECTOR ZERO."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
DIR_RETRATOS = RAIZ / 'assets' / 'retratos'
DIR_UI = RAIZ / 'assets' / 'ui'
DIR_DOCS_ARTE = RAIZ / 'docs' / 'arte'

LANCZOS = getattr(Image, 'Resampling', Image).LANCZOS

# Paleta oficial de docs/GDD.md §12.1
BLANCO_TITANIO = '#EBF2F7'
CIAN_PULSO = '#00E5FF'
AZUL_ESCUDO = '#1F8BFF'
GRAFITO_OBSIDIANA = '#1E2128'
ROJO_AMENAZA = '#FF2E3B'
NARANJA_AVISO = '#FF8A1E'
AMARILLO_BALIZA = '#FFD43B'
AMBAR_CONTENEDOR = '#FFA928'
VERDE_VITAL = '#2EE68B'
BLANCO_HALO = '#D8FFF0'
AZUL_NOCHE = '#0D1624'
ESPACIO_OSCURO = '#0B1324'
BLANCO_PURO = '#F8FAFC'
ALERTA_CARMESI = '#FF3B4E'


def configurar_stdout() -> None:
    """Configura stdout en UTF-8 para evitar errores de codificacion en Windows."""
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8', errors='replace')


def sujetar_byte(v: float) -> int:
    return max(0, min(255, int(round(v))))


def hex_rgb(codigo: str) -> tuple[int, int, int]:
    h = codigo.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def hex_rgba(codigo: str, alfa: int = 255) -> tuple[int, int, int, int]:
    r, g, b = hex_rgb(codigo)
    return (r, g, b, sujetar_byte(alfa))


def a_rgba(color, alfa_defecto: int = 255) -> tuple[int, int, int, int]:
    if isinstance(color, str):
        return hex_rgba(color, alfa_defecto)
    if len(color) == 3:
        return (sujetar_byte(color[0]), sujetar_byte(color[1]), sujetar_byte(color[2]), sujetar_byte(alfa_defecto))
    return (sujetar_byte(color[0]), sujetar_byte(color[1]), sujetar_byte(color[2]), sujetar_byte(color[3]))


def mezclar(c1, c2, t: float) -> tuple[int, int, int]:
    t = max(0.0, min(1.0, float(t)))
    r1, g1, b1, _ = a_rgba(c1)
    r2, g2, b2, _ = a_rgba(c2)
    return (
        sujetar_byte(r1 + (r2 - r1) * t),
        sujetar_byte(g1 + (g2 - g1) * t),
        sujetar_byte(b1 + (b2 - b1) * t),
    )


def escalar_color(color, factor: float) -> tuple[int, int, int]:
    r, g, b, _ = a_rgba(color)
    return (sujetar_byte(r * factor), sujetar_byte(g * factor), sujetar_byte(b * factor))


def normalizar(v: tuple[float, float, float]) -> tuple[float, float, float]:
    norma = math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])
    denom = max(norma, 1e-8)
    return (v[0] / denom, v[1] / denom, v[2] / denom)


def dot3(a: tuple[float, float, float], b: tuple[float, float, float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cruz3(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def rotar_punto(
    p: tuple[float, float, float],
    yaw: float = 0.0,
    pitch: float = 0.0,
    roll: float = 0.0,
) -> tuple[float, float, float]:
    x, y, z = p
    if roll:
        cr, sr = math.cos(roll), math.sin(roll)
        x, y = x * cr - y * sr, x * sr + y * cr
    if pitch:
        cp, sp = math.cos(pitch), math.sin(pitch)
        y, z = y * cp - z * sp, y * sp + z * cp
    if yaw:
        cy, sy = math.cos(yaw), math.sin(yaw)
        x, z = x * cy + z * sy, -x * sy + z * cy
    return (x, y, z)


class Lienzo:
    """Superficie RGBA con dibujo seguro de alfa y composicion por capas."""

    def __init__(self, ancho: int, alto: int, fondo=(0, 0, 0, 0)) -> None:
        self.ancho = int(ancho)
        self.alto = int(alto)
        self.img = Image.new('RGBA', (self.ancho, self.alto), a_rgba(fondo, 0))
        self.draw = ImageDraw.Draw(self.img)

    def _dibujar_con_alfa(self, bbox: tuple[int, int, int, int], fn_dibujo) -> None:
        x0 = max(0, bbox[0])
        y0 = max(0, bbox[1])
        x1 = min(self.ancho, bbox[2])
        y1 = min(self.alto, bbox[3])
        if x1 <= x0 or y1 <= y0:
            return
        recorte = Image.new('RGBA', (x1 - x0, y1 - y0), (0, 0, 0, 0))
        d = ImageDraw.Draw(recorte)
        fn_dibujo(d, x0, y0)
        self.img.alpha_composite(recorte, (x0, y0))
        self.draw = ImageDraw.Draw(self.img)

    def poli(self, pts, color, borde=None, ancho_borde: int = 1) -> None:
        if len(pts) < 3:
            return
        lista = [(float(p[0]), float(p[1])) for p in pts]
        col = a_rgba(color)
        col_borde = a_rgba(borde) if borde is not None else None
        necesita_comp = col[3] < 255 or (col_borde is not None and col_borde[3] < 255)
        if not necesita_comp:
            self.draw.polygon(lista, fill=col)
            if col_borde is not None:
                cierre = lista + [lista[0]]
                self.draw.line(cierre, fill=col_borde, width=max(1, int(ancho_borde)))
            return
        xs = [p[0] for p in lista]
        ys = [p[1] for p in lista]
        margen = max(2, int(ancho_borde) + 2)
        bbox = (
            int(math.floor(min(xs))) - margen,
            int(math.floor(min(ys))) - margen,
            int(math.ceil(max(xs))) + margen,
            int(math.ceil(max(ys))) + margen,
        )

        def pintar(d, ox, oy):
            desp = [(x - ox, y - oy) for x, y in lista]
            d.polygon(desp, fill=col)
            if col_borde is not None:
                d.line(desp + [desp[0]], fill=col_borde, width=max(1, int(ancho_borde)))

        self._dibujar_con_alfa(bbox, pintar)

    def linea(self, p0, p1, color, ancho: int = 1) -> None:
        col = a_rgba(color)
        w = max(1, int(ancho))
        x0, y0 = float(p0[0]), float(p0[1])
        x1, y1 = float(p1[0]), float(p1[1])
        if col[3] == 255:
            self.draw.line([(x0, y0), (x1, y1)], fill=col, width=w)
            return
        margen = w + 2
        bbox = (
            int(math.floor(min(x0, x1))) - margen,
            int(math.floor(min(y0, y1))) - margen,
            int(math.ceil(max(x0, x1))) + margen,
            int(math.ceil(max(y0, y1))) + margen,
        )

        def pintar(d, ox, oy):
            d.line([(x0 - ox, y0 - oy), (x1 - ox, y1 - oy)], fill=col, width=w)

        self._dibujar_con_alfa(bbox, pintar)

    def polilinea(self, pts, color, ancho: int = 1) -> None:
        if len(pts) < 2:
            return
        for i in range(len(pts) - 1):
            self.linea(pts[i], pts[i + 1], color, ancho=ancho)

    def rect(self, x0: float, y0: float, x1: float, y1: float, color, borde=None, ancho_borde: int = 1) -> None:
        self.poli([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], color, borde=borde, ancho_borde=ancho_borde)

    def elipse_poli(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        color,
        lados: int = 16,
        borde=None,
        ancho_borde: int = 1,
        rotacion: float = 0.0,
    ) -> None:
        pts = []
        cr, sr = math.cos(rotacion), math.sin(rotacion)
        for i in range(lados):
            ang = 2.0 * math.pi * i / lados
            lx = rx * math.cos(ang)
            ly = ry * math.sin(ang)
            pts.append((cx + lx * cr - ly * sr, cy + lx * sr + ly * cr))
        self.poli(pts, color, borde=borde, ancho_borde=ancho_borde)

    def agregar_brillo(self, capa_rgba: 'Lienzo', radio: float, intensidad: float = 1.0, aditivo: bool = True) -> None:
        """Aplica desenfoque gaussiano a una capa emisiva y la compone con seguridad."""
        desenfoque = capa_rgba.img.filter(ImageFilter.GaussianBlur(radius=float(radio)))
        arr_glow = np.asarray(desenfoque, dtype=np.float32)
        if intensidad != 1.0:
            arr_glow[:, :, :3] = np.clip(arr_glow[:, :, :3] * float(intensidad), 0.0, 255.0)
            arr_glow[:, :, 3] = np.clip(arr_glow[:, :, 3] * min(1.5, float(intensidad)), 0.0, 255.0)
        if not aditivo:
            img_glow = Image.fromarray(arr_glow.astype(np.uint8), 'RGBA')
            self.img.alpha_composite(img_glow)
            self.draw = ImageDraw.Draw(self.img)
            return
        base = np.asarray(self.img, dtype=np.float32)
        alpha_g = arr_glow[:, :, 3:4] / 255.0
        base[:, :, :3] = np.clip(base[:, :, :3] + arr_glow[:, :, :3] * alpha_g, 0.0, 255.0)
        base[:, :, 3:4] = np.clip(np.maximum(base[:, :, 3:4], arr_glow[:, :, 3:4]), 0.0, 255.0)
        self.img = Image.fromarray(base.astype(np.uint8), 'RGBA')
        self.draw = ImageDraw.Draw(self.img)

    def componer(self, otro: 'Lienzo', pos: tuple[int, int] = (0, 0)) -> None:
        self.img.alpha_composite(otro.img, pos)
        self.draw = ImageDraw.Draw(self.img)

    def redimensionar(self, ancho: int, alto: int) -> 'Lienzo':
        out = Lienzo(ancho, alto)
        out.img = self.img.resize((int(ancho), int(alto)), resample=LANCZOS)
        out.draw = ImageDraw.Draw(out.img)
        return out

    def guardar(self, ruta: Path) -> None:
        ruta.parent.mkdir(parents=True, exist_ok=True)
        self.img.save(ruta)


def cuantizar_intensidad(ndotl: float, niveles: int = 3) -> float:
    """Cuantiza iluminacion difusa en 2 o 3 tonos planos nitidos."""
    ndotl = max(0.0, min(1.0, ndotl))
    if niveles <= 2:
        return 0.56 if ndotl < 0.45 else 1.05
    if ndotl < 0.28:
        return 0.46
    if ndotl < 0.68:
        return 0.80
    return 1.08


def proyectar_y_dibujar_malla(
    lienzo: Lienzo,
    vertices: list[tuple[float, float, float]],
    caras: list[tuple],
    *,
    centro_pantalla: tuple[float, float],
    escala: float = 1.0,
    yaw: float = 0.0,
    pitch: float = 0.0,
    roll: float = 0.0,
    traslacion: tuple[float, float, float] = (0.0, 0.0, 0.0),
    fov_px: float = 0.0,
    y_arriba: bool = True,
    dir_luz: tuple[float, float, float] = (-0.65, 0.45, 0.62),
    dir_rim: tuple[float, float, float] = (0.80, 0.20, -0.55),
    color_rim=CIAN_PULSO,
    fuerza_rim: float = 0.45,
    cuantizar_tonos: int = 3,
    orientar_al_frente: bool = False,
    cull_back: bool = False,
    borde_suave: bool = True,
) -> list[tuple[float, float, float]]:
    """Proyecta y dibuja una malla low-poly facetada con algoritmo del pintor.

    Convencion en camara: +X derecha, +Z hacia el espectador, +Y arriba si y_arriba=True.
    Si fov_px > 0 usa proyeccion en perspectiva; si fov_px == 0 usa proyeccion ortografica.
    """
    luz = normalizar(dir_luz)
    rim = normalizar(dir_rim)
    col_rim = a_rgba(color_rim)[:3]
    signo_y = -1.0 if y_arriba else 1.0

    verts_cam: list[tuple[float, float, float]] = []
    verts_2d: list[tuple[float, float]] = []
    for v in vertices:
        vr = rotar_punto(v, yaw=yaw, pitch=pitch, roll=roll)
        vc = (vr[0] + traslacion[0], vr[1] + traslacion[1], vr[2] + traslacion[2])
        verts_cam.append(vc)
        if fov_px > 0.0:
            z_rel = max(0.5, fov_px / max(escala, 1e-4) - vc[2])
            factor = fov_px / z_rel
            sx = centro_pantalla[0] + vc[0] * factor
            sy = centro_pantalla[1] + signo_y * vc[1] * factor
        else:
            sx = centro_pantalla[0] + vc[0] * escala
            sy = centro_pantalla[1] + signo_y * vc[1] * escala
        verts_2d.append((sx, sy))

    dibujables = []
    for cara in caras:
        indices = cara[0]
        color_base = cara[1]
        opts = cara[2] if len(cara) > 2 and isinstance(cara[2], dict) else {}

        pts_c = [verts_cam[i] for i in indices]
        pts_p = [verts_2d[i] for i in indices]
        z_media = sum(p[2] for p in pts_c) / len(pts_c)

        a_v = (pts_c[1][0] - pts_c[0][0], pts_c[1][1] - pts_c[0][1], pts_c[1][2] - pts_c[0][2])
        b_v = (pts_c[2][0] - pts_c[0][0], pts_c[2][1] - pts_c[0][1], pts_c[2][2] - pts_c[0][2])
        normal = normalizar(cruz3(a_v, b_v))

        if orientar_al_frente and normal[2] < 0.0:
            normal = (-normal[0], -normal[1], -normal[2])
        if cull_back and normal[2] <= -0.02:
            continue

        if opts.get('emisivo', False):
            col_final = a_rgba(color_base, opts.get('alfa', 255))
        else:
            ndotl = dot3(normal, luz)
            factor_luz = cuantizar_intensidad(ndotl, niveles=cuantizar_tonos)
            col_somb = escalar_color(color_base, factor_luz)

            rim_local = opts.get('fuerza_rim', fuerza_rim)
            if rim_local > 0.0:
                rasante = max(0.0, 1.0 - abs(normal[2]))
                dir_r = max(0.0, dot3(normal, rim))
                # Rim nítido en caras de borde
                intensidad_rim = (rasante ** 1.35) * (0.35 + 0.65 * dir_r) * rim_local
                if intensidad_rim > 0.14:
                    col_somb = mezclar(col_somb, col_rim, min(0.75, intensidad_rim))

            col_final = (col_somb[0], col_somb[1], col_somb[2], sujetar_byte(opts.get('alfa', 255)))

        borde_cara = opts.get('borde', None)
        if borde_cara is None and borde_suave and col_final[3] == 255:
            # Sutil borde del mismo tono ligeramente oscurecido evita costuras subpixel
            borde_cara = escalar_color(col_final[:3], 0.88)

        dibujables.append((z_media, pts_p, col_final, borde_cara))

    dibujables.sort(key=lambda item: item[0])
    for _, pts_p, col_final, borde_cara in dibujables:
        lienzo.poli(pts_p, col_final, borde=borde_cara, ancho_borde=1)

    return verts_cam


def puntos_octagono(x0: float, y0: float, x1: float, y1: float, chaflan: float) -> list[tuple[float, float]]:
    c = float(chaflan)
    return [
        (x0 + c, y0),
        (x1 - c, y0),
        (x1, y0 + c),
        (x1, y1 - c),
        (x1 - c, y1),
        (x0 + c, y1),
        (x0, y1 - c),
        (x0, y0 + c),
    ]


def aplicar_marco_radio(
    contenido_512: Lienzo,
    color_marco: str,
    *,
    habla: bool = False,
    semilla: int = 1,
) -> Lienzo:
    """Enmarca un retrato 512x512 en pantalla tactica octogonal con alfa 0 fuera del marco."""
    w, h = contenido_512.ancho, contenido_512.alto
    margen = 18
    chaflan = 38
    poly_ext = puntos_octagono(margen, margen, w - margen, h - margen, chaflan)
    poly_int = puntos_octagono(margen + 10, margen + 10, w - margen - 10, h - margen - 10, chaflan - 4)

    # Mascara interior estricta para recortar contenido y mantener alpha=0 por fuera
    mascara_int = Image.new('L', (w, h), 0)
    ImageDraw.Draw(mascara_int).polygon(poly_int, fill=255)

    interior = contenido_512.img.copy()
    arr = np.asarray(interior, dtype=np.uint8).copy()

    # Lineas de escaneo sutiles sobre el retrato (1 cada 6 px en 512 -> 3 px en 256)
    arr[::6, :, :3] = np.clip(arr[::6, :, :3].astype(np.int16) - 10, 0, 255).astype(np.uint8)
    m_arr = np.asarray(mascara_int, dtype=np.uint8)
    arr[:, :, 3] = np.minimum(arr[:, :, 3], m_arr)

    salida = Lienzo(w, h)
    salida.img = Image.fromarray(arr, 'RGBA')
    salida.draw = ImageDraw.Draw(salida.img)

    # Bisel metalico del marco (anillo entre poly_ext y poly_int)
    anillo = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    d_anillo = ImageDraw.Draw(anillo)
    d_anillo.polygon(poly_ext, fill=hex_rgba(GRAFITO_OBSIDIANA, 245))
    d_anillo.polygon(poly_int, fill=(0, 0, 0, 0))
    salida.img.alpha_composite(anillo)
    salida.draw = ImageDraw.Draw(salida.img)

    # Borde luminoso del color del personaje
    col_m = hex_rgb(color_marco)
    col_claro = mezclar(col_m, BLANCO_PURO, 0.35)
    col_osc = escalar_color(col_m, 0.45)

    for i in range(len(poly_ext)):
        p0 = poly_ext[i]
        p1 = poly_ext[(i + 1) % len(poly_ext)]
        salida.linea(p0, p1, (*col_osc, 255), ancho=3)
    for i in range(len(poly_int)):
        p0 = poly_int[i]
        p1 = poly_int[(i + 1) % len(poly_int)]
        salida.linea(p0, p1, (*col_m, 235), ancho=3)

    # Escuadras tacticas brillantes en las 4 esquinas
    escuadras = [
        [(margen - 2, margen + chaflan + 22), (margen - 2, margen + chaflan), (margen + chaflan, margen - 2), (margen + chaflan + 22, margen - 2)],
        [(w - margen - chaflan - 22, margen - 2), (w - margen - chaflan, margen - 2), (w - margen + 2, margen + chaflan), (w - margen + 2, margen + chaflan + 22)],
        [(w - margen + 2, h - margen - chaflan - 22), (w - margen + 2, h - margen - chaflan), (w - margen - chaflan, h - margen + 2), (w - margen - chaflan - 22, h - margen + 2)],
        [(margen + chaflan + 22, h - margen + 2), (margen + chaflan, h - margen + 2), (margen - 2, h - margen - chaflan), (margen - 2, h - margen - chaflan - 22)],
    ]
    for esc in escuadras:
        salida.polilinea(esc, (*col_claro, 255), ancho=5)

    # Indicador superior de canal de radio
    salida.rect(w // 2 - 44, margen - 2, w // 2 + 44, margen + 14, hex_rgba(AZUL_NOCHE, 250), borde=(*col_m, 255), ancho_borde=2)
    led_col = (*col_claro, 255) if habla else (*escalar_color(col_m, 0.55), 255)
    salida.elipse_poli(w // 2 - 26, margen + 6, 4.5, 4.5, led_col, lados=8)
    for k in range(4):
        bx = w // 2 - 10 + k * 11
        bh = 7 if (habla and k % 2 == 0) else 4
        salida.rect(bx, margen + 6 - bh // 2, bx + 6, margen + 6 + bh // 2, (*col_m, 230) if habla else (*col_osc, 210))

    # Franja inferior de onda de voz cuando habla=True
    if habla:
        barra_x0 = w // 2 - 96
        barra_y = h - margen - 24
        salida.rect(barra_x0 - 8, barra_y - 12, barra_x0 + 200, barra_y + 12, hex_rgba(AZUL_NOCHE, 215), borde=(*col_m, 220), ancho_borde=2)
        rng = np.random.default_rng(semilla + 901)
        alturas = rng.integers(4, 18, size=18)
        brillo = Lienzo(w, h)
        for idx, alt in enumerate(alturas):
            x = barra_x0 + idx * 11
            y_top = barra_y - int(alt) // 2
            y_bot = barra_y + int(alt) // 2 + 1
            col_barra = (*col_claro, 255) if alt >= 12 else (*col_m, 240)
            salida.rect(x, y_top, x + 6, y_bot, col_barra)
            if alt >= 12:
                brillo.rect(x, y_top, x + 6, y_bot, (*col_m, 200))
        salida.agregar_brillo(brillo, radio=4.0, intensidad=0.75)
    else:
        # Linea de reposo discreta en la base
        salida.rect(w // 2 - 64, h - margen - 11, w // 2 + 64, h - margen - 5, hex_rgba(AZUL_NOCHE, 230), borde=(*col_osc, 220), ancho_borde=2)
        salida.linea((w // 2 - 48, h - margen - 8), (w // 2 + 48, h - margen - 8), (*col_m, 160), ancho=2)

    return salida

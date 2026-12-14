"""Verifica tamanos, canal alfa y diferencias de todo el arte 2D y genera docs/arte/contacto.png.

Uso: python tools/arte/verificar_arte.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

AQUI = Path(__file__).resolve().parent
if str(AQUI) not in sys.path:
    sys.path.insert(0, str(AQUI))

from comun import (  # noqa: E402
    AZUL_NOCHE,
    BLANCO_PURO,
    CIAN_PULSO,
    DIR_DOCS_ARTE,
    DIR_RETRATOS,
    DIR_UI,
    LANCZOS,
    configurar_stdout,
    hex_rgba,
)

PERSONAJES = ['mateo', 'clara', 'krane', 'mendez', 'abaco', 'piloto_rescatado']
TAMANOS_ICO_ESPERADOS = {(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)}


def _tablero_alfa(w: int, h: int, cuadro: int = 12) -> Image.Image:
    """Patron ajedrezado sutil para visualizar transparencia en la hoja de contacto."""
    ys, xs = np.indices((h, w))
    par = ((xs // cuadro) + (ys // cuadro)) % 2 == 0
    arr = np.empty((h, w, 4), dtype=np.uint8)
    arr[par] = (24, 34, 52, 255)
    arr[~par] = (16, 24, 38, 255)
    return Image.fromarray(arr, 'RGBA')


def _pegar_con_tablero(base: Image.Image, src: Image.Image, pos: tuple[int, int], tam: tuple[int, int]) -> None:
    esc = src.convert('RGBA').resize(tam, resample=LANCZOS)
    fondo = _tablero_alfa(tam[0], tam[1])
    fondo.alpha_composite(esc)
    base.alpha_composite(fondo, pos)


def verificar() -> tuple[list[str], list[str]]:
    ok_msgs: list[str] = []
    errores: list[str] = []

    def check_png(ruta: Path, tam_esperado: tuple[int, int], debe_tener_transparencia: bool) -> Image.Image | None:
        if not ruta.exists():
            errores.append(f'FALTA {ruta}')
            return None
        with Image.open(ruta) as im:
            im.load()
            img = im.copy()
        if img.size != tam_esperado:
            errores.append(f'{ruta.name}: tamano {img.size} != {tam_esperado}')
        if img.mode != 'RGBA':
            errores.append(f'{ruta.name}: modo {img.mode} != RGBA')
            return img
        alfa = np.asarray(img, dtype=np.uint8)[:, :, 3]
        min_a, max_a = int(alfa.min()), int(alfa.max())
        if debe_tener_transparencia:
            if min_a != 0 or max_a < 250:
                errores.append(f'{ruta.name}: alfa esperado transparente+opaco, obtenido min={min_a} max={max_a}')
        else:
            if min_a != 255:
                errores.append(f'{ruta.name}: alfa esperado opaco 255, obtenido min={min_a}')
        ok_msgs.append(f'OK {ruta.name} ({img.size[0]}x{img.size[1]} {img.mode}, alfa [{min_a}..{max_a}])')
        return img

    retratos_imgs: dict[str, tuple[Image.Image | None, Image.Image | None]] = {}
    for p in PERSONAJES:
        r_norm = check_png(DIR_RETRATOS / f'{p}.png', (256, 256), debe_tener_transparencia=True)
        r_habla = check_png(DIR_RETRATOS / f'{p}_habla.png', (256, 256), debe_tener_transparencia=True)
        if r_norm is not None and r_habla is not None:
            diff = np.abs(np.asarray(r_norm, dtype=np.int16) - np.asarray(r_habla, dtype=np.int16)).mean()
            if diff < 0.5:
                errores.append(f'{p}: variante _habla casi identica a normal (diff={diff:.2f})')
        retratos_imgs[p] = (r_norm, r_habla)
        # Fase 11: variantes de expresión (alerta, herido), cada una con su _habla y distinta de la normal.
        for expr in ('alerta', 'herido'):
            for suf in ('', '_habla'):
                r_e = check_png(DIR_RETRATOS / f'{p}_{expr}{suf}.png', (256, 256), debe_tener_transparencia=True)
                base = r_norm if suf == '' else r_habla
                if r_e is not None and base is not None:
                    diff_e = np.abs(np.asarray(r_e, dtype=np.int16) - np.asarray(base, dtype=np.int16)).mean()
                    if diff_e < 1.0:
                        errores.append(f'{p}_{expr}{suf}: casi idéntica a la normal (diff={diff_e:.2f})')

    icono_img = check_png(DIR_UI / 'icono.png', (256, 256), debe_tener_transparencia=True)
    logo_img = check_png(DIR_UI / 'logo.png', (1600, 400), debe_tener_transparencia=True)
    portada_img = check_png(DIR_UI / 'portada.png', (1920, 1080), debe_tener_transparencia=False)
    menu_img = check_png(DIR_UI / 'fondo_menu.png', (1920, 1080), debe_tener_transparencia=False)

    ruta_ico = DIR_UI / 'icono.ico'
    if not ruta_ico.exists():
        errores.append(f'FALTA {ruta_ico}')
    else:
        with Image.open(ruta_ico) as ico:
            tamanos = set(ico.info.get('sizes', set()))
        if not TAMANOS_ICO_ESPERADOS.issubset(tamanos):
            errores.append(f'icono.ico: faltan tamanos {sorted(TAMANOS_ICO_ESPERADOS - tamanos)}')
        else:
            ok_msgs.append(f'OK icono.ico (tamanos={sorted(tamanos)})')

    # Construir hoja de contacto docs/arte/contacto.png
    W, H = 1600, 1340
    contacto = Image.new('RGBA', (W, H), hex_rgba(AZUL_NOCHE, 255))
    d = ImageDraw.Draw(contacto)
    fuente = ImageFont.load_default()
    col_txt = hex_rgba(BLANCO_PURO, 255)
    col_cian = hex_rgba(CIAN_PULSO, 255)

    d.text((32, 20), 'VECTOR ZERO — HOJA DE CONTACTO ARTE 2D (LOW-POLY POR CODIGO)', fill=col_cian, font=fuente)

    # Fila 1 y 2: Retratos (3 por fila, pareja normal + habla)
    d.text((32, 48), '1. RETRATOS DE RADIO (256x256 -> mini 144x144, normal / habla)', fill=col_txt, font=fuente)
    for i, p in enumerate(PERSONAJES):
        col_i = i % 3
        fila_i = i // 3
        bx = 32 + col_i * 520
        by = 76 + fila_i * 195
        d.text((bx, by), p, fill=col_cian, font=fuente)
        r_n, r_h = retratos_imgs[p]
        if r_n is not None:
            _pegar_con_tablero(contacto, r_n, (bx, by + 18), (144, 144))
        if r_h is not None:
            _pegar_con_tablero(contacto, r_h, (bx + 158, by + 18), (144, 144))

    # Seccion 2: Icono + Logo
    y_s2 = 480
    d.text((32, y_s2), '2. ICONO (256x256 + 64/32/16) Y LOGO (1600x400)', fill=col_txt, font=fuente)
    if icono_img is not None:
        _pegar_con_tablero(contacto, icono_img, (32, y_s2 + 28), (160, 160))
        _pegar_con_tablero(contacto, icono_img, (212, y_s2 + 28), (64, 64))
        _pegar_con_tablero(contacto, icono_img, (212, y_s2 + 104), (32, 32))
        _pegar_con_tablero(contacto, icono_img, (256, y_s2 + 104), (16, 16))
    if logo_img is not None:
        _pegar_con_tablero(contacto, logo_img, (340, y_s2 + 24), (1200, 300))

    # Seccion 3: Portada y Fondo Menu
    y_s3 = 835
    d.text((32, y_s3), '3. PORTADA (1920x1080) Y FONDO MENU SIN TEXTO (1920x1080)', fill=col_txt, font=fuente)
    if portada_img is not None:
        _pegar_con_tablero(contacto, portada_img, (32, y_s3 + 28), (750, 422))
    if menu_img is not None:
        _pegar_con_tablero(contacto, menu_img, (814, y_s3 + 28), (750, 422))

    DIR_DOCS_ARTE.mkdir(parents=True, exist_ok=True)
    ruta_contacto = DIR_DOCS_ARTE / 'contacto.png'
    contacto.save(ruta_contacto)
    ok_msgs.append(f'OK {ruta_contacto} ({W}x{H} RGBA)')

    return ok_msgs, errores


def main() -> int:
    configurar_stdout()
    ok_msgs, errores = verificar()
    for m in ok_msgs:
        print(m)
    if errores:
        print('\nERRORES:')
        for e in errores:
            print('  -', e)
        return 1
    print('\nVerificacion de arte 2D: TODO OK.')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

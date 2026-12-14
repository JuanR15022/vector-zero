"""Genera las cápsulas de la página de Steam de VECTOR ZERO en store/capsulas/ (reproducible, sin azar).

Uso:  python tools/store/generar_capsulas.py [--solo=header,vertical]

Solo usa arte que ya está en el repo: assets/ui/portada.png (arte de la portada, con el logo ya pintado arriba a la
izquierda) y assets/ui/logo.png (logo con transparencia). Cada cápsula es un recorte de la portada con un degradado
oscuro donde va el logo. Requiere Pillow (el mismo que usa tools/arte/*.py).

Tamaños (px) vigentes en Steamworks según nuestra información; confirmar en Steamworks antes de subirlas, porque Valve
los puede cambiar: ver docs/STEAM.md.
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

RAIZ = Path(__file__).resolve().parents[2]
PORTADA = RAIZ / 'assets' / 'ui' / 'portada.png'
LOGO = RAIZ / 'assets' / 'ui' / 'logo.png'
SALIDA = RAIZ / 'store' / 'capsulas'

LANCZOS = getattr(Image, 'Resampling', Image).LANCZOS

AZUL_NOCHE = (5, 9, 18)

# nombre: (ancho, alto, recorte de la portada (x0, y0, x1, y1) o None, ancho del logo o None, posición del logo)
# Posición del logo: 'izq' (centrado en vertical, margen izquierdo), 'arriba' (centrado arriba), 'tira' (como 'arriba' pero
# con la escena de la portada completa en una tira abajo, para formatos verticales) o None.
CAPSULAS = {
    # Banner de la página y de las listas (header capsule).
    'header_920x430': (920, 430, (430, 270, 1920, 975), 470, 'izq'),
    # Cápsula pequeña de las listas y búsquedas.
    'small_462x174': (462, 174, (330, 330, 1920, 960), 250, 'izq'),
    # Cápsula principal de la portada de la tienda (el logo ya va en la portada: sin superponerlo).
    'main_1232x706': (1232, 706, (0, 0, 1920, 1100), None, None),
    # Cápsula vertical de la página (promociones).
    'vertical_748x896': (748, 896, (960, 0, 1920, 1150), 560, 'tira'),
    # Cápsula de la biblioteca (600x900) y fondo de la página de la biblioteca (hero).
    'library_600x900': (600, 900, (1080, 0, 1810, 1095), 470, 'tira'),
    'library_hero_3840x1240': (3840, 1240, (0, 340, 1920, 340 + 620), None, None),
}

LOGO_TRANSPARENTE = ('logo_1280x720', 1280, 720)


def recortar_cubriendo(img: Image.Image, caja: tuple, ancho: int, alto: int) -> Image.Image:
    """Recorta `caja` de img y la escala para cubrir ancho x alto (recortando lo que sobre, centrado)."""
    x0, y0, x1, y1 = caja
    x1 = min(x1, img.width)
    y1 = min(y1, img.height)
    parte = img.crop((x0, y0, x1, y1))
    escala = max(ancho / parte.width, alto / parte.height)
    nuevo = (round(parte.width * escala), round(parte.height * escala))
    parte = parte.resize(nuevo, LANCZOS)
    izq = (parte.width - ancho) // 2
    arr = (parte.height - alto) // 2
    return parte.crop((izq, arr, izq + ancho, arr + alto))


def degradado(ancho: int, alto: int, horizontal: bool, fuerza: float) -> Image.Image:
    """Capa RGBA azul noche: opaca (según `fuerza`) en el origen y transparente al otro lado."""
    base = Image.linear_gradient('L')  # 256x256: negro arriba, blanco abajo
    if horizontal:
        base = base.rotate(90, expand=True)  # blanco a la izquierda
    else:
        base = base.transpose(Image.FLIP_TOP_BOTTOM)  # blanco arriba
    base = base.resize((ancho, alto), LANCZOS)
    alfa = base.point(lambda v: round(v * fuerza))
    capa = Image.new('RGBA', (ancho, alto), AZUL_NOCHE + (0,))
    capa.putalpha(alfa)
    return capa


def logo_escalado(ancho: int) -> Image.Image:
    logo = Image.open(LOGO).convert('RGBA')
    return logo.resize((ancho, round(logo.height * ancho / logo.width)), LANCZOS)


# Región de la portada que se ve en la tira de los formatos verticales (nave, escuadrón enemigo y planeta).
CAJA_TIRA = (330, 330, 1920, 1080)


def lienzo_tira(portada: Image.Image, caja: tuple, ancho: int, alto: int) -> Image.Image:
    """Fondo = recorte de la portada desenfocado y oscurecido; abajo, la escena completa fundida con el fondo."""
    fondo = recortar_cubriendo(portada, caja, ancho, alto).convert('RGB')
    fondo = ImageEnhance.Brightness(fondo.filter(ImageFilter.GaussianBlur(8))).enhance(0.5).convert('RGBA')
    escena = recortar_cubriendo(portada, CAJA_TIRA, ancho, round(ancho * (CAJA_TIRA[3] - CAJA_TIRA[1]) / (CAJA_TIRA[2] - CAJA_TIRA[0]))).convert('RGBA')
    mascara = Image.linear_gradient('L').resize((ancho, escena.height), LANCZOS)  # transparente arriba, opaca abajo
    mascara = mascara.point(lambda v: min(255, round(v * 2.2)))
    escena.putalpha(mascara)
    fondo.alpha_composite(escena, (0, alto - escena.height))
    return fondo


def componer(nombre: str, ancho: int, alto: int, caja: tuple, ancho_logo, posicion) -> Image.Image:
    portada = Image.open(PORTADA).convert('RGBA')
    if posicion == 'tira':
        lienzo = lienzo_tira(portada, caja, ancho, alto)
    else:
        lienzo = recortar_cubriendo(portada, caja, ancho, alto)
    if ancho_logo is None:
        return lienzo.convert('RGB')
    if posicion == 'izq':
        lienzo = Image.alpha_composite(lienzo, degradado(ancho, alto, True, 0.78))
    else:
        lienzo = Image.alpha_composite(lienzo, degradado(ancho, alto, False, 0.55 if posicion == 'tira' else 0.8))
    logo = logo_escalado(ancho_logo)
    if posicion == 'izq':
        x = round(alto * 0.06)
        y = (alto - logo.height) // 2
    else:
        x = (ancho - logo.width) // 2
        y = round(alto * 0.06)
    lienzo.alpha_composite(logo, (x, y))
    return lienzo.convert('RGB')


def logo_sobre_transparente(ancho: int, alto: int) -> Image.Image:
    """Logo de la biblioteca: PNG con transparencia, logo centrado y a lo ancho casi completo."""
    lienzo = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    logo = logo_escalado(round(ancho * 0.94))
    lienzo.alpha_composite(logo, ((ancho - logo.width) // 2, (alto - logo.height) // 2))
    return lienzo


def main() -> int:
    solo = None
    for a in sys.argv[1:]:
        if a.startswith('--solo='):
            solo = set(a.split('=', 1)[1].split(','))
    if not PORTADA.exists() or not LOGO.exists():
        print('Faltan assets/ui/portada.png o assets/ui/logo.png', file=sys.stderr)
        return 1
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (ancho, alto, caja, ancho_logo, posicion) in CAPSULAS.items():
        if solo and nombre.split('_')[0] not in solo and nombre not in solo:
            continue
        img = componer(nombre, ancho, alto, caja, ancho_logo, posicion)
        assert img.size == (ancho, alto), (nombre, img.size)
        img.save(SALIDA / (nombre + '.png'), optimize=True)
        print('OK', nombre + '.png', img.size)
    nombre, ancho, alto = LOGO_TRANSPARENTE
    if not solo or 'logo' in solo or nombre in solo:
        img = logo_sobre_transparente(ancho, alto)
        img.save(SALIDA / (nombre + '.png'), optimize=True)
        print('OK', nombre + '.png', img.size)
    return 0


if __name__ == '__main__':
    sys.exit(main())

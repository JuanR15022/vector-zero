"""Genera glifos monocromos de mando sin recursos externos."""

from pathlib import Path


DESTINO = Path(__file__).resolve().parents[2] / "assets" / "ui" / "iconos"
GLIFOS = {
    "ps_cruz": '<path d="m9 9 14 14M23 9 9 23"/>',
    "ps_circulo": '<circle cx="16" cy="16" r="8"/>',
    "ps_cuadrado": '<rect x="9" y="9" width="14" height="14" rx="1"/>',
    "ps_triangulo": '<path d="m16 8 9 15H7z"/>',
    "pad_a": '<path d="m10 23 6-14 6 14m-10-5h8"/>',
    "pad_b": '<path d="M11 23V9h5c6 0 6 7 0 7h-5m5 0c7 0 7 7 0 7h-5"/>',
    "pad_x": '<path d="m10 9 12 14M22 9 10 23"/>',
    "pad_y": '<path d="m10 9 6 8 6-8m-6 8v6"/>',
}


def generar() -> None:
    DESTINO.mkdir(parents=True, exist_ok=True)
    for nombre, figura in GLIFOS.items():
        contenido = (
            '<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" '
            'viewBox="0 0 32 32">\n'
            '<circle cx="16" cy="16" r="14" fill="#13253c" stroke="#91d9fa"/>\n'
            '<g fill="none" stroke="#ecf8ff" stroke-width="2" '
            f'stroke-linecap="round" stroke-linejoin="round">{figura}</g>\n'
            '</svg>\n'
        )
        (DESTINO / f"{nombre}.svg").write_text(contenido, encoding="utf-8")


if __name__ == "__main__":
    generar()

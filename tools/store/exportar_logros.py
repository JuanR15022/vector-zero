"""Lista los logros del juego para darlos de alta en Steamworks: store/logros_steamworks.md (y .csv).

Uso:  python tools/store/exportar_logros.py

Lee src/datos/logros.gd (ids, ocultos) e i18n/textos.csv (nombre y descripción es/en). El id es el "API Name" que hay que
escribir en Steamworks tal cual (MAYÚSCULAS y guion bajo). Solo usa la biblioteca estándar de Python.
"""
import csv
import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DATOS = RAIZ / 'src' / 'datos' / 'logros.gd'
TEXTOS = RAIZ / 'i18n' / 'textos.csv'
SALIDA_MD = RAIZ / 'store' / 'logros_steamworks.md'
SALIDA_CSV = RAIZ / 'store' / 'logros_steamworks.csv'

PATRON = re.compile(r'\{"id": &"([A-Z0-9_]+)", "cat": &"([a-z_]+)", .*?"oculto": (true|false)')


def cargar_textos() -> dict:
    textos = {}
    with open(TEXTOS, encoding='utf-8', newline='') as f:
        for fila in csv.reader(f):
            if len(fila) >= 3 and fila[0] != 'keys':
                textos[fila[0]] = (fila[1], fila[2])
    return textos


def main() -> int:
    textos = cargar_textos()
    logros = PATRON.findall(DATOS.read_text(encoding='utf-8'))
    if not logros:
        print('No se encontraron logros en', DATOS, file=sys.stderr)
        return 1
    filas = []
    for id_, cat, oculto in logros:
        nombre = textos['LOGRO_%s_N' % id_]
        desc = textos['LOGRO_%s_D' % id_]
        filas.append((id_, cat, oculto == 'true', nombre[0], desc[0], nombre[1], desc[1]))
    with open(SALIDA_CSV, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f)
        w.writerow(['api_name', 'categoria', 'oculto', 'nombre_es', 'descripcion_es', 'nombre_en', 'descripcion_en'])
        w.writerows(filas)
    lineas = [
        '# Logros para Steamworks',
        '',
        'Generado con `python tools/store/exportar_logros.py`; no editar a mano. El **API Name** es el id del juego y debe',
        'escribirse igual en Steamworks. Los iconos (conseguido y bloqueado) están pendientes: ver `docs/STEAM.md`.',
        '',
        '| API Name | Categoría | Oculto | Nombre (es) | Descripción (es) | Name (en) | Description (en) |',
        '|---|---|---|---|---|---|---|',
    ]
    for f in filas:
        lineas.append('| `%s` | %s | %s | %s | %s | %s | %s |' % (f[0], f[1], 'sí' if f[2] else 'no', f[3], f[4], f[5], f[6]))
    SALIDA_MD.write_text('\n'.join(lineas) + '\n', encoding='utf-8', newline='\n')
    print('OK', len(filas), 'logros ->', SALIDA_MD.name, 'y', SALIDA_CSV.name)
    return 0


if __name__ == '__main__':
    sys.exit(main())

"""v1.6 · Muestra comparativa de 10 líneas con ElevenLabs (mismas 10 líneas que docs/muestra-voces/ de Kokoro).

Genera las 10 líneas de Clara y Mateo (hangar M1, cierre M1 y radio M1) usando el flujo real de
generar_voces.py --motor=elevenlabs (con dirección actoral, tomas, caché por hash, presupuesto y mezcla),
las guarda en docs/muestra-voces/NN_<clave>_elevenlabs.ogg y mide los 3 motores en MEDIDAS_COMPARATIVA.md.

Uso (desde la raíz):
    py -3.13 -X utf8 tools/voces/muestra_elevenlabs.py [--sin-red] [--tope=N] [--modelo=ID] [--instalar-muestra]

--instalar-muestra copia la muestra a assets/voces/muestra_v16/ (el juego la oye con `-- --voces=elevenlabs`); la de
Kokoro sigue intacta en muestra_v15/ (`-- --voces=muestra`), así las dos se pueden comparar jugando.
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
import tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DIR_VOCES = Path(__file__).resolve().parent
sys.path.insert(0, str(DIR_VOCES))
import elevenlabs as el  # noqa: E402
import generar_voces as gv  # noqa: E402
import medir  # noqa: E402
import motor_elevenlabs as mel  # noqa: E402

CLAVES = [
    "HANGAR_M1_01",
    "HANGAR_M1_02",
    "HANGAR_M1_03",
    "HANGAR_M1_04",
    "CIERRE_M1_01",
    "CIERRE_M1_02",
    "CIERRE_M1_04",
    "RADIO_M1_002",
    "RADIO_M1_003",
    "RADIO_M1_006",
]


def _fmt_triple(a: dict | None, b: dict | None, c: dict | None, campo: str, fmt: str = "{:.2f}") -> str:
    def uno(d: dict | None) -> str:
        return fmt.format(d[campo]) if d and campo in d else "—"
    return f"{uno(a)} / {uno(b)} / {uno(c)}"


def escribir_comparativa(salida_docs: Path, filas: list[tuple[int, str, str, str, dict | None, dict | None, dict | None]]) -> Path:
    lineas = [
        "# Comparativa de muestra de voces (v1.6: Piper / Kokoro / ElevenLabs)",
        "",
        "Generado por `tools/voces/muestra_elevenlabs.py`. Las cifras son objetivas; **el veredicto final es de oído en el juego**.",
        "",
        "| # | Clave | Personaje | Tipo | Duración P/K/E (s) | RMS hablado P/K/E (dB) | Pico P/K/E (dB) | Banda 95 % P/K/E (Hz) | Variación tono P/K/E (st) | Pausa máx P/K/E (s) | Recortes P/K/E |",
        "|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for n, clave, personaje, tipo, p, k, e in filas:
        rec = "/".join(str(d.get("muestras_recortadas", 0)) if d else "—" for d in (p, k, e))
        lineas.append(
            f"| {n} | {clave} | {personaje} | {tipo} | "
            f"{_fmt_triple(p, k, e, 'duracion')} | "
            f"{_fmt_triple(p, k, e, 'rms_hablado_db', '{:.1f}')} | "
            f"{_fmt_triple(p, k, e, 'pico_db', '{:.1f}')} | "
            f"{_fmt_triple(p, k, e, 'ancho_banda_hz', '{:.0f}')} | "
            f"{_fmt_triple(p, k, e, 'f0_dispersion_st')} | "
            f"{_fmt_triple(p, k, e, 'pausa_max')} | {rec} |"
        )
    destino = salida_docs / "MEDIDAS_COMPARATIVA.md"
    destino.write_text("\n".join(lineas) + "\n", encoding="utf-8")
    return destino


def main(argumentos: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Compara la muestra de voces de VECTOR ZERO.", allow_abbrev=False)
    parser.add_argument("--sin-red", action="store_true")
    parser.add_argument("--instalar-muestra", action="store_true")
    parser.add_argument("--tope", type=el.argumento_tope)
    parser.add_argument("--modelo", type=el.argumento_no_vacio)
    parser.add_argument("--lote", type=el.argumento_no_vacio, default="muestra_elevenlabs")
    parser.add_argument("--salida-docs", type=el.argumento_no_vacio)
    parser.add_argument("--salida-juego", type=el.argumento_no_vacio)
    try:
        opciones = parser.parse_args(argumentos)
        if opciones.salida_juego and not opciones.instalar_muestra:
            parser.error("--salida-juego requiere --instalar-muestra")
    except SystemExit as e:
        return int(e.code)
    try:
        return _main(opciones)
    except (el.ErrorElevenLabs, OSError, ValueError) as e:
        print(f"No se pudo generar la muestra: {e}")
        return 1


def _main(opciones: argparse.Namespace) -> int:
    instalar_muestra = opciones.instalar_muestra
    salida_docs = Path(opciones.salida_docs) if opciones.salida_docs else RAIZ / "docs" / "muestra-voces"
    salida_juego = Path(opciones.salida_juego) if opciones.salida_juego else RAIZ / "assets" / "voces" / "muestra_v16"
    config = json.loads(gv.CONFIG.read_text(encoding="utf-8"))
    cfg_el = mel.cargar()
    if opciones.modelo:
        cfg_el = dict(cfg_el, modelo_forzado=opciones.modelo)

    faltantes = [n for n in ("clara", "mateo") if mel.personaje(cfg_el, n) is None]
    if faltantes:
        print(f"Falta voice_id en {', '.join(faltantes)}: corre primero casting_elevenlabs.py.")
        return 1

    cliente = el.Cliente(sin_red=opciones.sin_red)
    if not cliente.hay_clave() and not cliente.sin_red:
        print(f"Falta {el.NOMBRE_CLAVE} en el entorno de usuario (Juan: setx {el.NOMBRE_CLAVE} \"...\"). No se generó nada.")
        return 1

    textos = gv.leer_textos()
    lineas = gv.descubrir(textos, config)
    elegidas = mel.cargar_tomas()

    salida_docs.mkdir(parents=True, exist_ok=True)
    if instalar_muestra:
        salida_juego.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="vz_muestra_el_") as tmp:
        base_tmp = Path(tmp)
        dir_gen = base_tmp / "gen"
        dir_gen.mkdir()
        dir_wavs = base_tmp / "wavs"
        dir_wavs.mkdir()
        trabajos: list[dict] = []
        for clave in CLAVES:
            if clave not in lineas:
                print(f"Falta la clave {clave} en el descubrimiento de líneas.")
                return 1
            info = dict(lineas[clave])
            personaje = info["personaje"]
            pel = mel.personaje(cfg_el, personaje)
            if pel is None:
                print(f"Personaje {personaje} sin configuración de ElevenLabs.")
                return 1
            ajustes = config["personajes"][personaje]
            filtro_id = str(pel.get("filtro_cine" if info["tipo"] == "cine" else "filtro_radio",
                                    ajustes["filtro_cine"] if info["tipo"] == "cine" else ajustes["filtro_radio"]))
            texto_voz = mel.texto_dicho(cfg_el, config, clave, textos[clave], gv)
            n_tomas = mel.tomas_de(cfg_el, clave, personaje, info["tipo"])
            elegida = int(elegidas.get(clave, 0))
            trabajos.append({
                "clave": clave,
                "personaje": personaje,
                "tipo": info["tipo"],
                "origen": info["origen"],
                "el": pel,
                "tomas": n_tomas,
                "elegida": elegida,
                "texto_voz": texto_voz,
                "hash": mel.hash_linea(texto_voz, personaje, info["tipo"], pel, filtro_id, n_tomas, elegida, cfg_el, config),
                "archivo": dir_gen / f"{clave.lower()}.ogg",
                "ajustes": ajustes,
                "filtro": filtro_id,
            })

        indice_tmp: dict = {}
        rc = mel.generar(trabajos, config, cfg_el, cliente, gv, medir, dir_gen, indice_tmp, dir_wavs,
                         opciones.lote, opciones.tope)
        if rc != 0:
            return rc

        filas = []
        # La columna "actual" es la versión anterior (Piper): un catálogo ya generado con ElevenLabs no vale como tal.
        indice_cat: dict = json.loads(gv.INDICE.read_text(encoding="utf-8")) if gv.INDICE.exists() else {}
        for n, t in enumerate(trabajos, 1):
            clave = t["clave"]
            ogg_el = salida_docs / f"{n:02d}_{clave.lower()}_elevenlabs.ogg"
            shutil.copy2(t["archivo"], ogg_el)
            if instalar_muestra:
                shutil.copy2(t["archivo"], salida_juego / f"{clave.lower()}.ogg")

            ogg_actual = salida_docs / f"{n:02d}_{clave.lower()}_actual.ogg"
            if not ogg_actual.exists():
                cat_ogg = RAIZ / config["salida"] / f"{clave.lower()}.ogg"
                if cat_ogg.exists() and indice_cat.get(clave, {}).get("motor") != "elevenlabs":
                    ogg_actual = cat_ogg
            ogg_kokoro = salida_docs / f"{n:02d}_{clave.lower()}_nueva.ogg"

            m_actual = medir.medir(str(ogg_actual)) if ogg_actual.exists() else None
            m_kokoro = medir.medir(str(ogg_kokoro)) if ogg_kokoro.exists() else None
            m_el = medir.medir(str(ogg_el))
            filas.append((n, clave, t["personaje"], t["tipo"], m_actual, m_kokoro, m_el))

    comp = escribir_comparativa(salida_docs, filas)
    print(f"Muestra ElevenLabs lista ({len(filas)} líneas) -> {comp}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

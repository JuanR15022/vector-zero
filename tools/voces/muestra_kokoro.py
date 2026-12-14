"""v1.5 · Muestra de voces con Kokoro (TTS local, Apache-2.0): 10 líneas de Clara y Mateo de la Misión 1 (escena de
hangar, cierre y radio), mejor dirigidas y mezcladas, para comparar con las actuales (Piper). No toca el catálogo.

Uso (desde la raíz, con el Python de tools/kokoro):
    tools/kokoro/venv/Scripts/python.exe -X utf8 tools/voces/muestra_kokoro.py

Escribe:
- assets/voces/muestra_v15/<clave>.ogg  (lo que carga el juego con `-- --voces=muestra`)
- docs/muestra-voces/NN_<clave>_actual.ogg y _nueva.ogg  (parejas para oír sueltas) + MEDIDAS.md

Dirección (por línea): qué se DICE para que la entonación caiga donde debe (comas, puntos suspensivos; el subtítulo
no cambia), velocidad y pausas entre frases. Mezcla: misma cadena y mismo nivel hablado que el catálogo
(generar_voces.procesar, −18 dB ponderado), con filtros más limpios (más banda, menos saturación y estática) y Ogg a
24 kHz calidad 5 (el catálogo va a 22 kHz calidad 2).
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generar_voces as gv  # noqa: E402
import medir  # noqa: E402

DIR_KOKORO = RAIZ / "tools" / "kokoro"
SALIDA_JUEGO = RAIZ / "assets" / "voces" / "muestra_v15"
SALIDA_DOCS = RAIZ / "docs" / "muestra-voces"
ACTUALES = RAIZ / "assets" / "voces" / "es"
SR = 24000

VOCES = {"clara": "ef_dora", "mateo": "em_alex"}
FILTROS = {
    "cine": {"hp": 70, "lp": 11000, "orden": 2, "umbral_db": -22, "razon": 2.2, "saturacion": 1, "estatica_db": 0,
             "chasquido_db": 0, "presencia_db": 1.5},
    "radio": {"hp": 260, "lp": 5200, "orden": 3, "umbral_db": -24, "razon": 3, "saturacion": 1.2, "estatica_db": -50,
              "chasquido_db": -28, "presencia_db": 3.0},
}
PAUSAS = {"frase": 0.34, "exclamacion": 0.28, "suspensivos": 0.5, "max_interna": 0.36, "factor_radio": 0.75}

# clave, personaje, tipo, velocidad, lo que se dice (None = el texto de pantalla normalizado)
LINEAS = [
    ("HANGAR_M1_01", "clara", "cine", 0.98, "Te arreglé el ala. Y le pinté una raya... para la suerte."),
    ("HANGAR_M1_02", "mateo", "cine", 0.95, "Clara... ¿quién diseñó el núcleo del Albatros?"),
    ("HANGAR_M1_03", "clara", "cine", 1.0, "Ni idea. Llegó sellado, con orden de no abrirlo. Méndez firmó la entrega."),
    ("HANGAR_M1_04", "mateo", "cine", 0.93, "Entonces, le preguntaré a Méndez."),
    ("CIERRE_M1_01", "clara", "cine", 1.02, "Taladro ka siete, abajo. Y los mineros, a salvo. Nada mal para un estreno."),
    ("CIERRE_M1_02", "mateo", "cine", 0.97, "Clara, esos drones no te miraban a ti. Iban directo a mi motor."),
    ("CIERRE_M1_04", "clara", "cine", 1.0, "¿Oíste eso? Venía de la flota enemiga."),
    ("RADIO_M1_002", "clara", "radio", 1.05, "Primer vuelo real, Mateo. Cuídame el Albatros."),
    ("RADIO_M1_003", "mateo", "radio", 1.05, "Motor fino. Abriendo ruta a Kaelor."),
    ("RADIO_M1_006", "mateo", "radio", 1.1, "¡El rayo partió la roca! ¡Paso!"),
]


def ogg(wav: Path, destino: Path) -> None:
    destino.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-ac", "1", "-ar", str(SR), "-c:a", "libvorbis",
                    "-q:a", "5", "-map_metadata", "-1", str(destino)], check=True)


def main() -> int:
    from kokoro_onnx import Kokoro
    kokoro = Kokoro(str(DIR_KOKORO / "kokoro-v1.0.onnx"), str(DIR_KOKORO / "voices-v1.0.bin"))
    config = json.loads((Path(__file__).resolve().parent / "voces.json").read_text(encoding="utf-8"))
    textos = gv.leer_textos()
    filas = []
    with tempfile.TemporaryDirectory() as tmp:
        temporal = Path(tmp)
        for n, (clave, personaje, tipo, velocidad, dicho) in enumerate(LINEAS, 1):
            texto_voz = dicho or gv.texto_para_voz(textos[clave], config)
            partes = []
            for frase, cierre in gv.partir_frases(texto_voz):
                audio, sr = kokoro.create(frase, voice=VOCES[personaje], speed=velocidad, lang="es")
                x = np.asarray(audio, dtype=np.float64)
                if sr != SR:
                    x = gv.remuestrear(x, SR / sr)
                partes.append((x, cierre))
            factor_pausa = PAUSAS["factor_radio"] if tipo == "radio" else 1.0
            x = gv.unir_frases(partes, SR, PAUSAS, factor_pausa)
            x = gv.procesar(x, SR, FILTROS[tipo], config, zlib.crc32(clave.encode()))
            wav = temporal / (clave.lower() + ".wav")
            gv.escribir_wav(wav, x, SR)
            nueva = medir.medir(str(wav))
            ogg(wav, SALIDA_JUEGO / (clave.lower() + ".ogg"))
            ogg(wav, SALIDA_DOCS / f"{n:02d}_{clave.lower()}_nueva.ogg")
            actual_ogg = ACTUALES / (clave.lower() + ".ogg")
            actual = {}
            if actual_ogg.exists():
                (SALIDA_DOCS / f"{n:02d}_{clave.lower()}_actual.ogg").write_bytes(actual_ogg.read_bytes())
                wav_actual = temporal / (clave.lower() + "_actual.wav")
                subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(actual_ogg), str(wav_actual)], check=True)
                actual = medir.medir(str(wav_actual))
            filas.append((n, clave, personaje, tipo, textos[clave], texto_voz, velocidad, actual, nueva))
            print(f"{clave:14s} {personaje:6s} {nueva['duracion']:5.2f} s  rms {nueva['rms_hablado_db']:6.1f} dB  pico {nueva['pico_db']:5.1f} dB")
    lineas = ["# Medidas de la muestra de voces (v1.5)", "",
              "Generado por `tools/voces/muestra_kokoro.py`. Actual = Piper (catálogo v1.4). Nueva = Kokoro-82M (Apache-2.0).",
              "Las medidas son objetivas (duración, nivel, banda, pausas, variación de tono); **cómo suenan lo decide Juan de oído**.", "",
              "| # | Clave | Personaje | Tipo | Duración actual → nueva (s) | Nivel hablado (dB) | Pico (dB) | Banda 95 % (Hz) | Variación de tono (st) | Pausa más larga (s) | Recortes |",
              "|---|---|---|---|---|---|---|---|---|---|---|"]
    for n, clave, personaje, tipo, _texto, _dicho, _vel, a, b in filas:
        def par(k: str, fmt: str = "{:.2f}") -> str:
            return (fmt.format(a[k]) if a else "—") + " → " + fmt.format(b[k])
        lineas.append(f"| {n} | {clave} | {personaje} | {tipo} | {par('duracion')} | {par('rms_hablado_db', '{:.1f}')} | {par('pico_db', '{:.1f}')} | "
                      f"{par('ancho_banda_hz', '{:.0f}')} | {par('f0_dispersion_st')} | {par('pausa_max')} | {(a['muestras_recortadas'] if a else 0)} → {b['muestras_recortadas']} |")
    lineas += ["", "## Dirección de cada línea (lo que se dice; el subtítulo no cambia)", ""]
    for n, clave, personaje, _tipo, texto, dicho, vel, _a, _b in filas:
        lineas.append(f"{n}. **{clave}** ({personaje}, velocidad {vel}): «{texto}» → se dice «{dicho}»")
    (SALIDA_DOCS / "MEDIDAS.md").write_text("\n".join(lineas) + "\n", encoding="utf-8")
    print("MUESTRA LISTA")
    return 0


if __name__ == "__main__":
    sys.exit(main())

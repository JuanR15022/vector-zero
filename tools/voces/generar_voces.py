"""Genera las voces habladas de VECTOR ZERO con Piper (TTS local) y les aplica el filtro de radio.

Uso (desde la raíz del proyecto):
    py -3.13 tools/voces/generar_voces.py [--solo=PREFIJO[,PREFIJO2]] [--forzar] [--limpiar] [--lista] [--muestras=DIR]

- Descubre TODAS las líneas habladas leyendo el código del juego (no una lista fija): diccionarios con
  "personaje" + "clave" (guion de radio, cinemáticas, poscréditos...), las variantes "tras_final" del guion de radio,
  llamadas Radio.decir(&"personaje", "CLAVE") y los patrones de tools/voces/voces.json para claves calculadas en
  código (briefings, fragmentos de archivo, presas). El texto sale de la columna "es" de i18n/textos.csv.
- Escribe assets/voces/es/<clave en minúsculas>.ogg (mono, 22 kHz, Vorbis calidad moderada).
- Incremental: tools/voces/indice_voces.json guarda un hash por línea (texto, personaje, voz, ajustes y filtro);
  solo se regenera lo que cambió. --forzar regenera todo lo elegido. --limpiar borra los .ogg que ya no son de
  ninguna línea. --lista solo muestra las líneas encontradas.
- Piper corre con el Python del venv de tools/piper (ver docs/VOCES.md); este script solo necesita numpy y ffmpeg.
- Informe de medidas (duración, pico, RMS, recorte) en logs/voces_informe.txt.
- Motores: --motor=piper (local) o --motor=elevenlabs (de pago, ver docs/VOCES.md §10). Sin --motor manda "activo" de
  tools/voces/elevenlabs_voces.json. Con elevenlabs, cada personaje con voice_id sale de ElevenLabs (caché por hash,
  presupuesto con 10 % de reserva, registro de créditos) y los demás siguen con Piper. Extras de ese motor:
  --suscripcion (plan, créditos y renovación), --presupuesto (cuánto costaría, sin gastar), --tope=N (créditos máximos
  de este lote), --modelo=ID (fuerza un modelo, p. ej. eleven_multilingual_v2), --sin-red (solo lo que ya está en la
  caché), --lote=NOMBRE (nombre en el registro de créditos).
"""
from __future__ import annotations

import argparse
import csv
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import wave
import zlib
from pathlib import Path

import numpy as np

RAIZ = Path(__file__).resolve().parents[2]
DIR_VOCES = Path(__file__).resolve().parent
sys.path.insert(0, str(DIR_VOCES))
import elevenlabs as el  # noqa: E402
import medir  # noqa: E402

CONFIG = DIR_VOCES / "voces.json"
INDICE = DIR_VOCES / "indice_voces.json"
CSV_TEXTOS = RAIZ / "i18n" / "textos.csv"
# Piper vive fuera de git. Desde otra copia del repo (git worktree) se apunta con VZ_PIPER a la carpeta instalada.
DIR_PIPER = Path(os.environ["VZ_PIPER"]) if os.environ.get("VZ_PIPER") else RAIZ / "tools" / "piper"
PY_PIPER = DIR_PIPER / "venv" / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
LOTE = DIR_VOCES / "piper_lote.py"

# --- Descubrimiento de líneas -------------------------------------------------------------------------------------

RE_DICT = re.compile(r"\{[^{}]*\}")
RE_PERSONAJE = re.compile(r'"personaje"\s*:\s*&?"([a-z_0-9]+)"')
RE_CLAVE = re.compile(r'"clave(?:_[a-z_]+)?"\s*:\s*([^,}]+)')
RE_LITERAL = re.compile(r'"([A-Za-z][A-Za-z0-9_]*)"')
RE_ID = re.compile(r'"id"\s*:\s*&?"([a-z0-9_]+)"')
RE_VARIANTE = re.compile(r'&"([a-z0-9_]+)"\s*:\s*(\{[^{}]*"clave"[^{}]*\})')
RE_DECIR = re.compile(r'(?:Radio\.|\b)decir\(\s*&"([a-z_0-9]+)"\s*,\s*"([A-Za-z0-9_]+)"')


def tipo_por_archivo(ruta: Path) -> str:
    nombre = ruta.as_posix()
    return "cine" if "/cine" in nombre or "cinematica" in nombre or "poscreditos" in nombre else "radio"


def descubrir(textos: dict[str, str], config: dict) -> dict[str, dict]:
    """clave -> {"personaje", "tipo", "origen"}. Solo claves con texto en el CSV."""
    lineas: dict[str, dict] = {}
    id_a_personaje: dict[str, str] = {}

    def agregar(clave: str, personaje: str, tipo: str, origen: str) -> None:
        if clave not in textos or clave in lineas:
            return
        lineas[clave] = {"personaje": personaje, "tipo": tipo, "origen": origen}

    archivos = sorted((RAIZ / "src").rglob("*.gd"))
    variantes: list[tuple[str, str, str, str]] = []
    for ruta in archivos:
        codigo = ruta.read_text(encoding="utf-8")
        tipo = tipo_por_archivo(ruta)
        origen = ruta.relative_to(RAIZ).as_posix()
        for bloque in RE_DICT.findall(codigo):
            m_pers = RE_PERSONAJE.search(bloque)
            if m_pers is None:
                continue
            personaje = m_pers.group(1)
            m_id = RE_ID.search(bloque)
            if m_id:
                id_a_personaje[m_id.group(1)] = personaje
            for m_clave in RE_CLAVE.finditer(bloque):
                # Acepta literales y expresiones con "if" ("CINE_POS_09" if completa else "CINE_POS_08").
                for literal in RE_LITERAL.findall(m_clave.group(1)):
                    agregar(literal, personaje, tipo, origen)
        for m_var in RE_VARIANTE.finditer(codigo):
            bloque = m_var.group(2)
            m_pers = RE_PERSONAJE.search(bloque)
            for m_clave in RE_CLAVE.finditer(bloque):
                for literal in RE_LITERAL.findall(m_clave.group(1)):
                    variantes.append((m_var.group(1), literal, m_pers.group(1) if m_pers else "", origen))
        for m_decir in RE_DECIR.finditer(codigo):
            agregar(m_decir.group(2), m_decir.group(1), "radio", origen)
    for id_base, clave, personaje, origen in variantes:
        pers = personaje or id_a_personaje.get(id_base, "")
        if pers:
            agregar(clave, pers, "radio", origen + " (variante)")
    for patron in config.get("patrones", []):
        expresion = re.compile(patron["regex"])
        for clave in textos:
            if expresion.search(clave):
                agregar(clave, patron["personaje"], patron.get("tipo", "radio"), "patrón " + patron["regex"])
    for clave, personaje in config.get("sobrescribir", {}).items():
        if clave in lineas:
            lineas[clave]["personaje"] = personaje
            lineas[clave]["origen"] += " (sobrescrito en voces.json)"
    return lineas


def leer_textos() -> dict[str, str]:
    textos: dict[str, str] = {}
    with open(CSV_TEXTOS, encoding="utf-8", newline="") as archivo:
        for fila in csv.reader(archivo):
            if len(fila) >= 2 and fila[0] and fila[0] != "keys":
                textos[fila[0]] = fila[1]
    return textos


# --- Texto para el TTS --------------------------------------------------------------------------------------------

DIGITOS = ["cero", "uno", "dos", "tres", "cuatro", "cinco", "seis", "siete", "ocho", "nueve"]
LETRA = r"A-Za-zÁÉÍÓÚÑÜáéíóúñü"


def texto_para_voz(texto: str, config: dict) -> str:
    """Normaliza el texto de pantalla para que Piper lo pronuncie bien (no cambia lo que se ve)."""
    t = texto.replace("\n", " ").replace("—", ", ").replace("–", ", ").replace("…", "...")
    t = re.sub(r"[«»“”\"]", "", t)
    t = t.replace(" · ", ", ")
    for origen, destino in config.get("pronunciacion", {}).items():
        if origen.startswith("_"):
            continue
        t = re.sub(r"(?<![" + LETRA + r"0-9])" + re.escape(origen) + r"(?![" + LETRA + r"0-9])", destino, t)
    # Números con ceros a la izquierda ("0014", "04"): dígito a dígito.
    t = re.sub(r"\b0\d+\b", lambda m: " ".join(DIGITOS[int(c)] for c in m.group(0)), t)
    # "Nébula-6", "Cero-1": el guion entre nombre y número no se lee como "menos".
    t = re.sub(r"([" + LETRA + r"])-(\d)", r"\1 \2", t)
    t = re.sub(r"([" + LETRA + r"])-([" + LETRA + r"])", r"\1 \2", t)
    # Palabras enteras en mayúsculas (gritos, transmisiones): en minúscula para que no se deletreen.
    t = re.sub(r"\b[A-ZÁÉÍÓÚÑ]{2,}\b", lambda m: m.group(0).capitalize(), t)
    return re.sub(r"\s+", " ", t).strip()


ABREVIATURAS = ("Tte.", "Subtte.", "Cmdte.", "Cap.", "Sr.", "Sra.", "Dr.", "Dra.", "etc.")


def partir_frases(texto: str) -> list[tuple[str, str]]:
    """Parte el texto en frases: [(frase, cierre)] con cierre "frase" | "exclamacion" | "suspensivos" | "final".
    Cada frase se sintetiza aparte para poder nivelarlas entre sí y poner una pausa medida entre ellas (Piper pega
    las frases con la pausa que le salga a cada voz: de 0,09 s a 0,6 s según el modelo)."""
    frases: list[tuple[str, str]] = []
    inicio = 0
    for m in re.finditer(r"(\.\.\.|[.!?]+)(?=\s+[¡¿A-ZÁÉÍÓÚÑ0-9])", texto):
        trozo = texto[inicio:m.end()].strip()
        if any(trozo.endswith(a) for a in ABREVIATURAS):
            continue
        if len(re.sub(r"[^" + LETRA + r"0-9]", "", trozo)) < 2:
            continue
        signo = m.group(1)
        cierre = "suspensivos" if signo == "..." else ("exclamacion" if signo[0] in "!?" else "frase")
        frases.append((trozo, cierre))
        inicio = m.end()
    resto = texto[inicio:].strip()
    if resto:
        frases.append((resto, "final"))
    return frases


def tiene_formato(texto: str) -> bool:
    return re.search(r"%[-0-9.]*[sdif]", texto) is not None


# --- Proceso de audio (numpy) -------------------------------------------------------------------------------------

def leer_wav(ruta: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(ruta), "rb") as w:
        sr = w.getframerate()
        datos = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
    return datos, sr


def remuestrear(x: np.ndarray, factor: float) -> np.ndarray:
    """Cambia el número de muestras por 'factor' con FFT (limitado en banda)."""
    n = x.size
    m = max(1, int(round(n * factor)))
    espectro = np.fft.rfft(x)
    salida = np.zeros(m // 2 + 1, dtype=complex)
    k = min(espectro.size, salida.size)
    salida[:k] = espectro[:k]
    return np.fft.irfft(salida, m) * (m / n)


def filtrar(x: np.ndarray, sr: int, hp: float, lp: float, orden: int) -> np.ndarray:
    relleno = int(sr * 0.25)
    y = np.concatenate([x, np.zeros(relleno)])
    f = np.fft.rfftfreq(y.size, 1.0 / sr)
    f[0] = 1e-3
    h = np.ones_like(f)
    if hp > 0:
        h *= 1.0 / np.sqrt(1.0 + (hp / f) ** (2 * orden))
    if lp > 0:
        h *= 1.0 / np.sqrt(1.0 + (f / lp) ** (2 * orden))
    return np.fft.irfft(np.fft.rfft(y) * h, y.size)[: x.size]


def media_movil(x: np.ndarray, n: int) -> np.ndarray:
    n = max(1, min(n, x.size))
    c = np.cumsum(np.concatenate([np.zeros(1), x]))
    y = (c[n:] - c[:-n]) / n
    return np.concatenate([np.full(n - 1 - (n - 1) // 2, y[0]), y, np.full((n - 1) // 2, y[-1])])[: x.size]


def comprimir(x: np.ndarray, sr: int, umbral_db: float, razon: float) -> np.ndarray:
    pico = np.max(np.abs(x)) or 1.0
    x = x / pico
    env = np.sqrt(media_movil(x * x, int(sr * 0.012)) + 1e-12)
    env_db = 20.0 * np.log10(env)
    ganancia_db = np.minimum(0.0, (umbral_db - env_db) * (1.0 - 1.0 / razon))
    ganancia = 10.0 ** (media_movil(ganancia_db, int(sr * 0.02)) / 20.0)
    return x * ganancia


def rms_hablado(x: np.ndarray, sr: int) -> float:
    marco = int(sr * 0.02)
    n = x.size // marco
    if n == 0:
        return float(np.sqrt(np.mean(x * x)) + 1e-12)
    e = np.sqrt(np.mean(x[: n * marco].reshape(n, marco) ** 2, axis=1))
    activo = e > max(1e-5, e.max() * 0.08)
    return float(np.sqrt(np.mean(e[activo] ** 2))) if activo.any() else float(e.mean() + 1e-12)


def recortar_silencio(x: np.ndarray, sr: int, margen: float = 0.06) -> np.ndarray:
    marco = int(sr * 0.01)
    n = x.size // marco
    if n == 0:
        return x
    e = np.sqrt(np.mean(x[: n * marco].reshape(n, marco) ** 2, axis=1))
    activo = np.nonzero(e > e.max() * 0.02)[0]
    if activo.size == 0:
        return x
    ini = max(0, activo[0] * marco - int(sr * margen))
    fin = min(x.size, (activo[-1] + 1) * marco + int(sr * margen))
    return x[ini:fin]


def ponderar(x: np.ndarray, sr: int) -> np.ndarray:
    """Ponderación de sonoridad aproximada (tipo K: sin graves por debajo de ~100 Hz y +4 dB por encima de ~2 kHz).
    Solo para MEDIR el nivel: así una voz de radio de banda estrecha y una de cine de banda ancha suenan igual de
    fuertes, y no solo miden igual."""
    if x.size < 16:
        return x
    f = np.fft.rfftfreq(x.size, 1.0 / sr)
    f[0] = 1e-3
    h = 1.0 / np.sqrt(1.0 + (100.0 / f) ** 4)
    h *= 10.0 ** (4.0 / 20.0 * (1.0 / (1.0 + (1700.0 / f) ** 2)))
    return np.fft.irfft(np.fft.rfft(x) * h, x.size)


def realzar(x: np.ndarray, sr: int, db: float, centro: float = 3000.0, octavas: float = 0.6) -> np.ndarray:
    """Realce de presencia (campana en frecuencia logarítmica): consonantes más claras sin subir el nivel."""
    if db == 0.0 or x.size < 16:
        return x
    f = np.fft.rfftfreq(x.size, 1.0 / sr)
    f[0] = 1e-3
    h = 10.0 ** (db / 20.0 * np.exp(-0.5 * (np.log2(f / centro) / octavas) ** 2))
    return np.fft.irfft(np.fft.rfft(x) * h, x.size)


def limitar_pausas(x: np.ndarray, sr: int, maxima: float) -> np.ndarray:
    """Acorta los silencios internos más largos que 'maxima' (s): algunas voces se quedan 0,6 s en una coma."""
    marco = int(sr * 0.01)
    n = x.size // marco
    if n < 4 or maxima <= 0:
        return x
    e = np.sqrt(np.mean(x[: n * marco].reshape(n, marco) ** 2, axis=1))
    callado = e < e.max() * 0.02
    tope = int(round(maxima / 0.01))
    trozos = []
    i = 0
    ultimo = 0
    cruce = int(sr * 0.004)
    while i < n:
        if not callado[i]:
            i += 1
            continue
        j = i
        while j < n and callado[j]:
            j += 1
        if j - i > tope and i > 0 and j < n:
            sobra = j - i - tope
            a = (i + tope // 2) * marco
            b = a + sobra * marco
            trozo = x[ultimo:a].copy()
            trozo[-cruce:] *= np.linspace(1.0, 0.0, cruce)
            trozos.append(trozo)
            ultimo = b
        i = j
    if not trozos:
        return x
    cola = x[ultimo:].copy()
    cola[:cruce] *= np.linspace(0.0, 1.0, cruce)
    trozos.append(cola)
    return np.concatenate(trozos)


def unir_frases(partes: list[tuple[np.ndarray, str]], sr: int, pausas: dict, factor: float) -> np.ndarray:
    """Une las frases de una línea: cada una recortada, niveladas entre sí (± 3 dB como mucho) y con la pausa de su
    cierre (punto, exclamación, puntos suspensivos) multiplicada por el factor del personaje."""
    listas = []
    for x, cierre in partes:
        x = recortar_silencio(x, sr, 0.02)
        x = limitar_pausas(x, sr, float(pausas["max_interna"]) * factor)
        listas.append((x, cierre, rms_hablado(x, sr)))
    if len(listas) == 1:
        return listas[0][0]
    referencia = float(np.median([r for _, _, r in listas]))
    salida = []
    rampa = int(sr * 0.004)
    for x, cierre, r in listas:
        ganancia = float(np.clip(referencia / max(r, 1e-9), 10.0 ** (-3.0 / 20.0), 10.0 ** (3.0 / 20.0)))
        x = x * ganancia
        if x.size > rampa * 2:
            x[:rampa] *= np.linspace(0.0, 1.0, rampa)
            x[-rampa:] *= np.linspace(1.0, 0.0, rampa)
        salida.append(x)
        if cierre != "final":
            salida.append(np.zeros(int(sr * float(pausas[cierre]) * factor)))
    return np.concatenate(salida)


def ruido(rng: np.random.Generator, n: int, sr: int, hp: float, lp: float) -> np.ndarray:
    r = filtrar(rng.standard_normal(n), sr, hp, lp, 2)
    return r / (np.sqrt(np.mean(r * r)) + 1e-12)


def procesar(x: np.ndarray, sr: int, filtro: dict, config: dict, semilla: int) -> np.ndarray:
    rng = np.random.default_rng(semilla)
    x = recortar_silencio(x, sr)
    t = np.arange(x.size) / sr
    if filtro.get("anillo_hz", 0) > 0:
        mezcla = float(filtro["anillo_mezcla"])
        x = x * (1.0 - mezcla + mezcla * np.sin(2.0 * np.pi * float(filtro["anillo_hz"]) * t))
    if filtro.get("peine_ms", 0) > 0:
        d = int(sr * float(filtro["peine_ms"]) / 1000.0)
        y = x.copy()
        y[d:] += float(filtro["peine_g"]) * x[:-d]
        x = y
    if filtro.get("eco_ms", 0) > 0:
        d = int(sr * float(filtro["eco_ms"]) / 1000.0)
        y = np.concatenate([x, np.zeros(d * 3)])
        for k in (1, 2, 3):
            y[d * k: d * k + x.size] += x * float(filtro["eco_g"]) ** k
        x = y
    x = filtrar(x, sr, float(filtro["hp"]), float(filtro["lp"]), int(filtro["orden"]))
    x = comprimir(x, sr, float(filtro["umbral_db"]), float(filtro["razon"]))
    drive = float(filtro.get("saturacion", 1.0))
    if drive > 1.0:
        x = np.tanh(drive * x / (np.max(np.abs(x)) or 1.0)) / np.tanh(drive)
    bits = int(filtro.get("bits", 0))
    if bits > 0:
        q = 2.0 ** (bits - 1)
        x = 0.6 * x + 0.4 * np.round(x * q) / q
    # Segundo paso del filtro: la saturación y el redondeo crean armónicos fuera de la banda de la radio.
    x = filtrar(x, sr, float(filtro["hp"]), float(filtro["lp"]), int(filtro["orden"]))
    x = realzar(x, sr, float(filtro.get("presencia_db", 0.0)))
    if int(filtro.get("cortes", 0)) > 0 and x.size > sr:
        # Señal que se corta un instante (canal de auxilio): posiciones deterministas por línea.
        for _ in range(int(filtro["cortes"])):
            centro = int(rng.uniform(0.2, 0.85) * x.size)
            ancho = int(sr * rng.uniform(0.03, 0.06))
            ventana = np.ones(x.size)
            ventana[max(0, centro - ancho): centro + ancho] = 0.25
            x = x * media_movil(ventana, int(sr * 0.008))
    # Nivel: misma sonoridad hablada para todos los personajes.
    objetivo = 10.0 ** (float(config["rms_objetivo_db"]) / 20.0)
    x = x * objetivo / rms_hablado(ponderar(x, sr), sr)
    # Estática de fondo y chasquido de apertura/cierre de canal.
    est_db = float(filtro.get("estatica_db", 0))
    chas_db = float(filtro.get("chasquido_db", 0))
    ini = int(sr * 0.09) if chas_db < 0 else int(sr * float(filtro.get("margen_ini", 0.02)))
    fin = int(sr * 0.14) if chas_db < 0 else int(sr * float(filtro.get("margen_fin", 0.05)))
    x = np.concatenate([np.zeros(ini), x, np.zeros(fin)])
    if est_db < 0:
        x += ruido(rng, x.size, sr, max(900.0, float(filtro["hp"])), min(6000.0, float(filtro["lp"]) * 1.3)) * objetivo * 10.0 ** (est_db / 20.0)
    if chas_db < 0:
        nivel = objetivo * 10.0 ** ((chas_db + 19.0) / 20.0)
        for a, b in ((0, ini), (x.size - fin, x.size)):
            n = b - a
            if a == 0:
                env = np.exp(-np.linspace(0.0, 6.0, n))
            else:
                env = np.exp(-np.linspace(4.0, 0.0, n)) * np.linspace(1.0, 0.0, n) ** 0.5
            x[a:b] += ruido(rng, n, sr, 900.0, 7000.0) * nivel * env
    # Limitador suave de picos (no cambia el nivel hablado medio).
    lim = 10.0 ** (float(config["pico_max_db"]) / 20.0)
    rodilla = lim * 0.7
    absx = np.abs(x)
    sobre = absx > rodilla
    absx[sobre] = rodilla + (lim - rodilla) * np.tanh((absx[sobre] - rodilla) / (lim - rodilla))
    x = np.sign(x) * absx
    rampa = int(sr * 0.005)
    x[:rampa] *= np.linspace(0.0, 1.0, rampa)
    x[-rampa:] *= np.linspace(1.0, 0.0, rampa)
    return x


def escribir_wav(ruta: Path, x: np.ndarray, sr: int) -> None:
    datos = np.clip(np.round(x * 32767.0), -32768, 32767).astype(np.int16)
    with wave.open(str(ruta), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(datos.tobytes())


# --- Programa -----------------------------------------------------------------------------------------------------

def hash_linea(texto_voz: str, personaje: str, tipo: str, ajustes: dict, filtro_id: str, config: dict) -> str:
    datos = {
        "texto": texto_voz,
        "personaje": personaje,
        "tipo": tipo,
        "ajustes": ajustes,
        "modelo": config["modelos"][ajustes["modelo"]]["archivo"],
        "filtro": filtro_id,
        "filtro_datos": config["filtros"][filtro_id],
        "version": config["version_proceso"],
        "salida": [config["frecuencia"], config["calidad_ogg"], config["rms_objetivo_db"], config["pico_max_db"]],
        "pausas": config.get("pausas", {}),
    }
    return hashlib.sha1(json.dumps(datos, sort_keys=True, ensure_ascii=False).encode("utf-8")).hexdigest()


def main(argumentos: list[str]) -> int:
    """Serializa la lectura y escritura del índice para todos los motores (cerrojo único por PC y cuenta)."""
    import motor_elevenlabs as mel

    parser = argparse.ArgumentParser(description="Genera las voces de VECTOR ZERO.", allow_abbrev=False)
    modo = parser.add_mutually_exclusive_group()
    modo.add_argument("--suscripcion", action="store_true")
    modo.add_argument("--presupuesto", action="store_true")
    modo.add_argument("--lista", action="store_true")
    parser.add_argument("--solo", type=el.argumento_no_vacio)
    parser.add_argument("--muestras", type=el.argumento_no_vacio)
    parser.add_argument("--motor", choices=("piper", "elevenlabs"))
    parser.add_argument("--modelo", type=el.argumento_no_vacio)
    parser.add_argument("--tope", type=el.argumento_tope)
    parser.add_argument("--lote", type=el.argumento_no_vacio)
    parser.add_argument("--forzar", "--rehacer", action="store_true", help="rehace la mezcla y reutiliza tomas en caché")
    parser.add_argument("--limpiar", action="store_true")
    parser.add_argument("--sin-red", action="store_true")
    try:
        opciones = parser.parse_args(argumentos)
        prefijos = opciones.solo.lower().split(",") if opciones.solo else []
        opciones.solo = [p.strip() for p in prefijos]
        if "" in opciones.solo:
            parser.error("--solo requiere prefijos no vacíos separados por comas")
        if opciones.suscripcion and (opciones.sin_red or opciones.motor == "piper" or any((
            opciones.solo, opciones.muestras, opciones.modelo, opciones.tope is not None, opciones.lote,
            opciones.forzar, opciones.limpiar,
        ))):
            parser.error("--suscripcion consulta ElevenLabs y no se combina con opciones de generación o --sin-red")
        if opciones.limpiar and (opciones.muestras or opciones.lista or opciones.presupuesto):
            parser.error("--limpiar solo se usa al generar en el catálogo")
    except SystemExit as e:
        return int(e.code)
    try:
        if opciones.presupuesto or opciones.lista or opciones.suscripcion:
            return _main(opciones)
        with el.CerrojoLote():
            mel.CERROJO_TOMADO = True
            try:
                return _main(opciones)
            finally:
                mel.CERROJO_TOMADO = False
    except el.LoteOcupado as e:
        print(f"No se genera nada: {e}")
        return 1
    except (el.ErrorElevenLabs, OSError, ValueError) as e:
        print(f"No se pudo generar: {e}")
        return 1


def _main(opciones: argparse.Namespace) -> int:
    import motor_elevenlabs as mel

    if opciones.suscripcion:
        cliente_sub = el.Cliente()
        resumen = cliente_sub.resumen_suscripcion(cliente_sub.suscripcion())
        print("ElevenLabs: " + ", ".join(f"{k} {v}" for k, v in resumen.items()))
        return 0

    solo = opciones.solo
    muestras = opciones.muestras
    forzar = opciones.forzar or bool(muestras)
    limpiar = opciones.limpiar
    solo_lista = opciones.lista
    presupuesto = opciones.presupuesto
    cfg_el = mel.cargar()
    motor = opciones.motor or ("elevenlabs" if cfg_el.get("activo", False) else "piper")
    if motor == "piper" and (opciones.modelo or opciones.tope is not None or opciones.lote):
        print("--modelo, --tope y --lote se usan con el motor ElevenLabs.")
        return 2
    if opciones.modelo:
        cfg_el = dict(cfg_el, modelo_forzado=opciones.modelo)
    cliente = el.Cliente(sin_red=presupuesto or solo_lista or opciones.sin_red) if motor == "elevenlabs" else None
    config = json.loads(CONFIG.read_text(encoding="utf-8"))
    elegidas = mel.cargar_tomas() if motor == "elevenlabs" else {}
    textos = leer_textos()
    lineas = descubrir(textos, config)
    salida_dir = Path(muestras) if muestras else RAIZ / config["salida"]
    indice: dict = json.loads(INDICE.read_text(encoding="utf-8")) if INDICE.exists() else {}

    trabajos: list[dict] = []
    omitidas: list[str] = []
    for clave in sorted(lineas):
        info = lineas[clave]
        personaje = info["personaje"]
        if personaje not in config["personajes"]:
            print(f"Aviso: personaje sin voz configurada '{personaje}' en {clave}: uso '{config['por_defecto']}'")
            personaje_voz = config["por_defecto"]
        else:
            personaje_voz = personaje
        texto = textos[clave]
        if not texto.strip() or tiene_formato(texto):
            omitidas.append(clave)
            continue
        ajustes = config["personajes"][personaje_voz]
        archivo = salida_dir / (clave.lower() + ".ogg")
        pel = mel.personaje(cfg_el, personaje_voz) if motor == "elevenlabs" else None
        sin_voice_id = False
        if pel is None and presupuesto and motor == "elevenlabs":
            pel = mel.personaje_previsto(cfg_el, personaje_voz)
            sin_voice_id = pel is not None
        if pel is not None:
            # Línea de ElevenLabs: la frase entera en una petición (la actuación cruza las frases), con su dirección.
            filtro_id = str(pel.get("filtro_cine" if info["tipo"] == "cine" else "filtro_radio",
                                    ajustes["filtro_cine"] if info["tipo"] == "cine" else ajustes["filtro_radio"]))
            texto_voz = mel.texto_dicho(cfg_el, config, clave, texto, sys.modules[__name__])
            n_tomas = mel.tomas_de(cfg_el, clave, personaje_voz, info["tipo"])
            elegida = int(elegidas.get(clave, 0))
            h = mel.hash_linea(texto_voz, personaje, info["tipo"], pel, filtro_id, n_tomas, elegida, cfg_el, config)
            info.update({"motor": "elevenlabs", "el": pel, "tomas": n_tomas, "elegida": elegida, "sin_voice_id": sin_voice_id})
        else:
            filtro_id = ajustes["filtro_cine"] if info["tipo"] == "cine" else ajustes["filtro_radio"]
            texto_voz = texto_para_voz(str(config.get("textos_voz", {}).get(clave, texto)), config)
            h = hash_linea(texto_voz, personaje, info["tipo"], ajustes, filtro_id, config)
        info.update({"texto_voz": texto_voz, "hash": h, "archivo": archivo, "ajustes": ajustes, "filtro": filtro_id})
        if solo and not any(clave.lower().startswith(p) for p in solo):
            continue
        if not forzar and archivo.exists() and indice.get(clave, {}).get("hash") == h:
            continue
        # Una línea que ya salió de ElevenLabs (pagada) no se pisa con Piper salvo que se pida con --forzar.
        if pel is None and not forzar and not muestras and archivo.exists() and indice.get(clave, {}).get("motor") == "elevenlabs":
            continue
        trabajos.append({"clave": clave, **info})

    print(f"Líneas habladas encontradas: {len(lineas)} ({len(omitidas)} sin voz por tener formato %); a generar: {len(trabajos)}")
    if solo_lista:
        for clave in sorted(lineas):
            i = lineas[clave]
            print(f"  {clave:28s} {i['personaje']:16s} {i['tipo']:8s} {i['origen']}  | {i.get('texto_voz', '')[:90]}")
        return 0

    trabajos_el = [t for t in trabajos if t.get("motor") == "elevenlabs"]
    trabajos = [t for t in trabajos if t.get("motor") != "elevenlabs"]
    if presupuesto:
        falta, peticiones = mel.costo(trabajos_el, cfg_el, cliente) if cliente else (0, 0)
        total = sum(len(t["texto_voz"]) * t["tomas"] for t in trabajos_el)
        print(f"ElevenLabs: {len(trabajos_el)} líneas, {sum(t['tomas'] for t in trabajos_el)} tomas, {total} caracteres; "
              f"faltan por pagar ~{falta} créditos en {peticiones} peticiones (excluye caché y cuarentena). "
              f"Con Piper quedarían {len(trabajos)} líneas.")
        por_personaje: dict[str, list] = {}
        for t in trabajos_el:
            d = por_personaje.setdefault(t["personaje"], [0, 0, 0, False])
            d[0] += 1
            d[1] += t["tomas"]
            d[2] += len(t["texto_voz"]) * t["tomas"]
            d[3] = d[3] or bool(t.get("sin_voice_id"))
        sin_casting = []
        for nombre in sorted(por_personaje):
            d = por_personaje[nombre]
            nota = " (sin voice_id)" if d[3] else ""
            if d[3]:
                sin_casting.append(nombre)
            print(f"  {nombre:18s} {d[0]:4d} líneas {d[1]:4d} tomas {d[2]:6d} caracteres{nota}")
        if sin_casting:
            previews = el.PREVIEWS_POR_DISENO
            costo_casting = sum(len(cfg_el["personajes"][n]["frase_casting"]) * previews
                                for n in sin_casting if n in cfg_el.get("personajes", {}))
            print(f"Casting pendiente ({len(sin_casting)} personajes sin voice_id): ~{costo_casting} créditos estimados "
                  f"({previews} previews por diseño).")
        if opciones.tope is not None and falta > opciones.tope:
            print(f"La síntesis supera el tope de {opciones.tope} créditos.")
            return 1
        return 0
    if trabajos_el:
        if not cliente.hay_clave() and not cliente.sin_red:
            print(f"Falta {el.NOMBRE_CLAVE} en el entorno de usuario (Juan: setx {el.NOMBRE_CLAVE} \"...\"). No se generó nada.")
            return 1
        salida_dir.mkdir(parents=True, exist_ok=True)
        temporal_el = Path(tempfile.mkdtemp(prefix="vz_voces_el_"))
        rc_el = 1
        try:
            lote_el = opciones.lote or ("muestras" if muestras else ",".join(solo) or "catalogo")
            rc_el = mel.generar(trabajos_el, config, cfg_el, cliente, sys.modules[__name__], medir, salida_dir, indice,
                                temporal_el, lote_el, opciones.tope)
        finally:
            # Lo que sí salió de ElevenLabs queda en el índice YA (está pagado y en la caché), pase lo que pase después:
            # error del lote, Ctrl+C o un fallo de la fase Piper. Sin esto un --motor=piper posterior lo pisaría.
            if not muestras:
                el.guardar_json(INDICE, {c: indice[c] for c in sorted(indice)})
            shutil.rmtree(temporal_el, ignore_errors=True)
        if rc_el != 0:
            return 1

    # Godot no debe importar el venv ni las voces de tools/piper (está fuera de git).
    if DIR_PIPER.exists() and not (DIR_PIPER / ".gdignore").exists():
        (DIR_PIPER / ".gdignore").write_text("", encoding="utf-8")
    if trabajos:
        if not PY_PIPER.exists():
            print(f"Falta Piper en {PY_PIPER}: instálalo como dice docs/VOCES.md")
            return 1
        salida_dir.mkdir(parents=True, exist_ok=True)
        temporal = Path(tempfile.mkdtemp(prefix="vz_voces_"))
        try:
            lote = []
            for n, trabajo in enumerate(trabajos):
                ajustes = trabajo["ajustes"]
                factor = 2.0 ** (float(ajustes.get("semitonos", 0.0)) / 12.0)
                # Una síntesis por frase: después se nivelan y se unen con pausas medidas (unir_frases).
                trabajo["crudos"] = []
                for k, (frase, cierre) in enumerate(partir_frases(trabajo["texto_voz"])):
                    crudo = temporal / f"c{n:04d}_{k}.wav"
                    trabajo["crudos"].append((crudo, cierre))
                    lote.append({
                        "modelo": str(DIR_PIPER / "voces" / config["modelos"][ajustes["modelo"]]["archivo"]),
                        "hablante": int(ajustes.get("hablante", 0)),
                        # El cambio de tono por remuestreo altera la duración: se compensa aquí.
                        "length_scale": float(ajustes["length_scale"]) * factor,
                        "noise_scale": float(ajustes["noise_scale"]),
                        "noise_w": float(ajustes["noise_w"]),
                        "texto": frase,
                        "salida": str(crudo),
                    })
            ruta_lote = temporal / "lote.json"
            ruta_lote.write_text(json.dumps(lote, ensure_ascii=False), encoding="utf-8")
            r = subprocess.run([str(PY_PIPER), "-I", str(LOTE), str(ruta_lote)], capture_output=True, text=True,
                               encoding="utf-8", errors="replace")
            if r.returncode != 0:
                print(r.stdout[-2000:], r.stderr[-4000:])
                print("Piper falló")
                return 1
            sr_salida = int(config["frecuencia"])
            for trabajo in trabajos:
                factor = 2.0 ** (float(trabajo["ajustes"].get("semitonos", 0.0)) / 12.0)
                partes = []
                for crudo, cierre in trabajo["crudos"]:
                    xf, sr = leer_wav(crudo)
                    # Remuestrear a sr_salida/factor y reproducir a sr_salida: sube o baja el tono 'semitonos'.
                    partes.append((remuestrear(xf, sr_salida / (sr * factor)), cierre))
                # En la radio de combate las pausas entre frases son más cortas (la línea no debe alargarse).
                factor_pausa = float(trabajo["ajustes"].get("pausa_factor", 1.0))
                if trabajo["tipo"] == "radio":
                    factor_pausa *= float(config["pausas"].get("factor_radio", 1.0))
                x = unir_frases(partes, sr_salida, config["pausas"], factor_pausa)
                filtro = dict(config["filtros"][trabajo["filtro"]])
                # Realce de presencia propio del personaje (voces graves que la radio deja apagadas), sumado al del filtro.
                filtro["presencia_db"] = float(filtro.get("presencia_db", 0.0)) + float(trabajo["ajustes"].get("presencia_db", 0.0))
                x = procesar(x, sr_salida, filtro, config, zlib.crc32(trabajo["clave"].encode()))
                wav = temporal / (trabajo["clave"].lower() + ".wav")
                escribir_wav(wav, x, sr_salida)
                m = medir.medir(str(wav))
                destino: Path = trabajo["archivo"]
                r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-ac", "1", "-ar", str(sr_salida),
                                    "-c:a", "libvorbis", "-q:a", str(config["calidad_ogg"]), "-map_metadata", "-1",
                                    str(destino)], capture_output=True, text=True)
                if r.returncode != 0:
                    print(r.stderr)
                    print(f"ffmpeg falló con {trabajo['clave']}")
                    return 1
                indice[trabajo["clave"]] = {
                    "hash": trabajo["hash"],
                    "personaje": trabajo["personaje"],
                    "tipo": trabajo["tipo"],
                    "filtro": trabajo["filtro"],
                    "duracion": m["duracion"],
                    "rms_db": m["rms_hablado_db"],
                    "pico_db": m["pico_db"],
                    "recortadas": m["muestras_recortadas"],
                    "bytes": destino.stat().st_size,
                    "tono_st": m["f0_dispersion_st"],
                    "banda_hz": m["ancho_banda_hz"],
                    "pausa_max": m["pausa_max"],
                }
                print(f"  {trabajo['clave']:28s} {trabajo['personaje']:16s} {m['duracion']:6.2f} s  rms {m['rms_hablado_db']:6.1f} dB  pico {m['pico_db']:5.1f} dB")
        finally:
            shutil.rmtree(temporal, ignore_errors=True)

    if muestras:
        print(f"Muestras en {salida_dir} (no se tocó assets/ ni el índice)")
        return 0
    # Índice: solo líneas vigentes (las que ya no existen salen del índice).
    vigentes = {c for c in lineas if c not in omitidas}
    indice = {c: indice[c] for c in sorted(indice) if c in vigentes}
    el.guardar_json(INDICE, indice)

    huerfanos = []
    if salida_dir.exists():
        nombres = {c.lower() + ".ogg" for c in vigentes}
        for archivo in sorted(salida_dir.glob("*.ogg")):
            if archivo.name not in nombres:
                huerfanos.append(archivo)
                if limpiar:
                    archivo.unlink()
                    imp = archivo.with_name(archivo.name + ".import")
                    if imp.exists():
                        imp.unlink()
    faltan = [c for c in sorted(vigentes) if not (salida_dir / (c.lower() + ".ogg")).exists()]
    informe(indice, omitidas, huerfanos, faltan, limpiar)
    return 0


def informe(indice: dict, omitidas: list[str], huerfanos: list[Path], faltan: list[str], limpiar: bool) -> None:
    filas = ["Informe de voces (tools/voces/generar_voces.py)", ""]
    por_personaje: dict[str, list[dict]] = {}
    for datos in indice.values():
        por_personaje.setdefault(datos["personaje"], []).append(datos)
    filas.append(f"{'personaje':18s} {'líneas':>6s} {'dur media':>9s} {'dur máx':>8s} {'rms medio':>9s} {'rms mín':>8s} {'rms máx':>8s} {'pico máx':>8s} {'recortes':>8s}")
    total_bytes = 0
    for personaje in sorted(por_personaje):
        d = por_personaje[personaje]
        dur = [x["duracion"] for x in d]
        rms = [x["rms_db"] for x in d]
        total_bytes += sum(x["bytes"] for x in d)
        filas.append(f"{personaje:18s} {len(d):6d} {np.mean(dur):9.2f} {max(dur):8.2f} {np.mean(rms):9.1f} {min(rms):8.1f} "
                     f"{max(rms):8.1f} {max(x['pico_db'] for x in d):8.1f} {sum(x.get('recortadas', 0) for x in d):8d}")
    filas.append("")
    filas.append(f"Total: {len(indice)} archivos, {total_bytes / 1048576:.2f} MB")
    filas.append(f"Sin voz por ser texto con formato (%d/%s): {', '.join(omitidas) or 'ninguna'}")
    filas.append(f"Faltan (sin archivo): {', '.join(faltan) or 'ninguna'}")
    filas.append(f"Archivos que ya no son de ninguna línea{' (borrados)' if limpiar else ' (usa --limpiar)'}: "
                 f"{', '.join(h.name for h in huerfanos) or 'ninguno'}")
    texto = "\n".join(filas)
    destino = RAIZ / "logs" / "voces_informe.txt"
    el.preparar_logs(destino.parent)
    destino.write_text(texto + "\n", encoding="utf-8")
    print(texto)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

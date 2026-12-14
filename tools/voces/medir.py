"""Medidas objetivas de un audio de voz (no reemplazan oírlo): duración, pico, RMS de la parte hablada, recorte,
tono fundamental medio y su dispersión (autocorrelación), ancho de banda, cresta y silencios. Lo usan generar_voces.py (informe) y la elección de voces.

Uso suelto: py -3.13 tools/voces/medir.py a.wav b.ogg ...  (los .ogg se leen con ffmpeg)
"""
import json
import subprocess
import sys
import wave

import numpy as np


def leer(ruta: str) -> tuple[np.ndarray, int]:
    """Devuelve (muestras float32 mono en -1..1, frecuencia)."""
    if ruta.lower().endswith(".wav"):
        with wave.open(ruta, "rb") as w:
            sr = w.getframerate()
            canales = w.getnchannels()
            datos = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
        if canales > 1:
            datos = datos.reshape(-1, canales).mean(axis=1)
        return datos, sr
    salida = subprocess.run(["ffmpeg", "-v", "error", "-i", ruta, "-f", "s16le", "-ac", "1", "-"],
                            capture_output=True, check=True)
    sr = 22050
    info = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a:0", "-show_entries", "stream=sample_rate",
                           "-of", "csv=p=0", ruta], capture_output=True, text=True, check=True)
    sr = int(info.stdout.strip() or sr)
    return np.frombuffer(salida.stdout, dtype=np.int16).astype(np.float32) / 32768.0, sr


def tono_medio(x: np.ndarray, sr: int) -> float:
    """Mediana de F0 (Hz) de los marcos con voz; 0 si no hay."""
    marco = int(sr * 0.04)
    paso = int(sr * 0.02)
    tonos = []
    rms_total = float(np.sqrt(np.mean(x ** 2))) if x.size else 0.0
    for i in range(0, max(0, x.size - marco), paso):
        f = x[i:i + marco]
        if np.sqrt(np.mean(f ** 2)) < rms_total * 0.6:
            continue
        f = f - f.mean()
        ac = np.correlate(f, f, mode="full")[marco - 1:]
        lo, hi = int(sr / 400), int(sr / 70)
        if hi >= ac.size or ac[0] <= 0:
            continue
        k = lo + int(np.argmax(ac[lo:hi]))
        if ac[k] / ac[0] > 0.45:
            tonos.append(sr / k)
    return float(np.median(tonos)) if tonos else 0.0


def dispersion_tono(x: np.ndarray, sr: int) -> float:
    """Desviación típica de F0 en semitonos sobre los marcos con voz (cuánto se mueve la entonación); 0 si no hay."""
    marco = int(sr * 0.04)
    paso = int(sr * 0.02)
    tonos = []
    rms_total = float(np.sqrt(np.mean(x ** 2))) if x.size else 0.0
    for i in range(0, max(0, x.size - marco), paso):
        f = x[i:i + marco]
        if np.sqrt(np.mean(f ** 2)) < rms_total * 0.6:
            continue
        f = f - f.mean()
        ac = np.correlate(f, f, mode="full")[marco - 1:]
        lo, hi = int(sr / 400), int(sr / 70)
        if hi >= ac.size or ac[0] <= 0:
            continue
        k = lo + int(np.argmax(ac[lo:hi]))
        if ac[k] / ac[0] > 0.45:
            tonos.append(sr / k)
    if len(tonos) < 4:
        return 0.0
    semitonos = 12.0 * np.log2(np.array(tonos) / np.median(tonos))
    # Sin los saltos de octava del detector (más de 9 semitonos de la mediana).
    semitonos = semitonos[np.abs(semitonos) < 9.0]
    return float(np.std(semitonos)) if semitonos.size else 0.0


def ancho_banda(x: np.ndarray, sr: int) -> float:
    """Frecuencia (Hz) por debajo de la cual está el 95 % de la energía: cuánta banda le deja el filtro a la voz."""
    if x.size < 64:
        return 0.0
    e = np.abs(np.fft.rfft(x)) ** 2
    acumulada = np.cumsum(e)
    if acumulada[-1] <= 0:
        return 0.0
    k = int(np.searchsorted(acumulada, acumulada[-1] * 0.95))
    return float(np.fft.rfftfreq(x.size, 1.0 / sr)[min(k, e.size - 1)])


def pausa_maxima(hablado: np.ndarray, marco_s: float) -> float:
    """Silencio interno más largo (s) entre el primer y el último marco con voz."""
    idx = np.nonzero(hablado)[0]
    if idx.size < 2:
        return 0.0
    huecos = np.diff(idx) - 1
    return float(huecos.max() * marco_s) if huecos.size else 0.0


def medir(ruta: str) -> dict:
    x, sr = leer(ruta)
    dur = x.size / sr if sr else 0.0
    pico = float(np.max(np.abs(x))) if x.size else 0.0
    marco = max(1, int(sr * 0.02))
    n = x.size // marco
    energia = np.sqrt(np.mean(x[: n * marco].reshape(n, marco) ** 2, axis=1)) if n else np.zeros(1)
    umbral = max(1e-4, float(np.max(energia)) * 0.05)
    hablado = energia > umbral
    rms_hablado = float(np.sqrt(np.mean(energia[hablado] ** 2))) if hablado.any() else 0.0
    recorte = int(np.sum(np.abs(x) >= 0.999))
    idx = np.nonzero(hablado)[0]
    silencio_ini = float(idx[0] * marco / sr) if idx.size else dur
    silencio_fin = float(dur - (idx[-1] + 1) * marco / sr) if idx.size else dur
    return {
        "ruta": ruta,
        "sr": sr,
        "duracion": round(dur, 3),
        "pico_db": round(20 * np.log10(max(pico, 1e-9)), 2),
        "rms_hablado_db": round(20 * np.log10(max(rms_hablado, 1e-9)), 2),
        "muestras_recortadas": recorte,
        "f0_hz": round(tono_medio(x, sr), 1),
        "silencio_ini": round(silencio_ini, 3),
        "silencio_fin": round(silencio_fin, 3),
        "fraccion_hablada": round(float(hablado.mean()) if hablado.size else 0.0, 3),
        "f0_dispersion_st": round(dispersion_tono(x, sr), 2),
        "ancho_banda_hz": round(ancho_banda(x, sr), 0),
        "pausa_max": round(pausa_maxima(hablado, marco / sr), 3),
        "cresta_db": round(20 * np.log10(max(pico, 1e-9)) - 20 * np.log10(max(rms_hablado, 1e-9)), 2),
    }


if __name__ == "__main__":
    print(json.dumps([medir(r) for r in sys.argv[1:]], ensure_ascii=False, indent=1))
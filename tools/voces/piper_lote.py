"""Sintetiza un lote de líneas con Piper (piper-tts >= 1.5). Lo llama generar_voces.py con el Python del venv de
tools/piper (no lo corras a mano salvo para depurar).

Uso: <venv>/Scripts/python.exe -I tools/voces/piper_lote.py <trabajos.json>
trabajos.json: lista de {"modelo", "hablante", "length_scale", "noise_scale", "noise_w", "texto", "salida"}.
Escribe un WAV mono 16 bits por trabajo (frecuencia nativa de la voz). Carga cada modelo una sola vez.
"""
import json
import sys
import wave

from piper import PiperVoice, SynthesisConfig


def main() -> int:
    with open(sys.argv[1], "r", encoding="utf-8") as archivo:
        trabajos = json.load(archivo)
    voces = {}
    for trabajo in trabajos:
        modelo = trabajo["modelo"]
        if modelo not in voces:
            voces[modelo] = PiperVoice.load(modelo)
        voz = voces[modelo]
        ajustes = SynthesisConfig(
            speaker_id=trabajo.get("hablante"),
            length_scale=trabajo.get("length_scale"),
            noise_scale=trabajo.get("noise_scale"),
            noise_w_scale=trabajo.get("noise_w"),
            normalize_audio=True,
        )
        with wave.open(trabajo["salida"], "wb") as salida:
            voz.synthesize_wav(trabajo["texto"], salida, syn_config=ajustes)
        print("ok", trabajo["salida"], flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())

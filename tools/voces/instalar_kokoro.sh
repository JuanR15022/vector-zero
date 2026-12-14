#!/usr/bin/env bash
# Instala Kokoro (TTS local, v1.5: muestra de voces) en tools/kokoro, fuera de git: venv + kokoro-onnx + modelo y voces.
# Licencias: kokoro-onnx MIT; modelo Kokoro-82M Apache-2.0 (docs/VOCES.md §9). Descargas atómicas (a .tmp y renombrado).
# Uso: bash tools/voces/instalar_kokoro.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
destino="tools/kokoro"
mkdir -p "$destino"
# Godot no debe escanear el venv (trae .csv y .png de pruebas de numpy).
touch "$destino/.gdignore"
python_bin="$(command -v python || command -v python3)"
[[ -x "$destino/venv/Scripts/python.exe" || -x "$destino/venv/bin/python" ]] || "$python_bin" -m venv "$destino/venv"
py="$destino/venv/Scripts/python.exe"
[[ -x "$py" ]] || py="$destino/venv/bin/python"
"$py" -m pip install --quiet --upgrade pip
"$py" -m pip install --quiet "kokoro-onnx==0.6.1" soundfile numpy
base="https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.1"
for archivo in kokoro-v1.0.onnx voices-v1.0.bin; do
    if [[ ! -s "$destino/$archivo" ]]; then
        echo "Descargando $archivo..."
        curl -L --fail --silent --show-error -o "$destino/$archivo.tmp" "$base/$archivo"
        mv "$destino/$archivo.tmp" "$destino/$archivo"
    fi
done
"$py" -m pip freeze > "$destino/versiones.txt"
ls -la "$destino"
echo "KOKORO LISTO"

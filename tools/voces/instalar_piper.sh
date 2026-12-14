#!/usr/bin/env bash
# Instala Piper (TTS local) y las voces que usa VECTOR ZERO en tools/piper/ (fuera de git). Ver docs/VOCES.md.
# Uso: bash tools/voces/instalar_piper.sh      (necesita "py -3.13" e internet solo durante la instalación)
set -euo pipefail
cd "$(dirname "$0")/../.."
destino=tools/piper
mkdir -p "$destino/voces"
touch "$destino/.gdignore"
if [[ ! -x "$destino/venv/Scripts/python.exe" && ! -x "$destino/venv/bin/python" ]]; then
    py -3.13 -m venv "$destino/venv"
fi
python_venv="$destino/venv/Scripts/python.exe"
[[ -x "$python_venv" ]] || python_venv="$destino/venv/bin/python"
"$python_venv" -m pip install --disable-pip-version-check -q "piper-tts==1.8.0"
base="https://huggingface.co/rhasspy/piper-voices/resolve/main"
# Voces de voces.json ("modelos"): carpeta/archivo.onnx -> es/<región>/<nombre>/<calidad>/
for voz in es_MX-ald-medium es_MX-claude-high es_ES-sharvard-medium es_ES-davefx-medium es_ES-carlfm-x_low; do
    region="${voz%%-*}"
    resto="${voz#*-}"
    nombre="${resto%-*}"
    calidad="${resto##*-}"
    mkdir -p "$destino/voces/$voz"
    for archivo in "$voz.onnx" "$voz.onnx.json" MODEL_CARD; do
        if [[ ! -s "$destino/voces/$voz/$archivo" ]]; then
            curl -sSLf -o "$destino/voces/$voz/$archivo" "$base/es/$region/$nombre/$calidad/$archivo"
        fi
    done
done
echo "Piper listo en $destino. Ahora: py -3.13 tools/voces/generar_voces.py"

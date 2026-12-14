#!/usr/bin/env bash
# v1.4 · Cinemática inicial con VENTANA (tools/escaparate_intro.gd): la reproduce entera con voces y música, o guarda
# 3 capturas por plano. Datos de usuario aislados (logs/appdata): nunca toca el guardado real. No entra en check.sh.
#
# Verla:     bash tools/capturas_intro.sh --ver [--cine=intro]
# Capturas:  bash tools/capturas_intro.sh [--salida=logs/capturas/intro] [--cine=intro] [--resolucion=1920x1080]
# v1.5 · Muestra de voces Kokoro: añade --voces=muestra (p. ej. --ver --cine=hangar_m1 --voces=muestra).
# Video con audio: --video=docs/muestra-voces/hangar_m1.avi (Movie Maker de Godot, 30 fps; tarda lo que la escena).
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
salida="logs/capturas/intro"
cine="intro"
resolucion="1920x1080"
ver=0
extra=()
video=""
for argumento in "$@"; do
    case "$argumento" in
        --ver) ver=1 ;;
        --salida=*) salida="${argumento#*=}" ;;
        --cine=*) cine="${argumento#*=}" ;;
        --resolucion=*) resolucion="${argumento#*=}" ;;
        --voces=muestra) extra+=("--voces=muestra") ;;
        --video=*) video="${argumento#*=}" ;;
        *) sed -n '2,9p' "$0" >&2; exit 2 ;;
    esac
done
mkdir -p logs
touch logs/.gdignore
if command -v cygpath >/dev/null; then
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi
if [[ -n "$video" ]]; then
    # Datos de usuario limpios (volúmenes por defecto): los de logs/appdata los dejan las pruebas con el master en 0.
    if command -v cygpath >/dev/null; then
        rm -rf logs/appdata_video && mkdir -p logs/appdata_video/Godot
        APPDATA="$(cygpath -m "$PWD/logs/appdata_video")"
        export LOCALAPPDATA="$APPDATA"
    fi
    mkdir -p "$(dirname "$video")"
    "$godot" --path . --windowed --resolution "$resolucion" --fixed-fps 30 --write-movie "$video" \
        tools/escaparate_intro.tscn -- "--cine=$cine" "${extra[@]}"
    echo "Video en $video"
elif [[ "$ver" == 1 ]]; then
    "$godot" --path . tools/escaparate_intro.tscn -- "--cine=$cine" "${extra[@]}"
else
    "$godot" --path . --windowed --resolution "$resolucion" tools/escaparate_intro.tscn -- "--capturas=$salida" "--cine=$cine" "${extra[@]}"
    echo "Capturas en $salida"
fi

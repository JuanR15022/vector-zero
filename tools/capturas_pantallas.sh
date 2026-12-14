#!/usr/bin/env bash
# Escaparate de pantallas con VENTANA (pase visual fase 9C): menú, modo extra, hangar, récords, comerciante, tienda y
# HUD en m1, a 1280x720 y 1920x1080. La ventana se abre, captura y se cierra sola; datos de usuario aislados y progreso
# de muestra en memoria (no toca el guardado). Salida: logs/capturas/pantallas_9c/<resolucion>/*.png
# Uso: bash tools/capturas_pantallas.sh [--resolucion=1280x720|1920x1080|todas] [--solo=menu,extra,hangar,records,mision]
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
resoluciones=(1280x720 1920x1080)
solo=()
for argumento in "$@"; do
    case "$argumento" in
        --resolucion=todas) ;;
        --resolucion=*) resoluciones=("${argumento#*=}") ;;
        --solo=*) solo=("$argumento") ;;
        *) echo "Uso: bash tools/capturas_pantallas.sh [--resolucion=WxH|todas] [--solo=grupo,...]" >&2; exit 2 ;;
    esac
done
raiz="$PWD/logs/capturas/pantallas_9c"
if command -v cygpath >/dev/null; then
    raiz="$(cygpath -m "$raiz")"
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi
mkdir -p logs/capturas/pantallas_9c
touch logs/.gdignore
fallos=0
for res in "${resoluciones[@]}"; do
    mkdir -p "logs/capturas/pantallas_9c/$res"
    echo "== $res =="
    if ! timeout 240 "$godot" --path . --windowed --resolution "$res" --position 0,0 tools/escaparate_pantallas.tscn -- \
        "--salida=$raiz/$res" "${solo[@]}"; then
        echo "FALLO: $res" >&2
        fallos=$((fallos + 1))
    fi
done
echo "Capturas en logs/capturas/pantallas_9c/ ($fallos fallos)"
exit $(( fallos > 0 ))

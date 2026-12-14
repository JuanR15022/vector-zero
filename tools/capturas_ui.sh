#!/usr/bin/env bash
# Escaparate de TODA la interfaz (fase 13) con VENTANA: menú, selectores, carga, transición, briefing, cinemáticas,
# HUD (puntaje, combo, flotantes, carteles), pausa, derribo, resultados con medallas, jefe, arcade, vuelo libre,
# opciones, récords e iniciales, galería y créditos. Cada resolución se renderiza EXACTA en un SubViewport (la pantalla
# del portátil es 1920×1080 y Windows recorta las ventanas más grandes). La ventana se abre, captura y se cierra sola;
# datos de usuario aislados y progreso de muestra en memoria (no toca el guardado).
# Uso: bash tools/capturas_ui.sh --salida=logs/capturas/ui13_despues [--resolucion=1920x1080|2560x1440|1280x720|todas] [--idioma=en]
#                                [--solo=menu,hud,...] [--jpg]
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
resoluciones=(1920x1080 2560x1440)
solo=()
extra=()
salida="logs/capturas/ui13"
for argumento in "$@"; do
    case "$argumento" in
        --resolucion=todas) resoluciones=(1280x720 1920x1080 2560x1440) ;;
        --resolucion=*) resoluciones=("${argumento#*=}") ;;
        --solo=*) solo=("$argumento") ;;
        --salida=*) salida="${argumento#*=}" ;;
        --jpg) extra+=(--jpg) ;;
        --idioma=*) extra+=("$argumento") ;;
        *) echo "Uso: bash tools/capturas_ui.sh --salida=DIR [--resolucion=WxH|todas] [--solo=grupo,...] [--jpg]" >&2; exit 2 ;;
    esac
done
raiz="$PWD/$salida"
if command -v cygpath >/dev/null; then
    raiz="$(cygpath -m "$raiz")"
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi
touch logs/.gdignore
fallos=0
for res in "${resoluciones[@]}"; do
    mkdir -p "$salida/$res"
    echo "== $res =="
    if ! timeout 420 "$godot" --path . --windowed --resolution 960x540 --position 0,0 tools/escaparate_ui.tscn -- \
        "--salida=$raiz/$res" "--res=$res" "${solo[@]}" "${extra[@]}"; then
        echo "FALLO: $res" >&2
        fallos=$((fallos + 1))
    fi
done
echo "Capturas en $salida/ ($fallos fallos)"
exit $(( fallos > 0 ))

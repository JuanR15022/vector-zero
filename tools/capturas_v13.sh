#!/usr/bin/env bash
# v1.3 · Paquete M · Escaparate de ACCIÓN con VENTANA (tools/escaparate_v13.gd): choques (frontal, roce, atasco), daño por
# zonas, enemigos que humean y caen en espiral, destructibles, aerofrenos y overshoot, cámara lenta al fijar, cacería,
# animación del código, combate de M1 con radio, subtítulos, pausa/diario, accesibilidad, selector, hangar, logros y
# escenas de campaña. Cada resolución se renderiza EXACTA en un SubViewport. La ventana se abre, captura y se cierra sola;
# datos de usuario aislados (logs/appdata) y progreso de muestra en memoria: nunca toca el guardado real.
# No entra en check.sh (necesita ventana).
#
# Capturas:  bash tools/capturas_v13.sh [--salida=logs/capturas/v13] [--resolucion=1920x1080|1280x720|1280x800|todas]
#                                       [--solo=choque,zonas,...] [--lado] [--jpg]
# Video:     bash tools/capturas_v13.sh --video=choque[,zonas...] [--segundos-max=40]
#            Graba logs/video/<grupo>.mp4 (H.264, 1280x720, 60 fps) con el modo de película de Godot y ffmpeg; borra el .avi.
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
resoluciones=(1920x1080)
solo=()
extra=()
salida="logs/capturas/v13"
video=""
for argumento in "$@"; do
    case "$argumento" in
        --resolucion=todas) resoluciones=(1920x1080 1280x720 1280x800) ;;
        --resolucion=*) resoluciones=("${argumento#*=}") ;;
        --solo=*) solo=("$argumento") ;;
        --salida=*) salida="${argumento#*=}" ;;
        --lado) extra+=(--lado) ;;
        --jpg) extra+=(--jpg) ;;
        --video=*) video="${argumento#*=}" ;;
        *) sed -n '2,13p' "$0" >&2; exit 2 ;;
    esac
done
if command -v cygpath >/dev/null; then
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi
touch logs/.gdignore
fallos=0
if [[ -n "$video" ]]; then
    mkdir -p logs/video
    IFS=',' read -ra grupos <<< "$video"
    for grupo in "${grupos[@]}"; do
        avi="$PWD/logs/video/$grupo.avi"
        command -v cygpath >/dev/null && avi="$(cygpath -m "$avi")"
        echo "== video: $grupo =="
        if ! timeout 600 "$godot" --path . --windowed --resolution 1280x720 --position 0,0 --fixed-fps 60 --write-movie "$avi" \
            tools/escaparate_v13.tscn -- "--video=$grupo" --res=1280x720 "${extra[@]}"; then
            echo "FALLO: video $grupo" >&2
            fallos=$((fallos + 1))
            continue
        fi
        ffmpeg -y -loglevel error -i "logs/video/$grupo.avi" -c:v libx264 -preset slow -crf 26 -pix_fmt yuv420p \
            -c:a aac -b:a 96k -movflags +faststart "logs/video/$grupo.mp4" && rm -f "logs/video/$grupo.avi"
        ls -la "logs/video/$grupo.mp4"
    done
    exit $(( fallos > 0 ))
fi
raiz="$PWD/$salida"
command -v cygpath >/dev/null && raiz="$(cygpath -m "$raiz")"
for res in "${resoluciones[@]}"; do
    mkdir -p "$salida/$res"
    echo "== $res =="
    if ! timeout 900 "$godot" --path . --windowed --resolution 960x540 --position 0,0 tools/escaparate_v13.tscn -- \
        "--salida=$raiz/$res" "--res=$res" "${solo[@]}" "${extra[@]}"; then
        echo "FALLO: $res" >&2
        fallos=$((fallos + 1))
    fi
done
echo "Capturas en $salida/ ($fallos fallos)"
exit $(( fallos > 0 ))

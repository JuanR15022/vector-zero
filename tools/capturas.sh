#!/usr/bin/env bash
# Capturas y medicion de fps con VENTANA (fase 1B): el juego se monta solo con `-- --perf`, el bot juega, guarda PNG cada
# --cada segundos y se cierra solo. Salida: logs/capturas/<preset>[_estres][_<resolucion>]/ (PNG + perf.json).
#
# Uso: bash tools/capturas.sh [--preset=bajo|medio|alto|ultra|todos] [--resolucion=1920x1080] [--cada=2] [--segundos=12]
#                             [--estres[=35]] [--sin-cerca] [--escena=prueba]
#   --estres        prueba de estres: 35 enemigos vivos (o N) y explosiones continuas.
#   --sin-cerca     no toma las capturas extra de camara fija (nave y enemigos a ~12 m, para revisar modelos).
#   Ejemplos: bash tools/capturas.sh                          # medio, 1920x1080, 12 s
#             bash tools/capturas.sh --estres                 # estres con 35 enemigos
#             bash tools/capturas.sh --preset=todos --estres  # bajo, medio y alto en estres
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
resolucion=1920x1080
preset=medio
cada=2
segundos=12
estres=0
cerca=1
escena=prueba
for argumento in "$@"; do
    case "$argumento" in
        --resolucion=*) resolucion="${argumento#*=}" ;;
        --preset=*) preset="${argumento#*=}" ;;
        --cada=*) cada="${argumento#*=}" ;;
        --segundos=*) segundos="${argumento#*=}" ;;
        --escena=*) escena="${argumento#*=}" ;;
        --estres=*) estres="${argumento#*=}" ;;
        --estres) estres=35 ;;
        --sin-cerca) cerca=0 ;;
        *) echo "Uso: bash tools/capturas.sh [--preset=bajo|medio|alto|ultra|todos] [--resolucion=WxH] [--cada=S] [--segundos=S] [--estres[=N]] [--sin-cerca]" >&2; exit 2 ;;
    esac
done
presets=("$preset")
[[ "$preset" == todos ]] && presets=(bajo medio alto ultra)

raiz="$PWD/logs/capturas"
if command -v cygpath >/dev/null; then
    raiz="$(cygpath -m "$raiz")"
    # Datos de usuario aislados (no toca el guardado real), como en check.sh.
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi
mkdir -p logs/capturas
touch logs/.gdignore

fallos=0
for p in "${presets[@]}"; do
    carpeta="$p"
    (( estres > 0 )) && carpeta="${carpeta}_estres"
    [[ "$resolucion" != 1920x1080 ]] && carpeta="${carpeta}_$resolucion"
    mkdir -p "logs/capturas/$carpeta"
    rm -f "logs/capturas/$carpeta"/*.png "logs/capturas/$carpeta/perf.json"
    extra=()
    (( estres > 0 )) && extra+=("--enemigos_extra=$estres")
    (( cerca == 1 )) && extra+=("--camara=cerca")
    echo "== $carpeta =="
    if ! timeout "$(( ${segundos%.*} + 90 ))" "$godot" --path . --windowed --resolution "$resolucion" --position 0,0 -- --perf \
        "--escena=$escena" "--preset=$p" "--cada=$cada" "--segundos=$segundos" "${extra[@]}" \
        "--capturas=$raiz/$carpeta" "--informe=logs/capturas/$carpeta/perf.json"; then
        echo "FALLO: $carpeta" >&2
        fallos=$((fallos + 1))
    fi
done
echo "Capturas en logs/capturas/ ($fallos fallos)"
exit $(( fallos > 0 ))

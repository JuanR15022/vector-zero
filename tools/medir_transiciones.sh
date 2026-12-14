#!/usr/bin/env bash
# Mide las transiciones en un build EXPORTADO de Windows (v1.5, docs/PERF-TRANSICIONES.md): lanza el .exe con ventana y
# el recorrido automático (src/bot/recorrido_transiciones.gd) y deja la traza en logs/medicion/<etiqueta>.csv.
# Usa un APPDATA aparte (logs/medicion/appdata-<datos>): nunca toca la partida real. --frio borra antes ese APPDATA
# (primer arranque de verdad: sin guardado ni caché de shaders/pipelines).
# Uso: bash tools/medir_transiciones.sh <exe> <etiqueta> [--datos=nombre] [--frio] [--vueltas=5] [--intro-entera]
set -euo pipefail
cd "$(dirname "$0")/.."
exe="$1"; etiqueta="$2"; shift 2
datos="$etiqueta"; frio=0; extra=()
for argumento in "$@"; do
    case "$argumento" in
        --datos=*) datos="${argumento#*=}" ;;
        --frio) frio=1 ;;
        *) extra+=("$argumento") ;;
    esac
done
[[ -f "$exe" ]] || { echo "No existe $exe" >&2; exit 2; }
mkdir -p logs/medicion
touch logs/.gdignore
appdata="$PWD/logs/medicion/appdata-$datos"
(( frio )) && rm -rf -- "$appdata"
mkdir -p "$appdata"
a_windows() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
traza="$(a_windows "$PWD/logs/medicion/$etiqueta.csv")"
codigo=0
APPDATA="$(a_windows "$appdata")" LOCALAPPDATA="$(a_windows "$appdata")" \
    timeout -k 15 1500 "$exe" -- --recorrido=transiciones "--traza=$traza" "${extra[@]}" > "logs/medicion/$etiqueta.log" 2>&1 || codigo=$?
echo "Salida $codigo · traza logs/medicion/$etiqueta.csv"
if grep -q "PEGADO" "logs/medicion/$etiqueta.csv" 2>/dev/null; then
    echo "PEGADO: $(grep PEGADO "logs/medicion/$etiqueta.csv")"
fi
exit "$codigo"

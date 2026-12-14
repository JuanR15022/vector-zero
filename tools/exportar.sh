#!/usr/bin/env bash
# Exporta VECTOR ZERO para Windows (release, PCK incrustado) a build/VECTOR-ZERO.exe y hace una prueba de humo
# con una copia del build fuera del proyecto: 1 partida del bot en la Misión 1, en headless y con un APPDATA temporal
# (no toca el guardado real). Uso: bash tools/exportar.sh
set -euo pipefail
cd "$(dirname "$0")/.."

fallar() {
    echo "EXPORTAR FALLÓ: $*" >&2
    exit 1
}

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
plantilla="tools/godot/templates/windows_release_x86_64.exe"
salida="build/VECTOR-ZERO.exe"
[[ -x "$godot" ]] || fallar "no encuentro Godot en $godot (ver tools/README.md)."
[[ -f "$plantilla" ]] || fallar "no encuentro la plantilla $plantilla (ver tools/README.md)."
[[ -f export_presets.cfg ]] || fallar "falta export_presets.cfg."
command -v sha256sum >/dev/null || fallar "falta sha256sum."

# Mismo candado que tools/check.sh: importar a la vez que otro proceso estropea .godot/.
mkdir -p logs
touch logs/.gdignore
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Hay un check o una exportación en curso; espero..." >&2
        sleep 10
    fi
done
temporal=""
limpiar() {
    rmdir logs/.check.lock 2>/dev/null || true
}
trap limpiar EXIT

echo "== Importación =="
timeout 300 "$godot" --headless --path . --import > logs/exportar-import.log 2>&1 || { tail -n 30 logs/exportar-import.log; fallar "la importación terminó con error (logs/exportar-import.log)."; }

echo "== Exportación (release) =="
mkdir -p build
rm -f "$salida" build/VECTOR-ZERO.pck
timeout 600 "$godot" --headless --path . --export-release "Windows Desktop" "$salida" > logs/exportar.log 2>&1 || { tail -n 30 logs/exportar.log; fallar "Godot no pudo exportar (logs/exportar.log)."; }
[[ -f "$salida" ]] || { tail -n 30 logs/exportar.log; fallar "no se creó $salida."; }
if grep -nE 'ERROR|WARNING' logs/exportar.log; then
    fallar "la exportación dejó errores o avisos (logs/exportar.log)."
fi
nv_count="$(grep -a -c "NvOptimusEnablement" "$salida" || true)"
amd_count="$(grep -a -c "AmdPowerXpressRequestHighPerformance" "$salida" || true)"
if (( nv_count < 1 || amd_count < 1 )); then
    fallar "faltan marcas de GPU dedicada en $salida (NvOptimusEnablement=$nv_count, AmdPowerXpressRequestHighPerformance=$amd_count)."
fi
bytes="$(stat -c %s "$salida")"
echo "Archivo: $salida"
[[ -f build/VECTOR-ZERO.pck ]] && echo "PCK aparte: build/VECTOR-ZERO.pck ($(stat -c %s build/VECTOR-ZERO.pck) bytes)"
echo "Tamaño: $bytes bytes ($(( bytes / 1048576 )) MB)"
echo "SHA-256: $(sha256sum "$salida" | cut -d' ' -f1)"

echo "== Prueba de humo (copia fuera del proyecto) =="
temporal="$(mktemp -d "${TMPDIR:-/tmp}/vector-zero-humo.XXXXXX")"
trap 'limpiar; [[ -n "$temporal" && -n "${conservar:-}" ]] || rm -rf -- "$temporal"' EXIT
cp -r build "$temporal/build"
mkdir -p "$temporal/appdata"
a_windows() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
informe="$(a_windows "$temporal/informe.json")"
registro="$temporal/humo.log"
echo "Carpeta: $(a_windows "$temporal")"
codigo=0
(
    cd "$temporal/build"
    APPDATA="$(a_windows "$temporal/appdata")" LOCALAPPDATA="$(a_windows "$temporal/appdata")" \
        timeout 900 ./VECTOR-ZERO.exe --headless --fixed-fps 60 -- --bot --mision=m1 --partidas=1 --semilla=1 "--informe=$informe"
) > "$registro" 2>&1 || codigo=$?
tail -n 5 "$registro"
if (( codigo != 0 )); then
    conservar=1
    fallar "el build copiado salió con código $codigo (registro: $registro)."
fi
if [[ ! -s "$temporal/informe.json" ]]; then
    conservar=1
    fallar "el build no escribió el informe $informe."
fi
if grep -nE 'ERROR|WARNING' "$registro"; then
    conservar=1
    fallar "la prueba de humo dejó errores o avisos (registro: $registro)."
fi
grep -qF "Bot: 1/1 completadas; 0 fuera de volumen; 0 dentro de geometria; 0 errores (m1, normal)" "$registro" || { conservar=1; fallar "el resumen del bot no es 1/1 limpio (registro: $registro)."; }
[[ -z "$(ls -A "$temporal/appdata" 2>/dev/null)" ]] && fallar "el build no usó el APPDATA temporal."
echo "Informe escrito: $(stat -c %s "$temporal/informe.json") bytes"
if command -v powershell >/dev/null 2>&1; then
    powershell -NoProfile -ExecutionPolicy Bypass -File tools/gpu_preferencia.ps1
else
    echo "Aviso: no se encontró powershell para ejecutar tools/gpu_preferencia.ps1."
fi
echo "EXPORTAR OK"
#!/usr/bin/env bash
# Medición de rendimiento con VENTANA (fase 9B): el bot juega cada escena con cada preset, sin vsync ni tope de fps, y
# perf_capturas.gd guarda un JSON con fps medio, 1 % peor, fotograma máximo y la lista de picos > 25 ms (marca de tiempo,
# eventos de ese momento, compilaciones de pipelines). Se cierra solo. Antes comprueba qué GPU pediría el .exe
# (exportaciones NvOptimusEnablement / AmdPowerXpressRequestHighPerformance) y si el PC está enchufado.
#
# Uso: bash tools/perf.sh [--etiqueta=despues] [--presets=medio,alto] [--escenas=m1_zona,...,estres] [--segundos=40]
#                         [--resolucion=1920x1080] [--sin-precalentar] [--grafico=ssr:true,msaa:2] [--solo-gpu]
#   Escenas: prueba | mN (raíl desde el principio) | mN_zona (zona abierta, el tramo con más enemigos) | mN@T (misión N
#            saltando al tramo T) | estres (prueba con 35 enemigos vivos y explosiones continuas).
#   Salida: logs/perf/<etiqueta>/<escena>_<preset>.json + gpu.txt + resumen.md (tabla para docs/QA.md).
#   Repetir la medición tras cambiar efectos:  bash tools/perf.sh --etiqueta=despues-fx
#   Medición "antes" sin precalentado:         bash tools/perf.sh --etiqueta=sin-precalentado --sin-precalentar
#   Coste de una opción de render sobre un preset (Ajustes.GRAFICOS): bash tools/perf.sh --presets=alto --grafico=sdfgi:true
#   Otra GPU (v1.3 M): --gpu=N pasa --gpu-index N a Godot (en el portátil de desarrollo, 1 = Intel Iris Xe integrada;
#   el adaptador usado queda en el JSON y en el resumen).
set -euo pipefail
cd "$(dirname "$0")/.."

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
etiqueta=despues
presets=medio,alto
escenas=m1_zona,m2_zona,m3_zona,m4_zona,m5_zona,m6_zona,estres
segundos=40
resolucion=1920x1080
extra_global=()
grafico=""
solo_gpu=0
gpu_args=()
for argumento in "$@"; do
    case "$argumento" in
        --etiqueta=*) etiqueta="${argumento#*=}" ;;
        --presets=*) presets="${argumento#*=}" ;;
        --escenas=*) escenas="${argumento#*=}" ;;
        --segundos=*) segundos="${argumento#*=}" ;;
        --resolucion=*) resolucion="${argumento#*=}" ;;
        --sin-precalentar) extra_global+=("--sin_precalentar") ;;
        --grafico=*) grafico="${argumento#*=}"; extra_global+=("--grafico=$grafico") ;;
        --solo-gpu) solo_gpu=1 ;;
        --gpu=*) gpu_args=(--gpu-index "${argumento#*=}") ;;
        *) sed -n '2,18p' "$0" >&2; exit 2 ;;
    esac
done

salida="logs/perf/$etiqueta"
mkdir -p "$salida"
touch logs/.gdignore

# --- GPU: exportaciones del PE (sin instalar nada: Python de la biblioteca estándar) -------------------------------
python_bin="$(command -v python || command -v python3 || true)"
{
    echo "Comprobación de exportaciones PE ($(date '+%Y-%m-%d %H:%M'))"
    shopt -s nullglob
    binarios=(tools/godot/*.exe tools/godot/templates/*.exe)
    shopt -u nullglob
    if [[ -n "$python_bin" && ${#binarios[@]} -gt 0 ]]; then
        "$python_bin" -I -X utf8 - "${binarios[@]}" <<'PY'
import struct, sys
def exportaciones(ruta):
    d = open(ruta, 'rb').read()
    pe = struct.unpack_from('<I', d, 0x3C)[0]
    nsec = struct.unpack_from('<H', d, pe + 6)[0]
    opt_size = struct.unpack_from('<H', d, pe + 20)[0]
    opt = pe + 24
    dd = opt + (112 if struct.unpack_from('<H', d, opt)[0] == 0x20B else 96)
    exp_rva = struct.unpack_from('<I', d, dd)[0]
    secciones = []
    so = opt + opt_size
    for _ in range(nsec):
        vsize, va, rsize, rptr = struct.unpack_from('<IIII', d, so + 8)
        secciones.append((va, max(vsize, rsize), rptr))
        so += 40
    def off(rva):
        for va, tam, rp in secciones:
            if va <= rva < va + tam:
                return rva - va + rp
        raise ValueError(rva)
    if exp_rva == 0:
        return []
    e = off(exp_rva)
    n = struct.unpack_from('<I', d, e + 24)[0]
    nombres = off(struct.unpack_from('<I', d, e + 32)[0])
    lista = []
    for i in range(n):
        o = off(struct.unpack_from('<I', d, nombres + 4 * i)[0])
        lista.append(d[o:d.index(b'\0', o)].decode())
    return lista
for ruta in sys.argv[1:]:
    ex = exportaciones(ruta)
    marcas = ' '.join('%s=%s' % (s, 'SI' if s in ex else 'NO') for s in ('NvOptimusEnablement', 'AmdPowerXpressRequestHighPerformance'))
    print('  %-60s %s' % (ruta, marcas))
PY
    else
        echo "  (sin Python o sin binarios en tools/godot: no se pudo leer la tabla de exportaciones)"
    fi
    echo "  Nota: los *_console.exe son envoltorios sin exportaciones que lanzan el .exe principal (ese sí las exporta)."
    if command -v nvidia-smi >/dev/null; then
        echo "nvidia-smi: $(nvidia-smi --query-gpu=name,driver_version,power.draw --format=csv,noheader 2>/dev/null || echo '?')"
    fi
} | tee "$salida/gpu.txt"
(( solo_gpu == 1 )) && exit 0

# --- Energía: enchufado o batería (Win32_Battery.BatteryStatus 2 = con cargador) ------------------------------------
energia="desconocida"
if command -v powershell >/dev/null; then
    energia="$(powershell -NoProfile -Command '$b = Get-CimInstance Win32_Battery; if ($b) { if ($b.BatteryStatus -eq 2) { "AC-" + $b.EstimatedChargeRemaining } else { "BATERIA-" + $b.EstimatedChargeRemaining } } else { "AC" }' 2>/dev/null | tr -d '\r' || echo desconocida)"
fi
echo "Energía: $energia" | tee -a "$salida/gpu.txt"
[[ "$energia" == BATERIA* ]] && echo "AVISO: el PC está en batería; las cifras pueden salir peores." >&2

if command -v cygpath >/dev/null; then
    # Datos de usuario aislados (no toca el guardado real), como en check.sh.
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
fi

fallos=0
IFS=',' read -r -a lista_presets <<< "$presets"
IFS=',' read -r -a lista_escenas <<< "$escenas"
for p in "${lista_presets[@]}"; do
    for e in "${lista_escenas[@]}"; do
        args=()
        escena="$e"
        if [[ "$e" == estres ]]; then
            escena=prueba
            args+=("--enemigos_extra=35")
        elif [[ "$e" == *@* ]]; then
            escena="${e%@*}"
            args+=("--tramo=${e#*@}")
        fi
        nombre="${e/@/_t}_$p"
        [[ -n "$grafico" ]] && nombre="${nombre}_${grafico//[:,]/-}"
        rm -f "$salida/$nombre.json"
        # Otros procesos de Godot (bots de otros agentes) compiten por la CPU: se anota cuántos había.
        otros="$(tasklist 2>/dev/null | grep -c '^Godot_v4' || true)"
        echo "== $nombre (otros procesos Godot: ${otros:-?}) =="
        if ! timeout "$(( ${segundos%.*} + 120 ))" "$godot" "${gpu_args[@]}" --path . --windowed --resolution "$resolucion" --position 0,0 -- --perf \
            "--escena=$escena" "--preset=$p" "--segundos=$segundos" "--energia=$energia; otros_godot:${otros:-?}" "${args[@]}" "${extra_global[@]}" \
            "--informe=$salida/$nombre.json" 2>&1 | tee "$salida/$nombre.log" | grep -E '^Perf:|ERROR|SCRIPT ERROR'; then
            echo "FALLO: $nombre" >&2
            fallos=$((fallos + 1))
        fi
        [[ -f "$salida/$nombre.json" ]] || { echo "FALLO (sin JSON): $nombre" >&2; fallos=$((fallos + 1)); }
    done
done

# --- Resumen en Markdown ------------------------------------------------------------------------------------------
if [[ -n "$python_bin" ]]; then
    "$python_bin" -I -X utf8 - "$salida" <<'PY' | tee "$salida/resumen.md"
import json, sys, glob, os
carpeta = sys.argv[1]
print('| Escena | Preset | Adaptador | Energía | fps medio | 1 % peor (fps) | p99 (fps) | Frame máx (ms) | Picos > 25 ms | Pipelines (draw/esp.) | Enemigos máx |')
print('|---|---|---|---|---|---|---|---|---|---|---|')
for ruta in sorted(glob.glob(os.path.join(carpeta, '*.json'))):
    j = json.load(open(ruta, encoding='utf-8'))
    pip = j.get('pipelines', {})
    print('| %s | %s | %s | %s | %.0f | %.0f | %.0f | %.1f | %d | %s/%s | %d |' % (
        j['escena'] + ('' if j.get('enemigos_extra', 0) == 0 else ' (estrés %d)' % j['enemigos_extra']) +
        ('' if j.get('tramo_inicial', -1) < 0 else ' tramo %d' % j['tramo_inicial']),
        j['preset'] + (' + ' + j['grafico'] if j.get('grafico') else ''), j['adaptador'].replace('NVIDIA GeForce ', ''), j.get('energia', ''),
        j['fps']['medio'], j['fps'].get('peor_1', 0), j['fps']['p1'], j['frame_ms']['max'], j.get('picos', -1),
        pip.get('draw', '?'), pip.get('especializacion', '?'), j.get('enemigos_max_vivos', 0)))
print()
for ruta in sorted(glob.glob(os.path.join(carpeta, '*.json'))):
    j = json.load(open(ruta, encoding='utf-8'))
    for clave, titulo in (('lista_picos', 'picos'), ('picos_carga', 'picos en el calentamiento')):
        for p in j.get(clave, [])[:12]:
            print('- %s/%s %s: t=%.2f s %.1f ms (proc %.1f, fís %.1f, pipelines draw %s esp %s, nodos %s) %s' % (
                os.path.basename(ruta)[:-5], j['preset'], titulo, p['t'], p['ms'], p['proceso_ms'], p['fisica_ms'],
                p['pipelines']['draw'], p['pipelines']['especializacion'], p['nodos_nuevos'], '; '.join(p['eventos'][-6:])))
PY
fi
echo "Perf en $salida/ ($fallos fallos)"
exit $(( fallos > 0 ))

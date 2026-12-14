#!/usr/bin/env bash
# QA con el bot (fase 7): por cada misión, N partidas en Normal (semillas 1..N, sin --inmortal) + informativas (3 en
# Difícil, 1 en Pesadilla, 1 de vuelo libre y 1 arcade), headless y --fixed-fps 60, hasta 4 instancias de Godot a la vez.
# Deja logs/qa/bot-<mision>.json y logs/qa/bot-<mision>.log (y los parciales en logs/qa/partes), imprime la tabla y sale
# ≠ 0 si alguna partida no termina, se cuelga (timeout) o se cae, si hay ERROR/WARNING/SCRIPT ERROR en algún log o si hay
# eventos "fuera de volumen" / "dentro de geometría".
# Fase 9C: además, N partidas de cada modo extra (Infinito hasta caer, Asalto completo; categoría "extra", el bot compra al
# comerciante): --modos-extra=N (por defecto 5; 0 = ninguna).
# v1.1: además, la pista de persecución (el bot de señuelo por los pasajes estrechos): --persecucion=N partidas (por
# defecto 8; 0 = ninguna). Falla si los choques por nivel de pilotaje se salen de DatosPilotaje.QA. Al final imprime el
# registro de pilotaje de cada misión (logs/qa/pilotaje.txt).
# Tiempo máximo: cada corrida se corta si una partida pasa de LIMITE_PARTIDA s de reloj real (tools/bot_comun.sh) y
# cuenta como fallo; si fue por tiempo (124/137: cuelgue o PC suspendido) se reintenta una sola vez y se avisa.
# Uso: bash tools/qa_bot.sh [--partidas=20] [--misiones="m1 m2 ..."] [--paralelo=4] [--bloque=5] [--sin-extras] [--modos-extra=5] [--persecucion=8]
set -uo pipefail
cd "$(dirname "$0")/.."

partidas=20
misiones="m1 m2 m3 m4 m5 m6"
paralelo=4
bloque=5
extras=1
modos_extra=5
persecucion=8
for argumento in "$@"; do
    case "$argumento" in
        --partidas=*) partidas="${argumento#--partidas=}" ;;
        --misiones=*) misiones="${argumento#--misiones=}" ;;
        --paralelo=*) paralelo="${argumento#--paralelo=}" ;;
        --bloque=*) bloque="${argumento#--bloque=}" ;;
        --sin-extras) extras=0 ;;
        --modos-extra=*) modos_extra="${argumento#--modos-extra=}" ;;
        --persecucion=*) persecucion="${argumento#--persecucion=}" ;;
        *) echo "Uso: bash tools/qa_bot.sh [--partidas=20] [--misiones=\"m1 m2 ...\"] [--paralelo=4] [--bloque=5] [--sin-extras] [--modos-extra=5]" >&2; exit 2 ;;
    esac
done
(( paralelo > 4 )) && paralelo=4
(( paralelo < 1 )) && paralelo=1

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p logs
touch logs/.gdignore
if command -v cygpath >/dev/null; then
    # Igual que check.sh: datos de usuario aislados en logs/appdata (el bot no guarda nada).
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
    if [[ -z "${GODOT:-}" && -x logs/godot/Godot_v4.7.2-stable_win64_console.exe ]]; then
        godot="./logs/godot/Godot_v4.7.2-stable_win64_console.exe"
    fi
fi
export GODOT_QA="$godot"
export GODOT_BOT="$godot"
# Segundos de reloj real por partida: una de m6 (2000 s de juego) tarda ~200 s con 4 Godot a la vez.
export LIMITE_PARTIDA=600
source tools/bot_comun.sh

mkdir -p logs/qa
# Candado propio: dos corridas a la vez se pisarían logs/qa/partes. Uno de más de 3 h se da por muerto.
while ! mkdir logs/qa/.lock 2>/dev/null; do
    if [[ -n "$(find logs/qa/.lock -maxdepth 0 -mmin +180 2>/dev/null)" ]]; then
        rmdir logs/qa/.lock 2>/dev/null || true
    else
        echo "Otra corrida de qa_bot.sh en curso; espero..." >&2
        sleep 15
    fi
done
despierto_iniciar
trap 'despierto_parar; rmdir logs/qa/.lock 2>/dev/null' EXIT
rm -rf logs/qa/partes
mkdir -p logs/qa/partes
# Misiones con informe: las de campaña y, si se piden, los dos modos extra.
todas="$misiones"
(( modos_extra > 0 )) && todas="$misiones infinito asalto"
for mision in $todas; do
    rm -f "logs/qa/bot-$mision.json" "logs/qa/bot-$mision.log"
done

# Importación (clases nuevas) con el candado de check.sh: no se pisa con otro check en curso.
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Otro check en curso; espero para importar..." >&2
        sleep 10
    fi
done
timeout 300 "$godot" --headless --path . --import > logs/qa/importacion.log 2>&1
importacion=$?
rmdir logs/.check.lock 2>/dev/null
if (( importacion != 0 )); then
    echo "QA FALLA: la importación salió con $importacion (logs/qa/importacion.log)"
    exit 1
fi

# Trabajos: "mision categoria semilla cantidad argumentos-extra". Segundos de juego máximos por partida = tiempo_max_bot
# (≤ 2000 s); en headless corre ~15-30× más rápido, así que 360 s reales por partida sobran aun con 4 a la vez.
trabajos=logs/qa/partes/trabajos.txt
: > "$trabajos"
for mision in $misiones; do
    s=1
    while (( s <= partidas )); do
        n=$(( partidas - s + 1 ))
        (( n > bloque )) && n=$bloque
        echo "$mision normal $s $n --dificultad=normal" >> "$trabajos"
        s=$(( s + n ))
    done
    if (( extras )); then
        echo "$mision dificil 1 3 --dificultad=dificil" >> "$trabajos"
        echo "$mision pesadilla 1 1 --dificultad=pesadilla" >> "$trabajos"
        echo "$mision vuelo_libre 1 1 --modo=vuelo_libre" >> "$trabajos"
        echo "$mision arcade 1 1 --modo=arcade" >> "$trabajos"
    fi
done
if (( modos_extra > 0 )); then
    for modo in infinito asalto; do
        s=1
        while (( s <= modos_extra )); do
            n=$(( modos_extra - s + 1 ))
            (( n > bloque )) && n=$bloque
            echo "$modo extra $s $n --modo=$modo" >> "$trabajos"
            s=$(( s + n ))
        done
    done
fi

correr() {
    local mision="$1" categoria="$2" semilla="$3" cantidad="$4" extra="$5"
    local base="logs/qa/partes/${mision}__${categoria}__s${semilla}"
    local inicio=$SECONDS
    bot "$LIMITE_PARTIDA" "$cantidad" --bot "--mision=$mision" "--semilla=$semilla" $extra "--informe=$base.json" > "$base.log" 2>&1
    local codigo=$?
    if (( codigo == 124 || codigo == 137 )); then
        echo "  $mision $categoria semillas $semilla..$(( semilla + cantidad - 1 )): TIEMPO AGOTADO (salida $codigo en $(( SECONDS - inicio )) s); reintento único"
        mv -f "$base.log" "$base.intento1.txt"
        rm -f "$base.json"
        bot "$LIMITE_PARTIDA" "$cantidad" --bot "--mision=$mision" "--semilla=$semilla" $extra "--informe=$base.json" > "$base.log" 2>&1
        codigo=$?
    fi
    echo "$codigo" > "$base.rc"
    echo "  $mision $categoria semillas $semilla..$(( semilla + cantidad - 1 )): salida $codigo en $(( SECONDS - inicio )) s"
}
export -f correr bot cerrar_godot_huerfano

total=$(wc -l < "$trabajos")
echo "== QA bot: $total trabajos ($partidas partidas Normal por misión; misiones: $misiones; $paralelo a la vez) =="
inicio=$SECONDS
# Primero los trabajos largos (m6, m5...) para repartir mejor la carga.
sort -r -k1,1 "$trabajos" | xargs -P "$paralelo" -L 1 bash -c 'correr "$1" "$2" "$3" "$4" "$5"' _
echo "== Terminado en $(( (SECONDS - inicio) / 60 )) min $(( (SECONDS - inicio) % 60 )) s =="

fallo=0
for mision in $todas; do
    : > "logs/qa/bot-$mision.log"
    for log in logs/qa/partes/${mision}__*.log; do
        [[ -f "$log" ]] || continue
        { echo "===== ${log##*/} (salida $(cat "${log%.log}.rc" 2>/dev/null || echo '?')) ====="; cat "$log"; } >> "logs/qa/bot-$mision.log"
    done
done
for rc in logs/qa/partes/*.rc; do
    codigo=$(cat "$rc")
    if [[ "$codigo" != "0" ]]; then
        echo "QA FALLA: ${rc##*/} salió con $codigo (124 = timeout/cuelgue)"
        fallo=1
    fi
done
logs_mision=()
for mision in $todas; do logs_mision+=("logs/qa/bot-$mision.log"); done
if grep -qE 'ERROR|WARNING' "${logs_mision[@]}"; then
    grep -nE 'ERROR|WARNING' "${logs_mision[@]}" | head -20
    echo "QA FALLA: hay ERROR/WARNING/SCRIPT ERROR en logs/qa/bot-*.log"
    fallo=1
fi
extras_arg="--extras=$extras"
timeout 120 "$godot" --headless --path . -s res://src/bot/resumen_qa.gd -- --dir=logs/qa "--misiones=$misiones" \
    "--partidas=$partidas" "$extras_arg" "--modos-extra=$modos_extra" 2>&1 | tee logs/qa/resumen.txt
codigo=${PIPESTATUS[0]}
(( codigo != 0 )) && fallo=1
# v1.1: pista de persecución y registro de pilotaje por misión.
if (( persecucion > 0 )); then
    echo "== Pista de persecución: $persecucion partidas (señuelo por los pasajes estrechos) =="
    bot 200 "$persecucion" --bot --mision=persecucion --ruta=pasajes --semilla=1 --inmortal \
        --informe=logs/qa/bot-persecucion.json > logs/qa/bot-persecucion.log 2>&1
    codigo=$?
    grep -E "^(Bot|Pilotaje)" logs/qa/bot-persecucion.log
    if (( codigo != 0 )) || grep -qE 'ERROR|WARNING' logs/qa/bot-persecucion.log || ! grep -q "^Pilotaje OK" logs/qa/bot-persecucion.log \
            || ! grep -q "$persecucion/$persecucion completadas; 0 fuera de volumen; 0 dentro de geometria; 0 errores" logs/qa/bot-persecucion.log; then
        echo "QA FALLA: pista de persecución (logs/qa/bot-persecucion.log)"
        fallo=1
    fi
fi
grep -h "^Pilotaje (" "${logs_mision[@]}" > logs/qa/pilotaje.txt 2>/dev/null
echo "== Registro de pilotaje por trabajo (logs/qa/pilotaje.txt): $(wc -l < logs/qa/pilotaje.txt) líneas =="
if (( fallo )); then
    echo "QA BOT FALLA"
    exit 1
fi
echo "QA BOT: todo OK"

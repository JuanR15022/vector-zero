#!/usr/bin/env bash
# Comprobación completa (headless): importación + pruebas + bot (escena de prueba N partidas + Misión 1: una normal
# y una inmortal por la ruta "explorar" + Misiones 2-6 inmortales por la ruta normal (fase 4A: cada mundo sin choques
# raros) + una corrida inmortal contra cada jefe j1..j6 en su arena de prueba + modo extra: Infinito 3 rondas y Asalto
# + v1.1: pista de persecución, el bot de señuelo por los pasajes estrechos (choques por nivel de pilotaje en margen)).
# Sale 0 solo si todo pasa y el log no tiene ERROR ni WARNING.
# Cada corrida del bot tiene tiempo máximo (tools/bot_comun.sh): si se pasa, se corta y el check falla.
# Basado en el check.sh de null-runner.
set -euo pipefail
cd "$(dirname "$0")/.."

partidas=2
for argumento in "$@"; do
    case "$argumento" in
        --partidas=*) partidas="${argumento#--partidas=}" ;;
        *) echo "Uso: bash tools/check.sh [--partidas=N]" >&2; exit 2 ;;
    esac
done

godot="${GODOT:-./tools/godot/Godot_v4.7.2-stable_win64_console.exe}"
mkdir -p logs
touch logs/.gdignore
# Candado: solo un check a la vez (varias IA pueden trabajar en paralelo). Un candado de más de 25 min se da por muerto.
while ! mkdir logs/.check.lock 2>/dev/null; do
    if [[ -n "$(find logs/.check.lock -maxdepth 0 -mmin +25 2>/dev/null)" ]]; then
        rmdir logs/.check.lock 2>/dev/null || true
    else
        echo "Otro check en curso; espero..." >&2
        sleep 10
    fi
done
source tools/bot_comun.sh
despierto_iniciar
trap 'despierto_parar; rmdir logs/.check.lock 2>/dev/null' EXIT
if command -v cygpath >/dev/null; then
    mkdir -p logs/appdata/Godot
    export APPDATA
    APPDATA="$(cygpath -m "$PWD/logs/appdata")"
    export LOCALAPPDATA="$APPDATA"
    # El sandbox de Windows puede impedir que Godot abra el almacén del sistema.
    ca=/mingw64/etc/ssl/certs/ca-bundle.crt
    if [[ -f "$ca" ]]; then
        ca="$(cygpath -m "$ca")"
        if [[ -z "${GODOT:-}" ]]; then
            # Enlazamos el motor en logs para aislar la configuración de importación.
            mkdir -p logs/godot
            for binario in Godot_v4.7.2-stable_win64{,_console}.exe; do
                if [[ ! "tools/godot/$binario" -ef "logs/godot/$binario" ]]; then
                    ln -f "tools/godot/$binario" "logs/godot/$binario"
                fi
            done
            godot="./logs/godot/${godot##*/}"
            printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nnetwork/tls/editor_tls_certificates = "%s"\n' "$ca" > logs/appdata/Godot/editor_settings-4.7.tres
        fi
        if [[ ! -e override.cfg ]]; then
            (set -o noclobber; printf '[network]\ntls/certificate_bundle_override="%s"\n' "$ca" > override.cfg)
            trap 'despierto_parar; rm -f -- override.cfg; rmdir logs/.check.lock 2>/dev/null' EXIT
        fi
    fi
fi

export GODOT_BOT="$godot"

{
    echo "== Importación =="
    timeout 300 "$godot" --headless --path . --import || exit 1
    echo "== Pruebas =="
    # v1.1: 900 s (antes 300): con otra tarea pesada en el PC la batería (~250 pruebas) se pasaba del límite.
    timeout 900 "$godot" --headless --path . --fixed-fps 60 -s tests/run_tests.gd || exit 1
    echo "== Bot: $partidas partidas (escena de prueba) =="
    bot 240 "$partidas" --bot --mision=prueba --semilla=1 --informe=logs/bot.json || exit 1
    echo "== Bot: Misión 1 (normal) =="
    bot 600 1 --bot --mision=m1 --semilla=1 --informe=logs/bot-m1.json || exit 1
    echo "== Bot: Misión 1 (inmortal, ruta explorar) =="
    bot 600 1 --bot --mision=m1 --semilla=2 --inmortal --ruta=explorar --informe=logs/bot-m1-explorar.json || exit 1
    for mision in m2 m3 m4 m5 m6; do
        echo "== Bot: Misión ${mision#m} (inmortal, ruta normal) =="
        bot 900 1 --bot "--mision=$mision" --semilla=1 --inmortal "--informe=logs/bot-$mision.json" || exit 1
    done
    for jefe in j1 j2 j3 j4 j5 j6; do
        echo "== Bot: arena del jefe $jefe (inmortal) =="
        bot 300 1 "--jefe=$jefe" --inmortal --semilla=1 "--informe=logs/bot-$jefe.json" || exit 1
    done
    # Fase 9C: una corrida corta de cada modo extra (el bot compra al comerciante y equipa lo que compra).
    echo "== Bot: modo extra Infinito (3 rondas, inmortal) =="
    bot 600 1 --bot --modo=infinito --rondas=3 --semilla=1 --inmortal --informe=logs/bot-infinito.json || exit 1
    echo "== Bot: modo extra Asalto (inmortal) =="
    bot 900 1 --bot --modo=asalto --semilla=1 --inmortal --informe=logs/bot-asalto.json || exit 1
    # v1.1: pista de persecución. El bot hace de señuelo por los pasajes estrechos y el informe cuenta, por nivel de
    # pilotaje, cuántos perseguidores se estrellan (novatos a veces; medios y ases casi nunca: DatosPilotaje.QA).
    echo "== Bot: pista de persecución (señuelo por los pasajes estrechos) =="
    # v1.4: 6 partidas (antes 3): con 3 la tasa de choques novatos variaba de 37 % a 64 % con solo cambiar un ajuste ajeno.
    bot 200 6 --bot --mision=persecucion --ruta=pasajes --semilla=1 --inmortal --informe=logs/bot-persecucion.json || exit 1
    # v1.2: la misma pista, pero el señuelo frena en cada ventana perfecta: los overshoots por nivel de pilotaje deben
    # quedar en los márgenes de DatosOvershoot.QA (novatos casi siempre, medios a veces, ases casi nunca).
    echo "== Bot: pista de persecución (overshoot: frenar para que te pasen) =="
    bot 200 3 --bot --mision=persecucion --ruta=overshoot --semilla=1 --inmortal --informe=logs/bot-overshoot.json || exit 1
} 2>&1 | tee logs/check.log

if grep -nE 'ERROR|WARNING' logs/check.log; then
    echo "CHECK FALLA: hay ERROR o WARNING en logs/check.log" | tee -a logs/check.log
    exit 1
fi
grep -q "^Pruebas: .* | fallos: 0" logs/check.log || { echo "CHECK FALLA: pruebas" | tee -a logs/check.log; exit 1; }
limpio="0 fuera de volumen; 0 dentro de geometria; 0 errores"
for esperado in "$partidas/$partidas completadas; $limpio (prueba, normal)" "1/1 completadas; $limpio (m1, normal)" \
        "1/1 completadas; $limpio (m1, explorar)"         "1/1 completadas; $limpio (m2, normal)" "1/1 completadas; $limpio (m3, normal)" "1/1 completadas; $limpio (m4, normal)"         "1/1 completadas; $limpio (m5, normal)" "1/1 completadas; $limpio (m6, normal)"         "1/1 completadas; $limpio (jefe_j1, normal)" "1/1 completadas; $limpio (jefe_j2, normal)"         "1/1 completadas; $limpio (jefe_j3, normal)" "1/1 completadas; $limpio (jefe_j4, normal)"         "1/1 completadas; $limpio (jefe_j5, normal)" "1/1 completadas; $limpio (jefe_j6, normal)"         "1/1 completadas; $limpio (infinito, normal)" "1/1 completadas; $limpio (asalto, normal)" \
        "6/6 completadas; $limpio (persecucion, pasajes)" "3/3 completadas; $limpio (persecucion, overshoot)"; do
    grep -qF "Bot: $esperado" logs/check.log || { echo "CHECK FALLA: bot ($esperado)" | tee -a logs/check.log; exit 1; }
done
grep -q "^Overshoot OK" logs/check.log || { echo "CHECK FALLA: overshoot (fracción por nivel fuera de margen en la pista de persecución)" | tee -a logs/check.log; exit 1; }
grep -q "^Pilotaje OK" logs/check.log || { echo "CHECK FALLA: pilotaje (choques por nivel fuera de margen en la pista de persecución)" | tee -a logs/check.log; exit 1; }
echo "CHECK OK" | tee -a logs/check.log

#!/usr/bin/env bash
# Funciones comunes de check.sh y qa_bot.sh (se carga con `source`; hace falta GODOT_BOT = ejecutable de Godot).
# - bot LIMITE PARTIDAS args...: una corrida del bot con tiempo máximo. El propio Godot se corta al pasar de LIMITE s
#   de reloj real por partida (--tiempo-real-max: deja el informe marcado como fallo y sale con 124); `timeout -k` queda
#   de red por si Godot se congela dentro de un frame, y entonces se cierra también el Godot que deja huérfano el
#   lanzador de consola. Cualquier salida distinta de 0 es un fallo de la corrida.
# - despierto_iniciar / despierto_parar: mantienen el PC y la pantalla despiertos mientras dura la comprobación
#   (tools/despierto.ps1): en este portátil, apagarse la pantalla suspende el equipo y congela las corridas.

bot() {
    local limite="$1" partidas="$2"
    shift 2
    timeout -k 15 "$(( limite * partidas + 60 ))" "$GODOT_BOT" --headless --path . --fixed-fps 60 -- "$@" \
        "--partidas=$partidas" "--tiempo-real-max=$limite"
    local codigo=$?
    if (( codigo == 124 )); then
        echo "Bot: TIEMPO AGOTADO ($limite s por partida): corrida cortada y marcada como fallo ($*)"
    elif (( codigo == 137 )); then
        echo "Bot: TIEMPO AGOTADO (congelado; lo cerró timeout): corrida marcada como fallo ($*)"
    fi
    # 124 puede venir del propio Godot (ya salió) o de timeout (el lanzador de consola puede dejar vivo al Godot real).
    if (( codigo == 124 || codigo == 137 )); then
        cerrar_godot_huerfano "$@"
    fi
    return "$codigo"
}

# Cierra el Godot de ESTA corrida (se reconoce por la carpeta del proyecto y su --informe=) si quedó vivo.
cerrar_godot_huerfano() {
    local informe="" argumento
    for argumento in "$@"; do
        [[ "$argumento" == --informe=* ]] && informe="$argumento"
    done
    [[ -n "$informe" ]] && command -v powershell >/dev/null && command -v cygpath >/dev/null || return 0
    VZ_PROYECTO="$(cygpath -w "$PWD")" VZ_INFORME="$informe" powershell -NoProfile -Command \
        'Get-CimInstance Win32_Process | Where-Object { $_.Name -like "Godot*" -and $_.CommandLine -and $_.CommandLine.Contains($env:VZ_PROYECTO) -and $_.CommandLine.Contains($env:VZ_INFORME) } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }' \
        >/dev/null 2>&1 || true
}

despierto_iniciar() {
    command -v powershell >/dev/null || return 0
    DESPIERTO_TESTIGO="logs/.despierto.$$"
    : > "$DESPIERTO_TESTIGO"
    powershell -NoProfile -ExecutionPolicy Bypass -File tools/despierto.ps1 -Testigo "$DESPIERTO_TESTIGO" >/dev/null 2>&1 &
}

despierto_parar() {
    [[ -n "${DESPIERTO_TESTIGO:-}" ]] && rm -f -- "$DESPIERTO_TESTIGO"
    return 0
}

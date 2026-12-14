# Mantiene el PC y la pantalla despiertos mientras corre una comprobación larga (check.sh, qa_bot.sh).
# En este portátil (modern standby) apagar la pantalla por inactividad suspende el equipo y congela a Godot: las
# corridas del bot parecían "colgadas" horas (25 nov, 11:27 a. m. a 1:57 p. m.). No cambia ningún ajuste del sistema:
# la petición vale solo mientras vive este proceso. No evita la suspensión por cerrar la tapa.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools/despierto.ps1 -Testigo logs/.despierto [-MaxMinutos 240]
# Termina solo cuando desaparece el archivo testigo o pasan MaxMinutos.
param([Parameter(Mandatory = $true)][string]$Testigo, [int]$MaxMinutos = 240)
Add-Type -Namespace VectorZero -Name Energia -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint esFlags);'
$CONTINUO = [uint32]2147483648
$SISTEMA = [uint32]1
$PANTALLA = [uint32]2
$fin = (Get-Date).AddMinutes($MaxMinutos)
while ((Test-Path -LiteralPath $Testigo) -and ((Get-Date) -lt $fin)) {
    [void][VectorZero.Energia]::SetThreadExecutionState($CONTINUO -bor $SISTEMA -bor $PANTALLA)
    Start-Sleep -Seconds 20
}
[void][VectorZero.Energia]::SetThreadExecutionState($CONTINUO)

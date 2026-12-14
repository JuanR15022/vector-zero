# Copia fiel de tools/check.sh para PowerShell (v1.2, 25 nov): en el sandbox de Antigravity Git Bash no arranca
# (0xC0000142), asi que esta version corre los MISMOS pasos y las MISMAS comprobaciones sin bash.
# Uso: powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 [-Partidas 2] [-Solo pruebas]
# Sale 0 solo si todo pasa y el log no tiene ERROR ni WARNING. Si cambias check.sh, cambia tambien este archivo.
param(
    [int]$Partidas = 2,
    [string]$Solo = ""   # "pruebas" = solo importacion + pruebas (rapido, para iterar; no vale como check final)
)
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$proyecto = (Get-Location).Path
$godot = if ($env:GODOT) { $env:GODOT } else { Join-Path $proyecto "tools\godot\Godot_v4.7.2-stable_win64_console.exe" }
New-Item -ItemType Directory -Force -Path logs | Out-Null
if (-not (Test-Path logs\.gdignore)) { New-Item -ItemType File -Path logs\.gdignore | Out-Null }

# Candado compartido con check.sh / exportar.sh / qa_bot.sh. Uno de mas de 25 min se da por muerto.
while ($true) {
    try { New-Item -ItemType Directory -Path logs\.check.lock -ErrorAction Stop | Out-Null; break }
    catch {
        $cand = Get-Item logs\.check.lock -ErrorAction SilentlyContinue
        if ($cand -and $cand.LastWriteTime -lt (Get-Date).AddMinutes(-25)) { Remove-Item logs\.check.lock -Force -Recurse -ErrorAction SilentlyContinue }
        else { Write-Host "Otro check en curso; espero..."; Start-Sleep -Seconds 10 }
    }
}
$despierto = $null
$log = Join-Path $proyecto "logs\check.log"
$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($log, "", $utf8)

function Escribir([string]$texto) {
    Write-Host $texto
    [System.IO.File]::AppendAllText($log, $texto + "`n", $utf8)
}

# Corre Godot con tiempo maximo; vuelca stdout y stderr al log. Devuelve el codigo de salida (124 = tiempo agotado).
function Correr([int]$limite, [string[]]$argumentos) {
    $out = Join-Path $proyecto "logs\.check_out.txt"
    $err = Join-Path $proyecto "logs\.check_err.txt"
    Remove-Item $out, $err -ErrorAction SilentlyContinue
    $citados = $argumentos | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
    $p = Start-Process -FilePath $godot -ArgumentList $citados -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err
    $null = $p.Handle
    $codigo = 0
    if (-not $p.WaitForExit($limite * 1000)) {
        & taskkill.exe /T /F /PID $p.Id 2>&1 | Out-Null
        $codigo = 124
    } else {
        $p.WaitForExit()
        $codigo = $p.ExitCode
        if ($null -eq $codigo) { $codigo = 0 }
    }
    foreach ($f in @($out, $err)) {
        if (Test-Path $f) {
            $texto = [System.IO.File]::ReadAllText($f, [System.Text.Encoding]::UTF8)
            if ($texto.Length -gt 0) {
                Write-Host $texto
                [System.IO.File]::AppendAllText($log, $texto, $utf8)
                if (-not $texto.EndsWith("`n")) { [System.IO.File]::AppendAllText($log, "`n", $utf8) }
            }
        }
    }
    Remove-Item $out, $err -ErrorAction SilentlyContinue
    return $codigo
}

# Igual que bot() de tools/bot_comun.sh.
function Bot([int]$limite, [int]$partidas, [string[]]$argumentos) {
    $todos = @("--headless", "--path", ".", "--fixed-fps", "60", "--") + $argumentos + @("--partidas=$partidas", "--tiempo-real-max=$limite")
    $codigo = Correr ($limite * $partidas + 60) $todos
    if ($codigo -eq 124) { Escribir "Bot: TIEMPO AGOTADO ($limite s por partida): corrida cortada y marcada como fallo ($($argumentos -join ' '))" }
    return $codigo
}

$fallo = ""
try {
    $env:APPDATA = (Join-Path $proyecto "logs\appdata")
    $env:LOCALAPPDATA = $env:APPDATA
    New-Item -ItemType Directory -Force -Path (Join-Path $env:APPDATA "Godot") | Out-Null
    $despierto = Join-Path $proyecto "logs\.despierto.ps$PID"
    New-Item -ItemType File -Force -Path $despierto | Out-Null
    try { Start-Process powershell -ArgumentList "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "tools/despierto.ps1", "-Testigo", $despierto -WindowStyle Hidden | Out-Null } catch { }

    Escribir "== Importacion =="
    if ((Correr 300 @("--headless", "--path", ".", "--import")) -ne 0) { throw "importacion" }
    Escribir "== Pruebas =="
    if ((Correr 900 @("--headless", "--path", ".", "--fixed-fps", "60", "-s", "tests/run_tests.gd")) -ne 0) { throw "pruebas (salida distinta de 0)" }
    if ($Solo -ne "pruebas") {
        Escribir "== Bot: $Partidas partidas (escena de prueba) =="
        if ((Bot 240 $Partidas @("--bot", "--mision=prueba", "--semilla=1", "--informe=logs/bot.json")) -ne 0) { throw "bot prueba" }
        Escribir "== Bot: Mision 1 (normal) =="
        if ((Bot 600 1 @("--bot", "--mision=m1", "--semilla=1", "--informe=logs/bot-m1.json")) -ne 0) { throw "bot m1" }
        Escribir "== Bot: Mision 1 (inmortal, ruta explorar) =="
        if ((Bot 600 1 @("--bot", "--mision=m1", "--semilla=2", "--inmortal", "--ruta=explorar", "--informe=logs/bot-m1-explorar.json")) -ne 0) { throw "bot m1 explorar" }
        foreach ($m in @("m2", "m3", "m4", "m5", "m6")) {
            Escribir "== Bot: Mision $($m.Substring(1)) (inmortal, ruta normal) =="
            if ((Bot 900 1 @("--bot", "--mision=$m", "--semilla=1", "--inmortal", "--informe=logs/bot-$m.json")) -ne 0) { throw "bot $m" }
        }
        foreach ($j in @("j1", "j2", "j3", "j4", "j5", "j6")) {
            Escribir "== Bot: arena del jefe $j (inmortal) =="
            if ((Bot 300 1 @("--jefe=$j", "--inmortal", "--semilla=1", "--informe=logs/bot-$j.json")) -ne 0) { throw "bot $j" }
        }
        Escribir "== Bot: modo extra Infinito (3 rondas, inmortal) =="
        if ((Bot 600 1 @("--bot", "--modo=infinito", "--rondas=3", "--semilla=1", "--inmortal", "--informe=logs/bot-infinito.json")) -ne 0) { throw "bot infinito" }
        Escribir "== Bot: modo extra Asalto (inmortal) =="
        if ((Bot 900 1 @("--bot", "--modo=asalto", "--semilla=1", "--inmortal", "--informe=logs/bot-asalto.json")) -ne 0) { throw "bot asalto" }
        Escribir "== Bot: pista de persecucion (senuelo por los pasajes estrechos) =="
        if ((Bot 200 3 @("--bot", "--mision=persecucion", "--ruta=pasajes", "--semilla=1", "--inmortal", "--informe=logs/bot-persecucion.json")) -ne 0) { throw "bot persecucion" }
        Escribir "== Bot: pista de persecucion (overshoot: frenar para que te pasen) =="
        if ((Bot 200 3 @("--bot", "--mision=persecucion", "--ruta=overshoot", "--semilla=1", "--inmortal", "--informe=logs/bot-overshoot.json")) -ne 0) { throw "bot overshoot" }
    }
} catch {
    $fallo = "$_"
} finally {
    if ($despierto) { Remove-Item $despierto -ErrorAction SilentlyContinue }
    Remove-Item logs\.check.lock -Force -Recurse -ErrorAction SilentlyContinue
}

if ($fallo) { Escribir "CHECK FALLA: $fallo"; exit 1 }
$contenido = [System.IO.File]::ReadAllText($log, [System.Text.Encoding]::UTF8)
$malas = Select-String -Path $log -Pattern 'ERROR|WARNING' -CaseSensitive
if ($malas) { $malas | Select-Object -First 20 | ForEach-Object { Write-Host "$($_.LineNumber): $($_.Line)" }; Escribir "CHECK FALLA: hay ERROR o WARNING en logs/check.log"; exit 1 }
if (-not (Select-String -Path $log -Pattern '^Pruebas: .* \| fallos: 0' -Quiet)) { Escribir "CHECK FALLA: pruebas"; exit 1 }
if ($Solo -eq "pruebas") { Escribir "CHECK (solo pruebas) OK - no vale como check final"; exit 0 }
$limpio = "0 fuera de volumen; 0 dentro de geometria; 0 errores"
$esperados = @("$Partidas/$Partidas completadas; $limpio (prueba, normal)", "1/1 completadas; $limpio (m1, normal)", "1/1 completadas; $limpio (m1, explorar)")
foreach ($m in @("m2", "m3", "m4", "m5", "m6")) { $esperados += "1/1 completadas; $limpio ($m, normal)" }
foreach ($j in @("j1", "j2", "j3", "j4", "j5", "j6")) { $esperados += "1/1 completadas; $limpio (jefe_$j, normal)" }
$esperados += "1/1 completadas; $limpio (infinito, normal)"
$esperados += "1/1 completadas; $limpio (asalto, normal)"
$esperados += "3/3 completadas; $limpio (persecucion, pasajes)"
$esperados += "3/3 completadas; $limpio (persecucion, overshoot)"
foreach ($e in $esperados) {
    if (-not $contenido.Contains("Bot: $e")) { Escribir "CHECK FALLA: bot ($e)"; exit 1 }
}
if (-not (Select-String -Path $log -Pattern '^Overshoot OK' -Quiet)) { Escribir "CHECK FALLA: overshoot (fraccion por nivel fuera de margen en la pista de persecucion)"; exit 1 }
if (-not (Select-String -Path $log -Pattern '^Pilotaje OK' -Quiet)) { Escribir "CHECK FALLA: pilotaje (choques por nivel fuera de margen en la pista de persecucion)"; exit 1 }
Escribir "CHECK OK"
exit 0

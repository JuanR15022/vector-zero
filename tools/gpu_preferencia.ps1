# Deja "Alto rendimiento" (GPU dedicada) para build\VECTOR-ZERO.exe en Windows (HKCU, sin administrador).
# Guarda antes el valor anterior en logs\gpu_preferencia_anterior.txt. Uso: powershell -File tools\gpu_preferencia.ps1 [-Quitar]
param([switch]$Quitar)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $raiz 'build\VECTOR-ZERO.exe'
$clave = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
if (-not (Test-Path $clave)) { New-Item -Path $clave -Force | Out-Null }
$anterior = (Get-ItemProperty -Path $clave -Name $exe -ErrorAction SilentlyContinue).$exe
$copia = Join-Path $raiz 'logs\gpu_preferencia_anterior.txt'
New-Item -ItemType Directory -Force -Path (Split-Path $copia) | Out-Null
$texto = if ($null -eq $anterior) { '(sin valor)' } else { $anterior }
Add-Content -Path $copia -Value ("{0} | {1} | anterior: {2}" -f (Get-Date -Format 's'), $exe, $texto) -Encoding UTF8
if ($Quitar) {
    Remove-ItemProperty -Path $clave -Name $exe -ErrorAction SilentlyContinue
    Write-Output "Preferencia quitada para $exe (anterior: $texto)"
} else {
    Set-ItemProperty -Path $clave -Name $exe -Value 'GpuPreference=2;' -Type String
    Write-Output ("Preferencia puesta: {0} = {1} (anterior: {2})" -f $exe, (Get-ItemProperty -Path $clave -Name $exe).$exe, $texto)
}
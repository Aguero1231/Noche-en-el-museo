param([string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path)

$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "Test-ProjectStructure.ps1") -ProjectRoot $ProjectRoot

if ([string]::IsNullOrWhiteSpace($env:GODOT_BIN) -or -not (Test-Path -LiteralPath $env:GODOT_BIN -PathType Leaf)) {
    throw "GODOT_BIN no apunta a un ejecutable de Godot. Ejecuta Install-Godot.ps1 primero."
}

$logPath = Join-Path ([System.IO.Path]::GetTempPath()) "turno-noche-godot-import.log"
Write-Host "Importando recursos y validando scripts en modo headless..."
$engineOutput = & $env:GODOT_BIN --headless --editor --path $ProjectRoot --import --quit 2>&1
$exitCode = $LASTEXITCODE
$engineOutput | Tee-Object -FilePath $logPath
if ($exitCode -ne 0) {
    throw "Godot terminó con código $exitCode durante importación/validación. Registro: $logPath"
}

$fatalPattern = '(?im)(Parse Error:|Failed to load script|SCRIPT ERROR:|ERROR:)'
if (Select-String -LiteralPath $logPath -Pattern $fatalPattern -Quiet) {
    throw "Godot reportó errores de parseo/carga durante la validación. Registro: $logPath"
}

Write-Host "OK: comprobación headless completada. Esto valida importación/carga de recursos; no sustituye las pruebas manuales de juego."


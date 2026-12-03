param([string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path)

$ErrorActionPreference = "Stop"
$requiredPaths = @(
    "project.godot",
    "export_presets.cfg",
    "scenes/main_menu.tscn",
    "scenes/museum.tscn",
    "scenes/trailer.tscn",
    "scenes/ending_cinematic.tscn",
    "scripts/museum.gd",
    "scripts/enemies/anubis_boss.gd",
    "scripts/ui/trailer.gd"
)

$missing = @($requiredPaths | Where-Object { -not (Test-Path -LiteralPath (Join-Path $ProjectRoot $_) -PathType Leaf) })
if ($missing.Count -gt 0) {
    throw "Faltan archivos esenciales del proyecto: $($missing -join ', ')"
}

$projectConfig = Get-Content -LiteralPath (Join-Path $ProjectRoot "project.godot") -Raw
if ($projectConfig -notmatch '(?m)^config/features=PackedStringArray\("4\.7"') {
    throw "La versión principal del proyecto ya no coincide con Godot 4.7; actualiza la versión fijada de CI de forma coordinada."
}

$presetConfig = Get-Content -LiteralPath (Join-Path $ProjectRoot "export_presets.cfg") -Raw
if ($presetConfig -notmatch '(?m)^name="dododo"\r?\nplatform="Windows Desktop"') {
    throw "No se encontró el preset de exportación Windows Desktop llamado 'dododo'."
}
if ($presetConfig -notmatch '(?m)^export_path="build/windows/TurnoDeNoche\.exe"') {
    throw "El destino del preset Windows debe ser relativo: build/windows/TurnoDeNoche.exe."
}

Write-Host "OK: estructura, escenas requeridas y preset Windows."

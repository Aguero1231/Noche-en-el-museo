param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path,
    [string]$Preset = "dododo"
)

$ErrorActionPreference = "Stop"
if ([string]::IsNullOrWhiteSpace($env:GODOT_BIN) -or -not (Test-Path -LiteralPath $env:GODOT_BIN -PathType Leaf)) {
    throw "GODOT_BIN no está definido."
}

$outputDirectory = Join-Path $ProjectRoot "build\windows"
$executablePath = Join-Path $outputDirectory "TurnoDeNoche.exe"
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
Remove-Item -LiteralPath $executablePath -Force -ErrorAction SilentlyContinue

Write-Host "Exportando preset '$Preset' en modo release..."
& $env:GODOT_BIN --headless --path $ProjectRoot --export-release $Preset $executablePath
if ($LASTEXITCODE -ne 0) {
    throw "La exportación de Godot falló con código $LASTEXITCODE."
}
if (-not (Test-Path -LiteralPath $executablePath -PathType Leaf) -or (Get-Item -LiteralPath $executablePath).Length -lt 1MB) {
    throw "El ejecutable exportado no existe o su tamaño parece inválido: $executablePath"
}

Write-Host "OK: ejecutable Windows generado en $executablePath"

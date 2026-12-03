param(
    [string]$GodotVersion = "4.7.2",
    [string]$InstallRoot = ""
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($InstallRoot)) {
    $InstallRoot = if ($env:RUNNER_TEMP) { Join-Path $env:RUNNER_TEMP "godot-ci" } else { Join-Path $env:TEMP "godot-ci" }
}

$releaseTag = "$GodotVersion-stable"
$releaseBase = "https://github.com/godotengine/godot/releases/download/$releaseTag"
$editorArchive = "Godot_v${GodotVersion}-stable_win64.exe.zip"
$templatesArchive = "Godot_v${GodotVersion}-stable_export_templates.tpz"
$editorZipPath = Join-Path $InstallRoot $editorArchive
$templatesPath = Join-Path $InstallRoot $templatesArchive
$editorDirectory = Join-Path $InstallRoot "editor"
$templateStage = Join-Path $InstallRoot "templates-stage"

New-Item -ItemType Directory -Path $InstallRoot, $editorDirectory, $templateStage -Force | Out-Null

Write-Host "Descargando Godot $GodotVersion y sus plantillas oficiales..."
Invoke-WebRequest -Uri "$releaseBase/$editorArchive" -OutFile $editorZipPath
Invoke-WebRequest -Uri "$releaseBase/$templatesArchive" -OutFile $templatesPath
Expand-Archive -LiteralPath $editorZipPath -DestinationPath $editorDirectory -Force
Expand-Archive -LiteralPath $templatesPath -DestinationPath $templateStage -Force

$godotExecutable = Get-ChildItem -LiteralPath $editorDirectory -Filter "Godot_v${GodotVersion}-stable_win64.exe" -File -Recurse | Select-Object -First 1
if (-not $godotExecutable) {
    throw "No se encontró el ejecutable de Godot $GodotVersion en el archivo oficial descargado."
}

$templateSource = Join-Path $templateStage "templates"
if (-not (Test-Path -LiteralPath $templateSource)) {
    throw "El paquete de plantillas no contiene la carpeta templates esperada."
}

$templateDestination = Join-Path $env:APPDATA "Godot\export_templates\$GodotVersion.stable"
New-Item -ItemType Directory -Path $templateDestination -Force | Out-Null
Copy-Item -Path (Join-Path $templateSource "*") -Destination $templateDestination -Recurse -Force

$requiredTemplate = Join-Path $templateDestination "windows_release_x86_64.exe"
if (-not (Test-Path -LiteralPath $requiredTemplate)) {
    throw "Falta la plantilla Windows release x86_64 en $templateDestination."
}

if ($env:GITHUB_ENV) {
    "GODOT_BIN=$($godotExecutable.FullName)" | Out-File -FilePath $env:GITHUB_ENV -Encoding utf8 -Append
}
$env:GODOT_BIN = $godotExecutable.FullName

Write-Host "Godot listo: $env:GODOT_BIN"
Write-Host "Plantillas instaladas en: $templateDestination"

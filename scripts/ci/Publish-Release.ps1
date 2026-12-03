param(
    [string]$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path,
    [string]$Tag = $env:GITHUB_REF_NAME
)

$ErrorActionPreference = "Stop"
if ($Tag -notmatch '^v\d+\.\d+\.\d+$') {
    throw "La publicación requiere una etiqueta semver con formato vMAJOR.MINOR.PATCH; recibido: '$Tag'."
}
if ([string]::IsNullOrWhiteSpace($env:GH_TOKEN)) {
    throw "GH_TOKEN debe recibir el GITHUB_TOKEN del workflow."
}

$archive = Join-Path $ProjectRoot "build\release\TurnoDeNoche-Windows-x64.zip"
if (-not (Test-Path -LiteralPath $archive -PathType Leaf)) {
    throw "No se encontró el ZIP probado que se va a publicar: $archive"
}
$checksumPath = "$archive.sha256"
$hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash.ToLowerInvariant()
"$hash  TurnoDeNoche-Windows-x64.zip" | Set-Content -LiteralPath $checksumPath -Encoding ascii

Write-Host "Publicando $Tag con el ZIP de Windows y su checksum SHA-256..."
gh release create $Tag $archive $checksumPath --title "Turno de Noche: El Museo $Tag" --generate-notes --verify-tag
if ($LASTEXITCODE -ne 0) {
    throw "gh release create falló con código $LASTEXITCODE."
}
Write-Host "OK: versión $Tag publicada en GitHub Releases."

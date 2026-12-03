# CI/CD de Turno de Noche: El Museo

## Flujo

- `pull_request` a `main`: prepara Godot 4.7.2, importa y valida el proyecto, exporta Windows x64 y conserva el ZIP como artefacto temporal.
- `push` a `main`: repite esas comprobaciones y deja un artefacto de compilación descargable desde la ejecución de Actions.
- Etiqueta `vMAJOR.MINOR.PATCH`: vuelve a construir el mismo commit; tras el éxito, el job `publish-release` publica el ZIP y el checksum SHA-256 en GitHub Releases dentro del entorno `production`.
- `workflow_dispatch`: permite ejecutar validación y exportación manual; no publica una versión si no es una ejecución de etiqueta.

## Scripts

- `scripts/ci/Install-Godot.ps1`: descarga el editor y las plantillas oficiales de la versión fijada e instala las plantillas para Windows x86_64.
- `scripts/ci/Test-ProjectStructure.ps1`: verifica escenas, scripts esenciales, versión de Godot y preset de exportación.
- `scripts/ci/Test-Release.ps1`: ejecuta la comprobación estructural y la importación headless de Godot; falla ante errores de carga o parseo.
- `scripts/ci/Build-Windows.ps1`: exporta `dododo` como `build/windows/TurnoDeNoche.exe`.
- `scripts/ci/Publish-Release.ps1`: valida el tag, calcula el checksum y crea la versión en GitHub Releases.

## Operación

No se necesita registrar una clave de despliegue: el workflow usa `GITHUB_TOKEN`, con lectura para CI y permiso `contents: write` limitado al job que publica. GitHub crea o asocia el entorno `production` al ejecutar el job. Para requerir aprobación o restringir tags, configura las reglas del entorno en el repositorio. La publicación remota inicia al subir un tag, por ejemplo `git tag v0.1.1` seguido de `git push origin v0.1.1`.

La verificación headless comprueba importación y carga; no simula una partida ni sustituye una revisión manual en Windows. Las métricas de FPS, crashes y tiempo real hasta el menú no se recopilan automáticamente todavía.

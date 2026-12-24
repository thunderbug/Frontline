param(
    [string]$Source = "maps/siltworks",
    [string]$Output = "exports/maps/siltworks-1.1.0.frontline-map"
)

$ErrorActionPreference = "Stop"
if (-not (Test-Path $Source)) { throw "Map source directory not found: $Source" }
$manifest = Join-Path $Source "manifest.json"
if (-not (Test-Path $manifest)) { throw "Map manifest not found: $manifest" }
$outputDirectory = Split-Path -Parent $Output
New-Item -ItemType Directory -Force $outputDirectory | Out-Null
$temporaryZip = "$Output.zip"
if (Test-Path $temporaryZip) { Remove-Item $temporaryZip -Force }
Compress-Archive -Path (Join-Path $Source "*") -DestinationPath $temporaryZip -CompressionLevel Optimal
Move-Item -Force $temporaryZip $Output
$hash = (Get-FileHash -Algorithm SHA256 $Output).Hash.ToLowerInvariant()
Write-Output "Package: $Output"
Write-Output "SHA-256: $hash"

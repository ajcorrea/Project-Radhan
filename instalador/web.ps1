# Project Radhan - execucao remota (AJCorrea, github.com/ajcorrea/Victory-NVIDIA, GPL-3.0)
#
#   irm https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/web.ps1 | iex
#
# Desde a v2.0 o instalador virou o launcher Project Radhan (so exe). Este script baixa o Project-Radhan.exe
# da ultima release para %TEMP%\Project-Radhan, confere o SHA-256 com o SHA256SUMS.txt da mesma release e abre.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$base = 'https://github.com/ajcorrea/Victory-NVIDIA/releases/latest/download'
$dir = Join-Path $env:TEMP 'Project-Radhan'
New-Item -ItemType Directory -Force $dir | Out-Null
Write-Host 'Baixando o Project Radhan (ultima release)...' -ForegroundColor Cyan
foreach ($f in 'Project-Radhan.exe', 'SHA256SUMS.txt') {
    Invoke-WebRequest -Uri "$base/$f" -OutFile (Join-Path $dir $f) -UseBasicParsing
}
$somas = @{}
foreach ($l in Get-Content (Join-Path $dir 'SHA256SUMS.txt')) {
    if ($l -match '^([0-9A-Fa-f]{64})\s+(\S+)$') { $somas[$Matches[2]] = $Matches[1].ToUpper() }
}
$h = (Get-FileHash (Join-Path $dir 'Project-Radhan.exe') -Algorithm SHA256).Hash
if ($somas['Project-Radhan.exe'] -ne $h) { throw "Project-Radhan.exe nao confere com o SHA256SUMS.txt da release (baixado: $h)." }
Write-Host 'SHA-256 conferido. Abrindo o Project Radhan...' -ForegroundColor Green
Start-Process (Join-Path $dir 'Project-Radhan.exe')

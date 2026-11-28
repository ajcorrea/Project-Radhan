# Instalador VIctory-NVIDIA - execucao remota (AJCorrea, github.com/ajcorrea/Victory-NVIDIA, GPL-3.0)
#
#   irm https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/web.ps1 | iex
#
# Baixa o instalar-victory.ps1 da ultima release para %TEMP%\Instalador-VIctory, confere o SHA-256
# com o SHA256SUMS.txt da mesma release e abre no Windows PowerShell em modo STA (a tela e WPF).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$base = 'https://github.com/ajcorrea/Victory-NVIDIA/releases/latest/download'
$dir = Join-Path $env:TEMP 'Instalador-VIctory'
New-Item -ItemType Directory -Force $dir | Out-Null
Write-Host 'Baixando o instalador do VIctory-NVIDIA (ultima release)...' -ForegroundColor Cyan
foreach ($f in 'instalar-victory.ps1', 'SHA256SUMS.txt') {
    Invoke-WebRequest -Uri "$base/$f" -OutFile (Join-Path $dir $f) -UseBasicParsing
}
$somas = @{}
foreach ($l in Get-Content (Join-Path $dir 'SHA256SUMS.txt')) {
    if ($l -match '^([0-9A-Fa-f]{64})\s+(\S+)$') { $somas[$Matches[2]] = $Matches[1].ToUpper() }
}
foreach ($f in 'instalar-victory.ps1') {
    $h = (Get-FileHash (Join-Path $dir $f) -Algorithm SHA256).Hash
    if ($somas[$f] -ne $h) { throw "$f nao confere com o SHA256SUMS.txt da release (baixado: $h)." }
}
Write-Host 'SHA-256 conferido. Abrindo o instalador...' -ForegroundColor Green
Start-Process powershell.exe -ArgumentList @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$(Join-Path $dir 'instalar-victory.ps1')`"", '-ViaWeb')

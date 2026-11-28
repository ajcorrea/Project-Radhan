<#
  gerar-exe.ps1 - gera o Instalador-VIctory.exe a partir do instalar-victory.ps1
  AJCorrea - https://github.com/ajcorrea/Victory-NVIDIA (GPL-3.0)

  Usa o ps2exe (o mesmo motor do Win-PS2EXE), da PowerShell Gallery: https://github.com/MScholtes/PS2EXE
  Opções: -noConsole (sem janela preta), -noOutput (sem caixas de mensagem do Write-Host),
          -STA (exigido pelo WPF), ícone AJCorrea.ico e os dados de versão do arquivo.

  No PC:     dois cliques em gerar-exe.cmd
  No GitHub: .github/workflows/instalador.yml chama  .\instalador\gerar-exe.ps1 -CI -Versao 1.0.0.0
#>
param(
    [switch]$CI,
    [string]$Versao = '1.0.0.0'
)
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
$log = Join-Path $PSScriptRoot 'gerar-exe.log'
if (-not $CI) { try { Start-Transcript -Path $log -Force | Out-Null } catch {} }
$ok = $false
try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    if (-not (Get-Module -ListAvailable -Name ps2exe)) {
        Write-Host 'Instalando o módulo ps2exe da PowerShell Gallery (só para o usuário atual)...' -ForegroundColor Cyan
        if (-not (Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue | Where-Object { $_.Version -ge [version]'2.8.5.201' })) {
            Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
        }
        Install-Module -Name ps2exe -Scope CurrentUser -Force -AllowClobber
    }
    Import-Module ps2exe -Force
    Write-Host ("ps2exe {0}" -f (Get-Module ps2exe).Version) -ForegroundColor Cyan

    foreach ($f in 'instalar-victory.ps1', 'AJCorrea.ico') {
        if (-not (Test-Path (Join-Path $PSScriptRoot $f))) { throw "falta o arquivo $f nesta pasta" }
    }
    $saida = Join-Path $PSScriptRoot 'Instalador-VIctory.exe'
    $opcoes = @{
        inputFile   = (Join-Path $PSScriptRoot 'instalar-victory.ps1')
        outputFile  = $saida
        iconFile    = (Join-Path $PSScriptRoot 'AJCorrea.ico')
        noConsole   = $true
        noOutput    = $true
        STA         = $true
        title       = 'Instalador VIctory-NVIDIA'
        description = 'Instalador do VIctory-NVIDIA - AJCorrea'
        company     = 'AJCorrea'
        product     = 'Instalador VIctory-NVIDIA'
        copyright   = 'AJCorrea - github.com/ajcorrea/Victory-NVIDIA (GPL-3.0)'
        version     = $Versao
    }
    Invoke-ps2exe @opcoes
    if (-not (Test-Path $saida)) { throw 'o ps2exe terminou sem gerar o .exe' }
    $i = Get-Item $saida
    Write-Host ''
    Write-Host ("PRONTO: {0} ({1:N1} MB), versão {2}" -f $i.FullName, ($i.Length / 1MB), $Versao) -ForegroundColor Green
    Write-Host ("SHA-256: {0}" -f (Get-FileHash $saida -Algorithm SHA256).Hash)
    $ok = $true
} catch {
    Write-Host ''
    Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
} finally {
    if (-not $CI) { try { Stop-Transcript | Out-Null } catch {} }
}
if ($CI) { if ($ok) { exit 0 } else { exit 1 } }
Write-Host ''
Write-Host "Log: $log"
if (-not $ok) { Read-Host 'Enter para fechar' | Out-Null } else { Start-Sleep -Seconds 4 }

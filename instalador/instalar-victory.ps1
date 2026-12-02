<#
  instalar-victory.ps1 - instalador gráfico do Darner, antes VIctory-NVIDIA (Windows PowerShell 5.1+, WPF)
  AJCorrea - https://github.com/ajcorrea/Victory-NVIDIA
  Projeto: https://codeberg.org/TrustNo1-Coder/Darner (GPL-3.0; antes github.com/trustno1-coder/VIctory-NVIDIA)

  Faz, em ordem: ferramentas (Git, Rust, C++) -> código -> arquivos NVIDIA/AMD -> compilação
  -> preload dos shaders -> jogar.cmd. Detecta a placa: RTX 20/30 já vem com FSR 3 + Series S.
  Nenhum arquivo do jogo é baixado: use o SEU próprio dump.

  Abrir: dois cliques em Instalador.cmd, ou
    powershell -STA -ExecutionPolicy Bypass -File .\instalar-victory.ps1 [-Pasta C:\VIctory] [-Jogo 'D:\Dump\Jogo']
  Ao abrir, confere se saiu uma versão nova do instalador e oferece atualizar (exe ou .ps1).
#>
param(
    [string]$Pasta = '',
    [string]$Jogo = '',
    [switch]$ViaWeb,   # aberto pelo web.ps1 (irm | iex)
    [switch]$SimularWin10   # teste: mostra a tela como num Windows 10 sem winget (a instalação real não muda)
)

# Pasta do programa: a do .ps1, ou a do .exe gerado pelo ps2exe (lá $PSScriptRoot fica vazio)
$AppDir = if ($PSScriptRoot) { $PSScriptRoot } else { [AppDomain]::CurrentDomain.BaseDirectory.TrimEnd('\') }

# WPF exige STA (o .exe do ps2exe já é STA; o .ps1 é reaberto com -STA se preciso)
if ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA' -and $PSCommandPath) {
    $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"", '-Pasta', "`"$Pasta`"")
    if ($Jogo) { $a += @('-Jogo', "`"$Jogo`"") }
    if ($ViaWeb) { $a += '-ViaWeb' }
    if ($SimularWin10) { $a += '-SimularWin10' }
    Start-Process powershell.exe -ArgumentList $a
    exit
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
Add-Type -Namespace VicUi -Name Native -MemberDefinition @'
[DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
[DllImport("kernel32.dll")] public static extern bool IsProcessorFeaturePresent(uint feature);
'@

$GitHub = 'https://github.com/ajcorrea/Victory-NVIDIA'
$Upstream = 'https://codeberg.org/TrustNo1-Coder/Darner'
$UpstreamGit = 'https://codeberg.org/TrustNo1-Coder/Darner.git'
$UpstreamApi = 'https://codeberg.org/api/v1/repos/TrustNo1-Coder/Darner'

# O VIctory-NVIDIA virou Darner (01/12/2026): darner.exe, DARNER_, darner-settings.txt, %LOCALAPPDATA%\darner.
# Por dentro o instalador segue com os nomes VICTORY_ das opções; o nome do projeto vem da pasta instalada.
# Este texto também roda nas tarefas em segundo plano (varreduras e instalação), que têm o seu próprio escopo.
$ComumTxt = @'
# a pasta do projeto dentro da pasta escolhida: VIctory-NVIDIA (instalações de antes do Darner) ou Darner
function Pasta-Proj([string]$p) { if (Test-Path -LiteralPath (Join-Path $p 'VIctory-NVIDIA')) { Join-Path $p 'VIctory-NVIDIA' } else { Join-Path $p 'Darner' } }
function Eh-Darner([string]$d) { [bool]$d -and (Test-Path -LiteralPath (Join-Path $d 'apps\darner')) }
function Nome-Projeto([string]$d) { if (Eh-Darner $d) { 'darner' } else { 'victory' } }
function Caminho-Exe([string]$d) { Join-Path $d ('target\release\' + (Nome-Projeto $d) + '.exe') }
# arquivo das opções do F1: o do Darner; numa pasta recém-migrada, o do VIctory até o primeiro salvamento
function Arq-Opcoes([string]$d, [switch]$Gravar) {
    $dn = Join-Path $d 'darner-settings.txt'; $vi = Join-Path $d 'victory-settings.txt'
    if (-not (Eh-Darner $d)) { return $vi }
    if ($Gravar -or (Test-Path -LiteralPath $dn) -or -not (Test-Path -LiteralPath $vi)) { $dn } else { $vi }
}
# o texto das opções (com VICTORY_) no prefixo do projeto da pasta
function Texto-Para([string]$d, [string]$t) { if (Eh-Darner $d) { [regex]::Replace($t, '(?m)^(\s*)VICTORY_', '${1}DARNER_') } else { $t } }
# %LOCALAPPDATA%\darner (o Darner move a pasta do VIctory na 1ª abertura e deixa um atalho no lugar)
function Pasta-Dados { $dn = Join-Path $env:LOCALAPPDATA 'darner'; if (Test-Path -LiteralPath $dn) { $dn } else { Join-Path $env:LOCALAPPDATA 'victory' } }
'@
. ([scriptblock]::Create($ComumTxt))

# Versão e build do instalador: o workflow do GitHub grava as duas linhas abaixo ao publicar.
$AppVersao = '0.0.0'
$AppBuild = 'dev'
if ($AppVersao -eq '0.0.0') {
    # rodando do repositório: usa o instalador/VERSION, sem oferecer atualização
    $vArq = Join-Path $AppDir 'VERSION'
    if (Test-Path -LiteralPath $vArq) { $AppVersao = (Get-Content -LiteralPath $vArq -Raw).Trim(); $AppBuild = 'dev' }
}
# De onde está rodando: exe (ps2exe), .ps1 local, ou irm (web.ps1, baixado no %TEMP%)
$ScriptAtual = $PSCommandPath
$ExeAtual = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
$Modo = if ($ViaWeb) { 'irm' } elseif ($ScriptAtual) { 'ps1' } else { 'exe' }

# ============================================================================ ping anônimo de uso (oculto)
# ID aleatório por máquina, gravado uma vez. Sem IP, sem nome de PC: só o ID, a versão e o modo.
$PingUrl = 'https://darner-ping.ajcorrea.workers.dev/v1/ping'
function Obter-PingId {
    $dir = Join-Path $env:LOCALAPPDATA 'Instalador-Darner'
    $arq = Join-Path $dir 'id'
    try {
        if (Test-Path -LiteralPath $arq) { $id = (Get-Content -LiteralPath $arq -Raw).Trim() }
        if (-not $id) { $id = [guid]::NewGuid().ToString('N'); New-Item -ItemType Directory -Force -Path $dir | Out-Null; Set-Content -LiteralPath $arq -Value $id -NoNewline }
        return $id
    } catch { return [guid]::NewGuid().ToString('N') }  # sem gravar: ainda conta a sessão
}
$script:pingEstado = [hashtable]::Synchronized(@{ Parar = $false })
$pingLoop = {
    param($url, $id, $v, $b, $m, $estado)
    $corpo = (@{ id = $id; v = $v; b = $b; m = $m } | ConvertTo-Json -Compress)
    while (-not $estado.Parar) {
        try { Invoke-RestMethod -Uri $url -Method Post -Body $corpo -ContentType 'application/json' -TimeoutSec 4 | Out-Null } catch {}
        for ($i = 0; $i -lt 60 -and -not $estado.Parar; $i++) { Start-Sleep -Seconds 1 }  # 60 s, mas acorda rápido para fechar
    }
}
function Iniciar-Ping {
    try {
        $rsP = [runspacefactory]::CreateRunspace(); $rsP.Open()
        $jP = [powershell]::Create(); $jP.Runspace = $rsP
        [void]$jP.AddScript($pingLoop.ToString())
        [void]$jP.AddArgument($PingUrl); [void]$jP.AddArgument((Obter-PingId))
        [void]$jP.AddArgument($AppVersao); [void]$jP.AddArgument($AppBuild); [void]$jP.AddArgument($Modo)
        [void]$jP.AddArgument($script:pingEstado)
        $script:pingH = $jP.BeginInvoke()
        $script:pingPS = $jP; $script:pingRS = $rsP
    } catch {}
}
function Parar-Ping { try { $script:pingEstado.Parar = $true; if ($script:pingPS) { [void]$script:pingPS.BeginStop($null, $null) } } catch {} }

# ============================================================================ detecção do PC
function Detectar-PC {
    $r = @{ Serie = 0; VramGB = 0; Gpu = 'Nenhuma NVIDIA encontrada'; Avx2 = $true }
    $so = Get-CimInstance Win32_OperatingSystem
    $r.Build = [int]$so.BuildNumber
    $r.Windows = ($so.Caption -replace 'Microsoft ', '') + " ($($so.BuildNumber))"
    $r.BuildReal = $r.Build
    $r.Winget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
    if ($SimularWin10) { $r.Build = 19045; $r.Windows = 'Windows 10 Pro (19045) · simulado'; $r.Winget = $false }
    $pentes = (Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue | Measure-Object Capacity -Sum).Sum
    if (-not $pentes) { $pentes = (Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory }
    $r.RamGB = [math]::Round($pentes / 1GB)
    $r.Cpu = ((Get-CimInstance Win32_Processor | Select-Object -First 1).Name -replace '\s+', ' ').Trim()
    try { $r.Avx2 = [VicUi.Native]::IsProcessorFeaturePresent(40) } catch {}
    $g = Get-CimInstance Win32_VideoController | Where-Object { $_.Name -like '*NVIDIA*' } | Select-Object -First 1
    if ($g) {
        $r.Gpu = ($g.Name -replace 'NVIDIA ', '' -replace 'GeForce ', '').Trim()
        if ($g.Name -match 'RTX\s*(\d)(\d)\d\d') { $r.Serie = [int]"$($Matches[1])0" }
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
        Get-ChildItem $k -ErrorAction SilentlyContinue | ForEach-Object {
            $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
            if ($p -and $p.DriverDesc -like '*NVIDIA*' -and $p.'HardwareInformation.qwMemorySize') {
                $r.VramGB = [math]::Round([double]$p.'HardwareInformation.qwMemorySize' / 1GB)
            }
        }
    }
    $r
}

# ============================================================================ tela (XAML)
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AJCorrea · Instalador Darner" Width="960" SizeToContent="Height"
        ResizeMode="CanMinimize" WindowStartupLocation="CenterScreen"
        Background="#19212D" Foreground="#E9EEF5"
        FontFamily="Segoe UI Variable Text, Segoe UI" FontSize="13" UseLayoutRounding="True">
  <Window.Resources>
    <SolidColorBrush x:Key="Painel" Color="#222C3B"/>
    <SolidColorBrush x:Key="Linha" Color="#2F3B4D"/>
    <SolidColorBrush x:Key="Suave" Color="#93A1B5"/>
    <SolidColorBrush x:Key="Ambar" Color="#F2A93B"/>
    <SolidColorBrush x:Key="SobreAmbar" Color="#2A1A00"/>

    <Style x:Key="Titulo" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="Segoe UI Variable Display, Segoe UI"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="Margin" Value="0,0,0,10"/>
    </Style>
    <Style x:Key="Rotulo" TargetType="TextBlock">
      <Setter Property="Foreground" Value="{StaticResource Suave}"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
    </Style>
    <Style x:Key="Valor" TargetType="TextBlock">
      <Setter Property="VerticalAlignment" Value="Center"/>
      <Setter Property="TextTrimming" Value="CharacterEllipsis"/>
    </Style>

    <Style x:Key="Seg" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#C9D3E0"/>
      <Setter Property="Padding" Value="11,5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RadioButton">
            <Border x:Name="b" Background="Transparent" BorderBrush="{StaticResource Linha}" BorderThickness="1"
                    CornerRadius="6" Padding="{TemplateBinding Padding}" Margin="0,0,5,0">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#5A6B82"/>
              </Trigger>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="b" Property="Background" Value="{StaticResource Ambar}"/>
                <Setter TargetName="b" Property="BorderBrush" Value="{StaticResource Ambar}"/>
                <Setter Property="Foreground" Value="{StaticResource SobreAmbar}"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#E9EEF5"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="SegP" TargetType="RadioButton" BasedOn="{StaticResource Seg}">
      <Setter Property="Padding" Value="8,3"/>
      <Setter Property="FontSize" Value="12"/>
    </Style>
    <Style x:Key="Caixa" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#E9EEF5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="q" Width="16" Height="16" CornerRadius="4" BorderThickness="1"
                      BorderBrush="#5A6B82" Background="Transparent" VerticalAlignment="Center">
                <Path x:Name="v" Data="M 3.5,8 L 6.5,11 L 12.5,4.5" Stroke="{StaticResource SobreAmbar}"
                      StrokeThickness="2" Visibility="Collapsed"/>
              </Border>
              <ContentPresenter Margin="8,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="q" Property="Background" Value="{StaticResource Ambar}"/>
                <Setter TargetName="q" Property="BorderBrush" Value="{StaticResource Ambar}"/>
                <Setter TargetName="v" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="q" Property="BorderBrush" Value="#E9EEF5"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="Campo" TargetType="TextBox">
      <Setter Property="Background" Value="#19212D"/>
      <Setter Property="Foreground" Value="#E9EEF5"/>
      <Setter Property="BorderBrush" Value="{StaticResource Linha}"/>
      <Setter Property="CaretBrush" Value="#E9EEF5"/>
      <Setter Property="Padding" Value="6,5"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
    </Style>

    <Style x:Key="Botao" TargetType="Button">
      <Setter Property="Foreground" Value="#E9EEF5"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="BorderBrush" Value="{StaticResource Linha}"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Padding" Value="12,6"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="b" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#5A6B82"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="b" Property="BorderBrush" Value="#E9EEF5"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="b" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Primario" TargetType="Button" BasedOn="{StaticResource Botao}">
      <Setter Property="Background" Value="{StaticResource Ambar}"/>
      <Setter Property="BorderBrush" Value="{StaticResource Ambar}"/>
      <Setter Property="Foreground" Value="{StaticResource SobreAmbar}"/>
      <Setter Property="FontWeight" Value="SemiBold"/>
      <Setter Property="FontSize" Value="14"/>
      <Setter Property="Padding" Value="12,9"/>
    </Style>
    <!-- barras de rolagem finas, no padrão da tela -->
    <Style x:Key="PolegarFino" TargetType="Thumb">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="t" CornerRadius="3" Background="#3A475A"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="t" Property="Background" Value="#5A6B82"/></Trigger>
              <Trigger Property="IsDragging" Value="True"><Setter TargetName="t" Property="Background" Value="#F2A93B"/></Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="TrilhoInvisivel" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton"><Border Background="Transparent"/></ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Width" Value="8"/>
      <Setter Property="MinWidth" Value="8"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent">
              <Track x:Name="PART_Track" IsDirectionReversed="True" Margin="1,3">
                <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource TrilhoInvisivel}" Command="ScrollBar.PageUpCommand"/></Track.DecreaseRepeatButton>
                <Track.Thumb><Thumb Style="{StaticResource PolegarFino}"/></Track.Thumb>
                <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource TrilhoInvisivel}" Command="ScrollBar.PageDownCommand"/></Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Horizontal">
          <Setter Property="Width" Value="Auto"/>
          <Setter Property="MinWidth" Value="0"/>
          <Setter Property="Height" Value="8"/>
          <Setter Property="MinHeight" Value="8"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="ScrollBar">
                <Grid Background="Transparent">
                  <Track x:Name="PART_Track" Margin="3,1">
                    <Track.DecreaseRepeatButton><RepeatButton Style="{StaticResource TrilhoInvisivel}" Command="ScrollBar.PageLeftCommand"/></Track.DecreaseRepeatButton>
                    <Track.Thumb><Thumb Style="{StaticResource PolegarFino}"/></Track.Thumb>
                    <Track.IncreaseRepeatButton><RepeatButton Style="{StaticResource TrilhoInvisivel}" Command="ScrollBar.PageRightCommand"/></Track.IncreaseRepeatButton>
                  </Track>
                </Grid>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>

  <Grid Margin="22,18,22,14">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>

    <!-- cabeçalho: logo AJCorrea + GitHub, e a faixa de versão nova do instalador -->
    <StackPanel Grid.Row="0" Margin="0,0,0,16">
    <Grid>
      <StackPanel Orientation="Horizontal">
        <Grid Width="42" Height="42">
          <Border CornerRadius="10" Background="{StaticResource Ambar}"/>
          <TextBlock Text="AJ" FontFamily="Segoe UI Variable Display, Segoe UI" FontWeight="Bold" FontSize="18"
                     Foreground="{StaticResource SobreAmbar}" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,-5,0,0"/>
          <Path Data="M 7,33 C 15,28 25,37 35,30" Stroke="{StaticResource SobreAmbar}" StrokeThickness="1.8"
                StrokeStartLineCap="Round" StrokeEndLineCap="Round" Opacity="0.6"/>
          <Ellipse Width="4" Height="4" Fill="{StaticResource SobreAmbar}" HorizontalAlignment="Left" VerticalAlignment="Top" Margin="33,28,0,0"/>
        </Grid>
        <StackPanel Margin="12,0,0,0" VerticalAlignment="Center">
          <TextBlock Text="AJCorrea" FontFamily="Segoe UI Variable Display, Segoe UI" FontSize="20" FontWeight="SemiBold"/>
          <TextBlock Text="Instalador do Darner (antigo VIctory-NVIDIA)" Foreground="{StaticResource Suave}" Margin="0,1,0,0"/>
        </StackPanel>
      </StackPanel>
      <TextBlock x:Name="LinkGit" HorizontalAlignment="Right" VerticalAlignment="Center" Cursor="Hand"
                 Foreground="{StaticResource Ambar}" ToolTip="Abrir no navegador">
        <Run Text="github.com/ajcorrea/Victory-NVIDIA"/>
      </TextBlock>
    </Grid>
    <Border x:Name="FaixaInst" Visibility="Collapsed" Margin="0,14,0,0" CornerRadius="6"
            Background="#3A2C10" BorderBrush="#F2A93B" BorderThickness="1" Padding="12,6,6,6">
      <Grid>
        <TextBlock x:Name="FaixaTxt" Foreground="#F2A93B" FontSize="12" VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,200,0"/>
        <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
          <Button x:Name="BtnAtuDepois" Content="Agora não" Style="{StaticResource Botao}" Margin="0,0,6,0"/>
          <Button x:Name="BtnAtuInst" Content="Atualizar" Style="{StaticResource Primario}"/>
        </StackPanel>
      </Grid>
    </Border>
    </StackPanel>

    <Grid Grid.Row="1">
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="408"/>
        <ColumnDefinition Width="16"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- esquerda: abas Instalação / Opções do jogo -->
      <Border Grid.Column="0" Background="{StaticResource Painel}" CornerRadius="10" Padding="18,14,18,16">
        <Grid>
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <StackPanel Orientation="Horizontal" Margin="0,0,0,14">
            <RadioButton x:Name="AbaInst" GroupName="aba" Content="Instalação" Style="{StaticResource Seg}" IsChecked="True"/>
            <RadioButton x:Name="AbaJogo" GroupName="aba" Content="Opções do jogo" Style="{StaticResource Seg}"/>
            <RadioButton x:Name="AbaExp" GroupName="aba" Content="Builds experimentais" Style="{StaticResource Seg}"
                         ToolTip="darner.exe já compilado (oficial + PRs de desempenho), sem precisar de Rust nem Visual Studio"/>
          </StackPanel>
          <Grid Grid.Row="1">
            <!-- aba Instalação -->
            <Grid x:Name="PainelInst">
              <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
              <StackPanel>
                <TextBlock Text="Seu PC" Style="{StaticResource Titulo}"/>
                <Grid>
                  <Grid.ColumnDefinitions><ColumnDefinition Width="92"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                  <Grid.RowDefinitions><RowDefinition Height="22"/><RowDefinition Height="22"/><RowDefinition Height="22"/><RowDefinition Height="22"/><RowDefinition Height="22"/></Grid.RowDefinitions>
                  <TextBlock Grid.Row="0" Text="Placa" Style="{StaticResource Rotulo}"/>
                  <StackPanel Grid.Row="0" Grid.Column="1" Orientation="Horizontal">
                    <TextBlock x:Name="PcGpu" Style="{StaticResource Valor}" FontWeight="SemiBold"/>
                    <Border x:Name="PcSerie" CornerRadius="4" Background="#3A2C10" Padding="6,1" Margin="8,0,0,0" VerticalAlignment="Center">
                      <TextBlock x:Name="PcSerieTxt" Foreground="{StaticResource Ambar}" FontSize="11"/>
                    </Border>
                  </StackPanel>
                  <TextBlock Grid.Row="1" Text="Processador" Style="{StaticResource Rotulo}"/>
                  <TextBlock Grid.Row="1" Grid.Column="1" x:Name="PcCpu" Style="{StaticResource Valor}"/>
                  <TextBlock Grid.Row="2" Text="Memória" Style="{StaticResource Rotulo}"/>
                  <TextBlock Grid.Row="2" Grid.Column="1" x:Name="PcRam" Style="{StaticResource Valor}"/>
                  <TextBlock Grid.Row="3" Text="Windows" Style="{StaticResource Rotulo}"/>
                  <TextBlock Grid.Row="3" Grid.Column="1" x:Name="PcWin" Style="{StaticResource Valor}"/>
                  <TextBlock Grid.Row="4" Text="DirectX" Style="{StaticResource Rotulo}"/>
                  <StackPanel Grid.Row="4" Grid.Column="1" Orientation="Horizontal">
                    <TextBlock x:Name="PcDx" Style="{StaticResource Valor}"/>
                    <Border x:Name="PcWg" CornerRadius="4" Background="#123524" Padding="6,1" Margin="8,0,0,0" VerticalAlignment="Center">
                      <TextBlock x:Name="PcWgTxt" Foreground="#57C891" FontSize="11"/>
                    </Border>
                  </StackPanel>
                </Grid>
                <Rectangle Height="1" Fill="{StaticResource Linha}" Margin="0,14,0,14"/>
                <TextBlock Text="Pastas" Style="{StaticResource Titulo}"/>
                <Grid x:Name="Pastas">
                  <Grid.ColumnDefinitions><ColumnDefinition Width="92"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                  <Grid.RowDefinitions><RowDefinition Height="36"/><RowDefinition Height="36"/><RowDefinition Height="24"/><RowDefinition Height="30"/><RowDefinition Height="20"/><RowDefinition Height="30"/><RowDefinition Height="34"/></Grid.RowDefinitions>
                  <TextBlock Text="Instalar em" Style="{StaticResource Rotulo}"/>
                  <TextBox Grid.Column="1" x:Name="TxtPasta" Style="{StaticResource Campo}" Margin="0,0,6,0" Height="30"/>
                  <Button Grid.Column="2" x:Name="BtnPasta" Content="…" Style="{StaticResource Botao}" Width="34" Height="30" Padding="0" ToolTip="Escolher pasta"/>
                  <TextBlock Grid.Row="1" Text="Seu jogo" Style="{StaticResource Rotulo}"/>
                  <TextBox Grid.Row="1" Grid.Column="1" x:Name="TxtJogo" Style="{StaticResource Campo}" Margin="0,0,6,0" Height="30"
                           ToolTip="Pasta do SEU dump, com game_scarlett_master.exe (opcional)"/>
                  <Button Grid.Row="1" Grid.Column="2" x:Name="BtnJogo" Content="…" Style="{StaticResource Botao}" Width="34" Height="30" Padding="0" ToolTip="Escolher pasta"/>
                  <TextBlock Grid.Row="2" Grid.Column="1" Grid.ColumnSpan="2" x:Name="JogoInfo" FontSize="11" Foreground="{StaticResource Suave}"
                             VerticalAlignment="Top" TextTrimming="CharacterEllipsis"/>
                  <TextBlock Grid.Row="3" Text="darner.exe" Style="{StaticResource Rotulo}"/>
                  <StackPanel Grid.Row="3" Grid.Column="1" Grid.ColumnSpan="2" Orientation="Horizontal" VerticalAlignment="Center">
                    <RadioButton x:Name="ModoCompilar" GroupName="ModoExe" Content="Compilar no PC" Style="{StaticResource SegP}" IsChecked="True"
                                 ToolTip="Compila o darner.exe na sua máquina: precisa de Git, Rust e Visual Studio C++ (cerca de 8 GB no C:)"/>
                    <RadioButton x:Name="ModoPronto" GroupName="ModoExe" Content="Pronto (baixar)" Style="{StaticResource SegP}"
                                 ToolTip="darner.exe da versão oficial, compilado pelo GitHub Actions do ajcorrea/Victory-NVIDIA (SHA-256 conferido). Sem Git, Rust ou Visual Studio."/>
                  </StackPanel>
                  <TextBlock Grid.Row="4" Grid.Column="1" Grid.ColumnSpan="2" x:Name="ProntoInfo" FontSize="11" Foreground="{StaticResource Suave}"
                             VerticalAlignment="Top" TextTrimming="CharacterEllipsis"/>
                  <CheckBox Grid.Row="5" Grid.Column="1" x:Name="Preload" Content="Preparar shaders (evita travadas)" Style="{StaticResource Caixa}"
                            VerticalAlignment="Center" ToolTip="darner.exe preload: 30 min ou mais na 1ª vez"/>
                  <Button Grid.Row="6" Grid.Column="1" x:Name="BtnVerificar" Content="Verificar arquivos" Style="{StaticResource Botao}"
                          HorizontalAlignment="Left" VerticalAlignment="Center" Padding="10,3" FontSize="11"
                          ToolTip="Confere os arquivos do jogo com um dump que funciona (SHA-256): básica ou completa"/>
                </Grid>
                <TextBlock x:Name="Erro" Foreground="#EF6B61" FontSize="12" TextWrapping="Wrap" Margin="92,4,0,0" Visibility="Collapsed"/>
                <TextBlock x:Name="ResumoPerfil" Foreground="{StaticResource Suave}" FontSize="12" TextWrapping="Wrap" Margin="0,14,0,0" Cursor="Hand"
                           ToolTip="Mudar na aba Opções do jogo"/>
              </StackPanel>
              <Button Grid.Row="2" x:Name="BtnInstalar" Content="Instalar" Style="{StaticResource Primario}" Margin="0,12,0,0"/>
            </Grid>
            <!-- aba Opções do jogo (as mesmas do F1, gravadas em darner-settings.txt) -->
            <Grid x:Name="PainelJogo" Visibility="Hidden">
              <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
              <StackPanel>
                <Border x:Name="FaixaMem" Visibility="Collapsed" CornerRadius="6" Background="#3A2C10" BorderBrush="#7A5A1C" BorderThickness="1" Padding="10,6" Margin="0,0,0,8">
                  <Grid>
                    <TextBlock x:Name="FaixaMemTxt" Foreground="#F2A93B" FontSize="12" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,150,0"
                               Text="Placa de 8 GB: há ajustes de memória recomendados."/>
                    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                      <Button x:Name="BtnMemDepois" Content="Agora não" Style="{StaticResource Botao}" Margin="0,0,6,0" Padding="8,3" FontSize="11"/>
                      <Button x:Name="BtnMemAplicar" Content="Aplicar" Style="{StaticResource Primario}" Padding="10,3" FontSize="12"/>
                    </StackPanel>
                  </Grid>
                </Border>
                <StackPanel x:Name="Opcoes"/>
              </StackPanel>
              <Grid Grid.Row="2" Margin="0,12,0,0">
                <TextBlock x:Name="OpcNota" Foreground="{StaticResource Suave}" FontSize="11" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,200,0" ToolTip="Arquivo: darner-settings.txt na pasta da instalação; o menu F1 lê e grava o mesmo."/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                  <Button x:Name="BtnPadrao" Content="Sugerido" Style="{StaticResource Botao}" Margin="0,0,8,0" ToolTip="Voltar ao perfil sugerido para a sua placa"/>
                  <Button x:Name="BtnSalvar" Content="Salvar opções" Style="{StaticResource Primario}" FontSize="13" Padding="14,6"/>
                </StackPanel>
              </Grid>
            </Grid>
            <!-- aba Builds experimentais (pré-releases victory-exp-<commit>) -->
            <Grid x:Name="PainelExp" Visibility="Hidden">
              <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
              <TextBlock Text="darner.exe já compilado pelo GitHub Actions: não precisa de Rust nem de Visual Studio." Foreground="{StaticResource Suave}"
                         FontSize="12" TextWrapping="Wrap" Margin="0,0,0,10"/>
              <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" MaxHeight="330" VerticalAlignment="Top">
                <StackPanel x:Name="ListaExp"/>
              </ScrollViewer>
              <Grid Grid.Row="2" Margin="0,10,0,0">
                <TextBlock x:Name="ExpStatus" Foreground="{StaticResource Suave}" FontSize="11" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,200,0"
                           ToolTip="Experimental: não é a versão oficial e não tem assinatura digital. Os arquivos NVIDIA/AMD e o preload continuam no seu PC."/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
                  <Button x:Name="BtnExpVoltar" Content="Voltar à oficial" Style="{StaticResource Botao}" Padding="10,4" FontSize="12" Margin="0,0,6,0" Visibility="Collapsed"
                          ToolTip="Coloca de volta o darner.exe oficial guardado (darner-oficial.exe)"/>
                  <Button x:Name="BtnExpAtualizar" Content="Atualizar lista" Style="{StaticResource Botao}" Padding="10,4" FontSize="12"/>
                </StackPanel>
              </Grid>
            </Grid>
          </Grid>
        </Grid>
      </Border>

      <!-- direita: etapas, progresso, log -->
      <Border Grid.Column="2" Background="{StaticResource Painel}" CornerRadius="10" Padding="18,16">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/><RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>
          <Grid Grid.Row="0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Top">
              <TextBlock Text="Nesta pasta" Style="{StaticResource Titulo}"/>
              <TextBlock x:Name="BtnRefresh" Text="↻" FontSize="14" Foreground="#6E7D92" Margin="8,0,0,0" Cursor="Hand"
                         VerticalAlignment="Top" ToolTip="Atualizar agora (sozinho a cada 5 min e ao fechar o jogo)"/>
            </StackPanel>
            <Border x:Name="InstSelo" HorizontalAlignment="Right" VerticalAlignment="Top" CornerRadius="4" Padding="7,1" Background="#2F3B4D">
              <TextBlock x:Name="InstEstado" FontSize="11" Foreground="#93A1B5" Text="procurando..."/>
            </Border>
          </Grid>
          <Grid Grid.Row="1">
            <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="12"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
            <Border Grid.Row="3" Grid.ColumnSpan="3" x:Name="AvisoNovo" Visibility="Collapsed" Margin="0,12,0,0" CornerRadius="6"
                    Background="#3A2C10" BorderBrush="#F2A93B" BorderThickness="1" Padding="10,6">
              <TextBlock x:Name="AvisoTxt" Foreground="#F2A93B" FontSize="12" TextWrapping="Wrap"/>
            </Border>
            <StackPanel Grid.Column="0" Margin="0,0,8,0">
              <TextBlock x:Name="InstVersao" FontSize="15" FontWeight="SemiBold" Text="—" TextTrimming="CharacterEllipsis"/>
              <TextBlock x:Name="InstVersaoSub" Foreground="{StaticResource Suave}" FontSize="11" Text="versão do código" TextTrimming="CharacterEllipsis"/>
            </StackPanel>
            <StackPanel Grid.Column="1" Margin="0,0,8,0">
              <TextBlock x:Name="InstExe" FontSize="15" FontWeight="SemiBold" Text="—"/>
              <TextBlock x:Name="InstExeSub" Foreground="{StaticResource Suave}" FontSize="11" Text="darner.exe compilado"/>
            </StackPanel>
            <StackPanel Grid.Column="2">
              <TextBlock x:Name="InstArq" FontSize="15" FontWeight="SemiBold" Text="—"/>
              <TextBlock Foreground="{StaticResource Suave}" FontSize="11" Text="arquivos NVIDIA / AMD"/>
            </StackPanel>
            <StackPanel Grid.Row="2" Grid.Column="0" Margin="0,0,8,0" ToolTip="Shaders do jogo já traduzidos (cache compartilhado por todas as instalações)">
              <TextBlock x:Name="CacheShaders" FontSize="15" FontWeight="SemiBold" Text="—"/>
              <TextBlock x:Name="CacheShadersMb" Foreground="{StaticResource Suave}" FontSize="11" Text="shaders traduzidos"/>
            </StackPanel>
            <StackPanel Grid.Row="2" Grid.Column="1" Margin="0,0,8,0" x:Name="PipesBox"
                        ToolTip="Pipelines prontos para o darner.exe desta pasta (o driver guarda por caminho do programa)">
              <TextBlock x:Name="CachePipes" FontSize="15" FontWeight="SemiBold" Text="—"/>
              <TextBlock x:Name="CachePipesData" Foreground="{StaticResource Suave}" FontSize="11" Text="pipelines prontos"/>
            </StackPanel>
            <StackPanel Grid.Row="2" Grid.Column="2" ToolTip="Cache de shaders do driver NVIDIA (%LOCALAPPDATA%\NVIDIA\DXCache)">
              <TextBlock x:Name="CacheDriver" FontSize="15" FontWeight="SemiBold" Text="—"/>
              <TextBlock Foreground="{StaticResource Suave}" FontSize="11" Text="cache do driver NVIDIA"/>
            </StackPanel>
          </Grid>
          <Rectangle Grid.Row="2" Height="1" Fill="{StaticResource Linha}" Margin="0,14,0,14"/>
          <TextBlock Grid.Row="3" Text="Etapas" Style="{StaticResource Titulo}"/>
          <UniformGrid Grid.Row="4" Columns="2" Rows="3" x:Name="Etapas"/>
          <ProgressBar Grid.Row="5" x:Name="Barra" Height="4" Margin="0,12,0,12" Minimum="0" Maximum="100"
                       Background="#2F3B4D" Foreground="{StaticResource Ambar}" BorderThickness="0"/>
          <Grid Grid.Row="7" Margin="0,12,0,0">
            <TextBlock x:Name="Status" Foreground="{StaticResource Suave}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,180,0"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Button x:Name="BtnAbrir" Content="Abrir pasta" Style="{StaticResource Botao}" Margin="0,0,8,0" IsEnabled="False"/>
              <Button x:Name="BtnJogar" Content="Jogar" Style="{StaticResource Primario}" Padding="18,6" FontSize="13" IsEnabled="False"/>
            </StackPanel>
          </Grid>
        </Grid>
      </Border>
    </Grid>

    <Border Grid.Row="2" Margin="0,16,0,0" Background="{StaticResource Painel}" CornerRadius="10" Padding="14,10,10,10">
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
        <TextBox x:Name="Log" Height="176" IsReadOnly="True" TextWrapping="Wrap" FontFamily="Cascadia Mono, Consolas" FontSize="11"
                 Background="Transparent" Foreground="#B8C4D4" BorderThickness="0" Padding="0"
                 VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"/>
        <StackPanel Grid.Column="1" Margin="10,0,0,0" VerticalAlignment="Top">
          <Button x:Name="BtnSalvarLog" Content="Salvar log" Style="{StaticResource Botao}" Padding="10,4" FontSize="12"
                  ToolTip="Salva o log do instalador e um resumo do último log do jogo (para enviar a quem for ajudar)"/>
          <Button x:Name="BtnLogsJogo" Content="Logs do jogo" Style="{StaticResource Botao}" Padding="10,4" FontSize="12" Margin="0,6,0,0"
                  ToolTip="Abre a pasta dos logs do jogo (%LOCALAPPDATA%\darner\logs)"/>
        </StackPanel>
      </Grid>
    </Border>

    <Grid Grid.Row="3" Margin="0,12,0,0">
      <TextBlock FontSize="11" Foreground="#6E7D92">
        <Run Text="Baseado em "/>
        <Run x:Name="LinkUp" Text="TrustNo1-Coder/Darner (Codeberg)" Foreground="#93A1B5" Cursor="Hand"/>
        <Run Text=" (GPL-3.0). Nenhum arquivo do jogo é baixado."/>
      </TextBlock>
      <TextBlock x:Name="InstVer" HorizontalAlignment="Right" FontSize="11" Foreground="#6E7D92"/>
    </Grid>
  </Grid>
</Window>
'@

$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
# ícone da janela: AJCorrea.ico ao lado do programa; no .exe (ps2exe), o ícone embutido nele
try {
    $icoArq = Join-Path $AppDir 'AJCorrea.ico'
    if (Test-Path -LiteralPath $icoArq) {
        $win.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icoArq)
    } else {
        $exeAtual = [Diagnostics.Process]::GetCurrentProcess().MainModule.FileName
        if ($exeAtual -notmatch '\\(powershell|pwsh|powershell_ise)\.exe$') {
            Add-Type -AssemblyName System.Drawing
            $icone = [System.Drawing.Icon]::ExtractAssociatedIcon($exeAtual)
            $win.Icon = [Windows.Interop.Imaging]::CreateBitmapSourceFromHIcon($icone.Handle, [Windows.Int32Rect]::Empty,
                [Windows.Media.Imaging.BitmapSizeOptions]::FromEmptyOptions())
        }
    }
} catch {}
$ui = @{}
foreach ($n in 'LinkGit', 'LinkUp', 'PcGpu', 'PcSerie', 'PcSerieTxt', 'PcCpu', 'PcRam', 'PcWin', 'PcDx', 'PcWg', 'PcWgTxt', 'ModoCompilar', 'ModoPronto', 'ProntoInfo', 'Pastas',
    'AbaInst', 'AbaJogo', 'PainelInst', 'PainelJogo', 'Opcoes', 'FaixaMem', 'FaixaMemTxt', 'BtnMemDepois', 'BtnMemAplicar', 'OpcNota', 'BtnPadrao', 'BtnSalvar', 'ResumoPerfil', 'JogoInfo', 'TxtPasta', 'BtnPasta',
    'TxtJogo', 'BtnJogo', 'Preload', 'Erro', 'AvisoNovo', 'AvisoTxt', 'InstSelo', 'InstEstado', 'InstVersao', 'InstVersaoSub', 'InstExe', 'InstExeSub', 'InstArq', 'PipesBox', 'CacheShaders', 'CacheShadersMb', 'CachePipes', 'CachePipesData', 'CacheDriver', 'BtnInstalar', 'Etapas', 'Barra', 'Log', 'Status', 'BtnAbrir', 'BtnJogar',
    'InstVer', 'BtnRefresh', 'FaixaInst', 'FaixaTxt', 'BtnAtuInst', 'BtnAtuDepois', 'BtnSalvarLog',
    'AbaExp', 'PainelExp', 'ListaExp', 'ExpStatus', 'BtnExpAtualizar', 'BtnExpVoltar', 'BtnLogsJogo', 'BtnVerificar') {
    $ui[$n] = $win.FindName($n)
}
$conv = New-Object Windows.Media.BrushConverter
function Pincel([string]$Hex) { $conv.ConvertFromString($Hex) }

# ---------------------------------------------------------------------------- etapas (sequência)
$nomesEtapas = @('Ferramentas', 'Código', 'NVIDIA e AMD', 'Compilação', 'Shaders', 'Opções e atalho')
$pesos = @(15, 10, 10, 40, 20, 5)
$etapaUi = @()
for ($i = 0; $i -lt 6; $i++) {
    $g = New-Object Windows.Controls.Grid
    $g.Margin = '0,3,12,3'
    $c1 = New-Object Windows.Controls.ColumnDefinition; $c1.Width = '26'
    $c2 = New-Object Windows.Controls.ColumnDefinition; $c2.Width = '*'
    $c3 = New-Object Windows.Controls.ColumnDefinition; $c3.Width = 'Auto'
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2); $g.ColumnDefinitions.Add($c3)
    $num = New-Object Windows.Controls.Border
    $num.Width = 20; $num.Height = 20; $num.CornerRadius = 10; $num.HorizontalAlignment = 'Left'
    $num.BorderThickness = 1; $num.BorderBrush = Pincel '#3A475A'
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = [string]($i + 1); $t.FontSize = 11; $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'
    $t.Foreground = Pincel '#93A1B5'
    $num.Child = $t
    $nome = New-Object Windows.Controls.TextBlock
    $nome.Text = $nomesEtapas[$i]; $nome.VerticalAlignment = 'Center'
    [Windows.Controls.Grid]::SetColumn($nome, 1)
    $st = New-Object Windows.Controls.TextBlock
    $st.FontSize = 11; $st.VerticalAlignment = 'Center'; $st.Foreground = Pincel '#93A1B5'
    [Windows.Controls.Grid]::SetColumn($st, 2)
    $g.Children.Add($num) | Out-Null; $g.Children.Add($nome) | Out-Null; $g.Children.Add($st) | Out-Null
    $ui.Etapas.Children.Add($g) | Out-Null
    $etapaUi += , @($num, $t, $st, $nome)
}
$estilos = @{
    ''      = @('#3A475A', 'Transparent', '#93A1B5', '')
    'run'   = @('#F2A93B', '#3A2C10', '#F2A93B', 'em andamento')
    'ok'    = @('#57C891', '#57C891', '#10301F', 'pronto')
    'skip'  = @('#3A475A', 'Transparent', '#6E7D92', 'pulado')
    'fail'  = @('#EF6B61', '#EF6B61', '#3A0F0B', 'falhou')
    'off'   = @('#2A3442', 'Transparent', '#4F5D70', '')
}
function Mostrar-Etapa([int]$i, [string]$estado) {
    $e = $estilos[$estado]
    $etapaUi[$i][0].BorderBrush = Pincel $e[0]
    $etapaUi[$i][0].Background = Pincel $e[1]
    $etapaUi[$i][1].Foreground = Pincel $e[2]
    $etapaUi[$i][1].Text = if ($estado -eq 'ok') { [string][char]0x2713 } elseif ($estado -eq 'fail') { '!' } else { [string]($i + 1) }
    $etapaUi[$i][2].Text = $e[3]
    $etapaUi[$i][2].Foreground = Pincel $(if ($estado -eq 'fail') { '#EF6B61' } elseif ($estado -eq 'run') { '#F2A93B' } else { '#93A1B5' })
    $etapaUi[$i][3].Opacity = $(if ($estado -eq 'off') { 0.4 } else { 1 })
}

# ---------------------------------------------------------------------------- preencher com o PC
$pc = Detectar-PC
$ui.PcGpu.Text = $pc.Gpu
if ($pc.Serie -ge 20) {
    $ui.PcSerieTxt.Text = if ($pc.VramGB -gt 0) { "RTX $($pc.Serie) · $($pc.VramGB) GB" } else { "RTX $($pc.Serie)" }
} else { $ui.PcSerie.Visibility = 'Collapsed' }
$ui.PcCpu.Text = $pc.Cpu
$ui.PcRam.Text = "$($pc.RamGB) GB" + $(if ($pc.RamGB -lt 32) { '  (o projeto pede 32 GB)' } else { '' })
if ($pc.RamGB -lt 32) { $ui.PcRam.Foreground = Pincel '#F2A93B' }
$ui.PcWin.Text = $pc.Windows
$ui.PcWin.ToolTip = $pc.Windows
if ($pc.Build -lt 22000) {
    $ui.PcWin.Foreground = Pincel '#F2A93B'
    $ui.PcWin.ToolTip = 'Windows 10: o instalador baixa o Direct3D 12 da Microsoft (veja a linha DirectX).'
}
# DirectX: no Windows 11 o do sistema serve; no Windows 10 vale o Agility SDK ao lado do victory.exe
function Mostrar-DX($agility, [bool]$compilado) {
    if ($pc.Build -ge 22000) {
        $ui.PcDx.Text = '12 · Shader Model 6.6+'; $ui.PcDx.Foreground = Pincel '#57C891'
        $ui.PcDx.ToolTip = 'O Direct3D 12 do Windows 11 já tem o Shader Model 6.6 que o Darner precisa.'
    } elseif ($agility) {
        $ui.PcDx.Text = "12 · Agility SDK $agility"; $ui.PcDx.Foreground = Pincel '#57C891'
        $ui.PcDx.ToolTip = 'Usando o Direct3D 12 da Microsoft na pasta do darner.exe (target\release\D3D12): Shader Model 6.6 liberado.'
    } elseif ($compilado) {
        $ui.PcDx.Text = '12 · SM 6.5 · falta o Agility SDK'; $ui.PcDx.Foreground = Pincel '#E5484D'
        $ui.PcDx.ToolTip = 'O darner.exe está compilado mas sem o Direct3D 12 da Microsoft ao lado: no Windows 10 o jogo não abre. Clique em Atualizar e compilar para baixar.'
    } else {
        $ui.PcDx.Text = '12 · SM 6.5 · será atualizado'; $ui.PcDx.Foreground = Pincel '#F2A93B'
        $ui.PcDx.ToolTip = 'O DirectX 12 do Windows 10 vai até o Shader Model 6.5 e o Darner precisa do 6.6. A instalação baixa o Direct3D 12 da Microsoft (Agility SDK, ~22 MB) e coloca ao lado do darner.exe, sem mexer no Windows.'
    }
}
Mostrar-DX $null $false
if ($pc.Winget) {
    $ui.PcWgTxt.Text = 'winget ✓'
    $ui.PcWg.ToolTip = 'Git, Rust e o compilador C++ são instalados pelo winget.'
} else {
    $ui.PcWgTxt.Text = 'sem winget'; $ui.PcWg.Background = Pincel '#3A2C10'; $ui.PcWgTxt.Foreground = Pincel '#F2A93B'
    $ui.PcWg.ToolTip = 'Comum no Windows 10. O que faltar (Git, Rust, compilador C++) é baixado do site oficial de cada um, com a assinatura digital conferida.'
}
$ui.PcGpu.ToolTip = $pc.Gpu; $ui.PcCpu.ToolTip = $pc.Cpu

# ---------------------------------------------------------------------------- opções do jogo (as do F1)
# Cada linha: chave do victory-settings.txt, rótulo, pares valor/texto, valor padrão do launcher.
# Valor '' = não definido (o padrão do próprio VIctory). O F1 grava e lê o mesmo arquivo.
$definicoes = @(
    @{ G = 'Imagem' }
    @{ K = 'VICTORY_MENU_CONSOLE'; L = 'Console'; V = @('series-s', 'Series S', 'series-x', 'Series X'); D = 'series-x'
       T = 'Series S: 720p interno, bem menos VRAM. Series X: 1440p, pede mais de 8 GB.' }
    @{ K = 'VICTORY_MENU_RES'; L = 'Resolução'; V = @('1440', '1440p', '1080to1440', '1080p→1440p', '4k', '4K'); D = '1440'
       T = 'Só no Series X. No Series S o tamanho segue o modo do DLSS (Quality 720, Balanced 626, Perf. 540).' }
    @{ K = 'VICTORY_MENU_DLSS'; L = 'DLSS'; V = @('quality', 'Quality', 'balanced', 'Balanced', 'performance', 'Perf.', 'dlaa', 'DLAA', 'off', 'Off'); D = 'quality'
       T = 'DLAA não funciona no Series S (o jogo para na inicialização).' }
    @{ K = 'VICTORY_DLSS_PRESET'; L = 'Modelo DLSS'; V = @('', 'Padrão', 'k', 'K', 'j', 'J', 'm', 'M', 'l', 'L'); D = '' }
    @{ G = 'Geração de quadros' }
    @{ K = 'VICTORY_MENU_FG_TYPE'; L = 'Tipo'; V = @('auto', 'Auto', 'dlss', 'DLSS', 'fsr', 'FSR 3'); D = 'auto'
       T = 'DLSS: RTX 40/50. FSR 3 (AMD): qualquer placa, 2x no máximo. Auto escolhe sozinho.' }
    @{ K = 'VICTORY_MENU_FRAMEGEN'; L = 'Quadros'; V = @('0', 'Off', '2', '2x', '3', '3x', '4', '4x', '6', '6x'); D = '0'
       T = 'Quadros mostrados por quadro renderizado. Mais de 2x só no DLSS numa RTX 50.' }
    @{ K = 'VICTORY_MENU_FPS'; L = 'Limite FPS'; V = @('1000', 'Sem', '120', '120', '60', '60', '30', '30'); D = '1000' }
    @{ G = 'Luz sem ray tracing' }
    @{ K = 'VICTORY_AMBIENT'; L = 'Estimativa'; V = @('0.5', '0.5', '0.8', '0.8', '1', '1', '', 'Off'); D = '0.8'
       T = 'Quanto da luz estimada vai nas áreas que o ray tracing iluminaria. 1 = mais claro.' }
    @{ K = 'VICTORY_AMBIENT_AIR'; L = 'Neblina máx.'; V = @('1', '1', '1.5', '1.5', '2', '2', '', 'Sem'); D = '1.5'
       T = 'Limita o véu de neblina dentro de ambientes.' }
    @{ C = @(
        @{ K = 'VICTORY_AMBIENT_SPECULAR'; L = 'Reflexos estimados'; On = '1'; Off = ''; D = '1' }
        @{ K = 'VICTORY_WATER_LIGHT'; L = 'Luz na água'; On = ''; Off = '0'; D = '' }
        @{ K = 'VICTORY_BVH_BUILDER'; L = 'Ray tracing (lento)'; On = '1'; Off = ''; D = ''; T = 'Lento e com falhas: numa RTX 5080 foi de 35 para 23,5 fps.' }
    ) }
    @{ G = 'Tela' }
    @{ C = @(
        @{ K = 'VICTORY_FULLSCREEN'; L = 'Tela cheia'; On = '1'; Off = ''; D = '' }
        @{ K = 'VICTORY_FPS_LINE'; L = 'FPS no topo'; On = '1'; Off = '0'; D = '1' }
        @{ K = 'VICTORY_PANEL'; L = 'Painel F3'; On = '1'; Off = '0'; D = '0' }
        @{ K = 'VICTORY_MOUSE_CAPTURE'; L = 'Prender o mouse'; On = '1'; Off = ''; D = '' }
        @{ K = 'VICTORY_IME_ENGLISH'; L = 'Teclado em inglês'; On = '1'; Off = ''; D = '' }
    ) }
    @{ G = 'Memória de vídeo' }
    @{ C = @(
        @{ K = 'VICTORY_POOL_SMALL'; L = 'Texturas compactas'; On = '1'; Off = '0'; D = '0'
           T = 'Texturas de até 64 KB ocupam só o que precisam (padrão do Darner desde 29/11). Numa 3060 Ti 8 GB: ~1 GB a menos de VRAM. Se o jogo fechar com erro da placa, desmarque.' }
        @{ K = 'VICTORY_SLOT_EVICT_PERCENT'; L = 'Liberar mais cedo'; On = '75'; Off = ''; D = ''
           X = @{ VICTORY_SLOT_EVICT_LOW_PERCENT = '60'; VICTORY_SLOT_EVICT_MB = '512' }
           T = 'Começa a tirar texturas paradas da placa em 75% do orçamento (padrão 85%), até 60%, 512 MB por vez.' }
        @{ K = 'VICTORY_LEVELS_ON_DEMAND'; L = 'Níveis sob demanda'; On = 'auto'; Off = '0'; D = 'auto'
           T = 'Só os níveis da textura que o jogo usa recebem memória (o Darner liga sozinho em placas de até 8 GB). Na 3060 Ti 8 GB as texturas passaram a ir inteiras para a placa (6x mais envio, VRAM cheia): desmarcado volta a enviar só os níveis vistos.' }
        @{ K = 'VICTORY_LIBRARY_KEEP_MB'; L = 'Manter todos os pipelines'; On = '0'; Off = ''; D = '0'
           T = 'O Darner reduz a biblioteca de pipelines aos da última sessão quando passa de 1 GB, e o resto volta a ser criado jogando (engasgos). Marcado, ela fica inteira (~1,2 GB no disco).' }
        @{ K = 'VICTORY_POOL_STATS'; L = 'Estatísticas no log'; On = '1'; Off = ''; D = ''
           T = 'Diagnóstico: grava no log como os blocos de textura estão ocupados. Custa um pouco de CPU.' }
    ) }
)
$segP = $win.FindResource('SegP'); $caixaSt = $win.FindResource('Caixa'); $rotuloSt = $win.FindResource('Rotulo')
$controles = [ordered]@{}   # chave -> @{ Tipo; Botoes (valor->radio) | Caixa, On, Off }
$originais = @{}            # valores do arquivo que nenhum botão representa (mantidos como estão)
$grupo = 0
foreach ($d in $definicoes) {
    if ($d.G) {
        $t = New-Object Windows.Controls.TextBlock
        $t.Text = $d.G; $t.FontWeight = 'SemiBold'; $t.Margin = $(if ($grupo -eq 0) { '0,0,0,3' } else { '0,8,0,3' })
        $ui.Opcoes.Children.Add($t) | Out-Null; $grupo++
    } elseif ($d.K) {
        $g = New-Object Windows.Controls.Grid; $g.Height = 29
        $c1 = New-Object Windows.Controls.ColumnDefinition; $c1.Width = '84'; $g.ColumnDefinitions.Add($c1)
        $g.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition))
        $l = New-Object Windows.Controls.TextBlock; $l.Text = $d.L; $l.Style = $rotuloSt
        $sp = New-Object Windows.Controls.StackPanel; $sp.Orientation = 'Horizontal'; $sp.VerticalAlignment = 'Center'
        [Windows.Controls.Grid]::SetColumn($sp, 1)
        $botoes = [ordered]@{}
        for ($i = 0; $i -lt $d.V.Count; $i += 2) {
            $rb = New-Object Windows.Controls.RadioButton
            $rb.GroupName = $d.K; $rb.Content = $d.V[$i + 1]; $rb.Style = $segP
            if ($d.T) { $rb.ToolTip = $d.T }
            $sp.Children.Add($rb) | Out-Null
            $botoes[$d.V[$i]] = $rb
        }
        if ($d.T) { $l.ToolTip = $d.T }
        $g.Children.Add($l) | Out-Null; $g.Children.Add($sp) | Out-Null
        $ui.Opcoes.Children.Add($g) | Out-Null
        $controles[$d.K] = @{ Tipo = 'seg'; Botoes = $botoes; D = $d.D; Linha = $g }
    } elseif ($d.C) {
        $w = New-Object Windows.Controls.WrapPanel; $w.Margin = '84,4,0,0'
        foreach ($c in $d.C) {
            $cb = New-Object Windows.Controls.CheckBox
            $cb.Content = $c.L; $cb.Style = $caixaSt; $cb.Margin = '0,2,16,2'
            if ($c.T) { $cb.ToolTip = $c.T }
            $w.Children.Add($cb) | Out-Null
            $controles[$c.K] = @{ Tipo = 'caixa'; Caixa = $cb; On = $c.On; Off = $c.Off; D = $c.D; X = $c.X }
        }
        $ui.Opcoes.Children.Add($w) | Out-Null
    }
}
function Definir-Opcao([string]$k, [string]$v) {
    $c = $controles[$k]
    if ($c.Tipo -eq 'seg') {
        if ($c.Botoes.Contains($v)) { $c.Botoes[$v].IsChecked = $true; $originais.Remove($k) }
        else { foreach ($b in $c.Botoes.Values) { $b.IsChecked = $false }; $originais[$k] = $v }
    } else { $c.Caixa.IsChecked = ($v -eq $c.On) }
}
function Valor-Opcao([string]$k) {
    $c = $controles[$k]
    if ($c.Tipo -eq 'seg') {
        foreach ($v in $c.Botoes.Keys) { if ($c.Botoes[$v].IsChecked) { return $v } }
        if ($originais.ContainsKey($k)) { return $originais[$k] }
        return $c.D
    }
    if ($c.Caixa.IsChecked) { return $c.On } else { return $c.Off }
}
# O que a placa e o console permitem
$script:regrasAtivas = $true
function Regras {
    if (-not $script:regrasAtivas) { return }
    $script:regrasAtivas = $false
    try {
        $con = Valor-Opcao 'VICTORY_MENU_CONSOLE'
        $dl = $controles['VICTORY_MENU_DLSS'].Botoes
        $dl['dlaa'].IsEnabled = ($con -ne 'series-s') -and $pc.Serie -ge 20
        if ($con -eq 'series-s' -and $dl['dlaa'].IsChecked) { $dl['quality'].IsChecked = $true }
        foreach ($m in 'quality', 'balanced', 'performance') { $dl[$m].IsEnabled = $pc.Serie -ge 20 }
        $controles['VICTORY_MENU_RES'].Linha.IsEnabled = ($con -ne 'series-s')
        $tipo = $controles['VICTORY_MENU_FG_TYPE'].Botoes
        $tipo['dlss'].IsEnabled = $pc.Serie -ge 40
        if ($pc.Serie -lt 40 -and $tipo['dlss'].IsChecked) { $tipo['fsr'].IsChecked = $true }
        $tv = Valor-Opcao 'VICTORY_MENU_FG_TYPE'
        $usaDlssFg = $tv -eq 'dlss' -or ($tv -eq 'auto' -and $pc.Serie -ge 40)
        $q = $controles['VICTORY_MENU_FRAMEGEN'].Botoes
        $varios = $usaDlssFg -and $pc.Serie -ge 50
        foreach ($n in '3', '4', '6') {
            $q[$n].IsEnabled = $varios
            if (-not $varios -and $q[$n].IsChecked) { $q['2'].IsChecked = $true }
        }
        $controles['VICTORY_DLSS_PRESET'].Linha.IsEnabled = (Valor-Opcao 'VICTORY_MENU_DLSS') -ne 'off'
        # resumo na aba Instalação
        $quadros = Valor-Opcao 'VICTORY_MENU_FRAMEGEN'
        $fgTxt = if ($quadros -eq '0') { 'sem geração de quadros' } else { '{0} {1}x' -f $(if ($usaDlssFg) { 'DLSS FG' } else { 'FSR 3' }), $quadros }
        $ui.ResumoPerfil.Text = 'Perfil: {0}, DLSS {1}, {2}. Mudar em Opções do jogo.' -f $(if ($con -eq 'series-s') { 'Series S' } else { 'Series X' }), (Valor-Opcao 'VICTORY_MENU_DLSS'), $fgTxt
    } finally { $script:regrasAtivas = $true }
}
# Perfil sugerido para a placa: RTX 20/30 (e outras) -> Series S + FSR 3 2x + luz 1;
# RTX 40/50 -> DLSS FG 2x, Series X se a placa tiver mais de 8 GB.
function Aplicar-Sugestao {
    $script:regrasAtivas = $false
    foreach ($k in $controles.Keys) { Definir-Opcao $k $controles[$k].D }
    $grande = $pc.Serie -ge 40 -and ($pc.VramGB -eq 0 -or $pc.VramGB -gt 8)
    Definir-Opcao 'VICTORY_MENU_CONSOLE' $(if ($grande) { 'series-x' } else { 'series-s' })
    Definir-Opcao 'VICTORY_MENU_FRAMEGEN' '2'
    Definir-Opcao 'VICTORY_MENU_FG_TYPE' $(if ($pc.Serie -ge 40) { 'dlss' } else { 'fsr' })
    if ($pc.Serie -lt 40) { Definir-Opcao 'VICTORY_AMBIENT' '1' }
    if ($pc.Serie -lt 20) { Definir-Opcao 'VICTORY_MENU_DLSS' 'off' }
    # placas de até 8 GB: texturas pequenas compactas e liberar texturas mais cedo
    if ($pc.VramGB -gt 0 -and $pc.VramGB -le 8) {
        Definir-Opcao 'VICTORY_POOL_SMALL' '1'
        Definir-Opcao 'VICTORY_SLOT_EVICT_PERCENT' '75'
        Definir-Opcao 'VICTORY_LEVELS_ON_DEMAND' '0'
    }
    $script:regrasAtivas = $true
    Regras
}
foreach ($c in $controles.Values) {
    if ($c.Tipo -eq 'seg') { foreach ($b in $c.Botoes.Values) { $b.Add_Checked({ Regras; $ui.OpcNota.Text = 'Alterado: salve para usar.' }) } }
    else { $c.Caixa.Add_Click({ $ui.OpcNota.Text = 'Alterado: salve para usar.' }) }
}
# victory-settings.txt: mantém as linhas que esta tela não mostra (as avançadas do F1)
function Ler-Arquivo([string]$arq) {
    $m = [ordered]@{}
    if (Test-Path -LiteralPath $arq) {
        foreach ($l in Get-Content -LiteralPath $arq) { if ($l -match '^\s*(?:VICTORY|DARNER)_([A-Z0-9_]+)\s*=(.*)$') { $m['VICTORY_' + $Matches[1]] = $Matches[2].Trim() } }
    }
    $m
}
function Texto-Opcoes([string]$arq) {
    $m = Ler-Arquivo $arq
    foreach ($k in $controles.Keys) {
        $v = Valor-Opcao $k
        $m[$k] = $v
        # caixas que gravam mais de uma chave (ex.: as três do SLOT_EVICT)
        $x = $controles[$k].X
        if ($x) { foreach ($xk in $x.Keys) { $m[$xk] = $(if ($v -eq $controles[$k].On) { $x[$xk] } else { '' }) } }
    }
    $t = "# Saved by the F1 menu; applied over the play settings at every start (an empty value: unset).`r`n"
    $t += "# Também editado pelo instalador AJCorrea (github.com/ajcorrea/Victory-NVIDIA).`r`n"
    foreach ($k in $m.Keys) { $t += "$k=$($m[$k])`r`n" }
    $t
}
$script:pastaOpcoes = ''
function Carregar-Opcoes([string]$dest) {
    $arq = Arq-Opcoes $dest
    $script:pastaOpcoes = $dest
    Aplicar-Sugestao
    if (Test-Path -LiteralPath $arq) {
        $m = Ler-Arquivo $arq
        $script:regrasAtivas = $false
        foreach ($k in $controles.Keys) { if ($m.Contains($k)) { Definir-Opcao $k $m[$k] } }
        $script:regrasAtivas = $true
        Regras
        $ui.OpcNota.Text = 'Lidas da instalação (as mesmas do F1).'
        Ver-FaixaMem $m $dest
    } else {
        $ui.OpcNota.Text = 'Sugerido para a sua placa.'
        $ui.FaixaMem.Visibility = 'Collapsed'
    }
}
# Placas de até 8 GB, já instaladas: os ajustes de memória medidos na 3060 Ti 8 GB (30/11) numa faixa
# com "Aplicar". Nada é gravado sem o clique; "Agora não" fica lembrado na pasta.
$memRecomendado = [ordered]@{
    VICTORY_LEVELS_ON_DEMAND = '0'; VICTORY_POOL_SMALL = '1'; VICTORY_SLOT_EVICT_PERCENT = '75'; VICTORY_LIBRARY_KEEP_MB = '0'
}
function Ver-FaixaMem($m, [string]$dest) {
    $falta = @($memRecomendado.Keys | Where-Object { [string]$m[$_] -ne $memRecomendado[$_] })
    $dispensou = Test-Path -LiteralPath (Join-Path $dest '.instalador-memoria-dispensada')
    $oito = $pc.VramGB -gt 0 -and $pc.VramGB -le 8
    $ui.FaixaMem.Visibility = $(if ($oito -and $falta.Count -and -not $dispensou) { 'Visible' } else { 'Collapsed' })
    $ui.FaixaMem.ToolTip = 'Liga: texturas compactas, liberar mais cedo, manter todos os pipelines. Desliga: níveis sob demanda (na 3060 Ti 8 GB subiam a VRAM de ~6,2 para ~7,4 GB). Grava o darner-settings.txt.'
}
# O script de jogo do VIctory: scripts\play-nvidia.ps1 (desde a v2026.11.30.03) ou play-foxhound.ps1 (antes).
function Tem-ScriptJogo($dest) {
    (Test-Path (Join-Path $dest 'scripts\play-nvidia.ps1')) -or (Test-Path (Join-Path $dest 'scripts\play-foxhound.ps1'))
}
# jogar.ps1/jogar.cmd: escolhem o script na hora de jogar, então servem às duas versões.
function Escrever-Jogar($dest, $exe) {
    $l = @(
        '# Criado pelo instalador AJCorrea (github.com/ajcorrea/Victory-NVIDIA).',
        '# As opções do jogo ficam em darner-settings.txt (menu F1 ou aba Opções do jogo do instalador).',
        "`$ErrorActionPreference = 'Continue'",
        'Set-Location $PSScriptRoot',
        "`$s = Join-Path `$PSScriptRoot 'scripts\play-nvidia.ps1'",
        "if (-not (Test-Path `$s)) { `$s = Join-Path `$PSScriptRoot 'scripts\play-foxhound.ps1' }",
        ("& `$s -Exe '{0}'" -f ($exe -replace "'", "''"))
    )
    Set-Content -Path (Join-Path $dest 'jogar.ps1') -Value $l -Encoding UTF8
    Set-Content -Path (Join-Path $dest 'jogar.cmd') -Encoding ASCII -Value @(
        '@echo off', 'powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0jogar.ps1"', 'if errorlevel 1 pause')
}
# Um jogar.ps1 antigo chama scripts\play-foxhound.ps1 fixo: depois de atualizar o VIctory ele não abre o jogo.
function Reparar-Jogar($dest) {
    $jp = Join-Path $dest 'jogar.ps1'
    if (-not (Test-Path $jp)) { return $false }
    $t = Get-Content -LiteralPath $jp -Raw
    if ($t -notmatch "PSScriptRoot 'scripts\\play-foxhound\.ps1'\) -Exe") { return $false }
    if (-not (Test-Path (Join-Path $dest 'scripts\play-nvidia.ps1'))) { return $false }
    $m = [regex]::Match($t, "-Exe\s*=?\s*'((?:[^']|'')+)'")
    if (-not $m.Success) { return $false }
    try { Escrever-Jogar $dest ($m.Groups[1].Value -replace "''", "'"); return $true } catch { return $false }
}
# Os padrões do "darner play" (lista SETTINGS do apps\darner\src\play.rs da versão instalada).
# O jogar.cmd inicia pelo scripts\play-nvidia.ps1, que não aplica vários deles; dois (EXACT64 e
# SAMPLED_MARKS) entram na chave do cache de shaders: sem eles o preload não vale e o jogo compila jogando.
function Padroes-Play([string]$d) {
    $f = Join-Path $d 'apps\darner\src\play.rs'
    if (-not (Test-Path -LiteralPath $f)) { return @() }
    $m = [regex]::Match([IO.File]::ReadAllText($f), '(?s)const SETTINGS: &\[\(&str, &str\)\] = &\[(.*?)\r?\n\];')
    if (-not $m.Success) { return @() }
    $lista = New-Object System.Collections.Generic.List[object]
    foreach ($l in ($m.Groups[1].Value -split "`n")) {
        if ($l.TrimStart().StartsWith('//')) { continue }
        foreach ($x in [regex]::Matches($l, '\("(DARNER_[A-Z0-9_]+)",\s*"([^"]*)"\)')) { $lista.Add(@($x.Groups[1].Value, $x.Groups[2].Value)) }
    }
    , $lista.ToArray()
}
# Põe no darner-settings.txt os padrões que faltam ou estão vazios; não mexe nos que têm valor
# (escolha do usuário ou do F1) nem no ambiente, que é do menu. Devolve quantos gravou.
function Alinhar-Padroes([string]$d) {
    if (-not (Eh-Darner $d)) { return 0 }
    $pad = Padroes-Play $d
    if (-not $pad -or $pad.Count -lt 10) { return 0 }
    $arq = Arq-Opcoes $d -Gravar
    $linhas = New-Object System.Collections.Generic.List[string]
    if (Test-Path -LiteralPath $arq) { foreach ($l in [IO.File]::ReadAllLines($arq)) { $linhas.Add($l) } }
    else { $linhas.Add('# Saved by the F1 menu; applied over the play settings at every start (an empty value: unset).') }
    $onde = @{}
    for ($i = 0; $i -lt $linhas.Count; $i++) { if ($linhas[$i] -match '^\s*(DARNER_[A-Z0-9_]+)\s*=(.*)$') { $onde[$Matches[1]] = $i } }
    $n = 0; $marcou = $false
    foreach ($p in $pad) {
        $k = $p[0]; $v = $p[1]
        if ($k -eq 'DARNER_AMBIENT' -or $k -eq 'DARNER_AMBIENT_AIR') { continue }
        if ($onde.ContainsKey($k)) {
            $i = $onde[$k]
            if ($linhas[$i] -match '^\s*DARNER_[A-Z0-9_]+\s*=\s*$') { $linhas[$i] = "$k=$v"; $n++ }
        } else {
            if (-not $marcou) { $linhas.Add('# Padrões do "darner play", postos pelo instalador AJCorrea: o jogo inicia igual a ele e ao preload.'); $marcou = $true }
            $linhas.Add("$k=$v"); $onde[$k] = $linhas.Count - 1; $n++
        }
    }
    if ($n -gt 0) { [IO.File]::WriteAllText($arq, (($linhas -join "`r`n") + "`r`n"), (New-Object Text.UTF8Encoding($false))) }
    $n
}
function Salvar-Opcoes {
    $dest = Pasta-Proj $ui.TxtPasta.Text.Trim().Trim('"')
    if (-not (Tem-ScriptJogo $dest)) {
        $ui.OpcNota.Text = 'Sem instalação: grava ao instalar.'; return $false
    }
    $arq = Arq-Opcoes $dest -Gravar
    try {
        [IO.File]::WriteAllText($arq, (Texto-Para $dest (Texto-Opcoes (Arq-Opcoes $dest))))
        $ui.OpcNota.Text = 'Salvo. Vale na próxima partida.'
        return $true
    } catch { $ui.OpcNota.Text = "Não foi possível salvar: $($_.Exception.Message)"; return $false }
}
function Mostrar-Aba([string]$qual) {
    foreach ($n in 'PainelInst', 'PainelJogo', 'PainelExp') { $ui[$n].Visibility = $(if ($n -eq $qual) { 'Visible' } else { 'Hidden' }) }
}
$ui.AbaInst.Add_Checked({ Mostrar-Aba 'PainelInst' })
$ui.AbaJogo.Add_Checked({ Mostrar-Aba 'PainelJogo' })
$ui.AbaExp.Add_Checked({ Mostrar-Aba 'PainelExp'; if (-not $X.Done -and -not $timerExp.IsEnabled) { Carregar-Exp } })
$ui.ResumoPerfil.Add_MouseLeftButtonUp({ $ui.AbaJogo.IsChecked = $true })
$ui.BtnPadrao.Add_Click({ Aplicar-Sugestao; $ui.OpcNota.Text = 'Sugerido: salve para usar.' })
$ui.BtnSalvar.Add_Click({ [void](Salvar-Opcoes) })
$ui.BtnMemAplicar.Add_Click({
    foreach ($k in $memRecomendado.Keys) { Definir-Opcao $k $memRecomendado[$k] }
    if (Salvar-Opcoes) { $ui.FaixaMem.Visibility = 'Collapsed'; $ui.OpcNota.Text = 'Ajustes de memória salvos. Valem na próxima partida.' }
})
$ui.BtnMemDepois.Add_Click({
    $ui.FaixaMem.Visibility = 'Collapsed'
    $dest = Pasta-Proj $ui.TxtPasta.Text.Trim().Trim('"')
    try { [IO.File]::WriteAllText((Join-Path $dest '.instalador-memoria-dispensada'), (Get-Date -Format s)) } catch {}
})
Aplicar-Sugestao
$ui.Preload.IsChecked = $true
# pasta padrão: C:\Victory de quem já instalou antes do Darner; senão C:\Darner
if (-not $Pasta) { $Pasta = if (Test-Path -LiteralPath 'C:\Victory\VIctory-NVIDIA') { 'C:\Victory' } else { 'C:\Darner' } }
$ui.TxtPasta.Text = $Pasta
$ui.TxtJogo.Text = $Jogo
$ui.Status.Text = 'Confira o perfil sugerido e clique em Instalar.'

# ---------------------------------------------------------------------------- instalação e cache da pasta (em segundo plano)
function Fmt-Bytes([double]$b) {
    if ($b -ge 1GB) { '{0:N1} GB' -f ($b / 1GB) } elseif ($b -ge 1MB) { '{0:N0} MB' -f ($b / 1MB) } elseif ($b -gt 0) { '{0:N0} KB' -f ($b / 1KB) } else { '0' }
}
# Três partes em paralelo, cada uma mostrada assim que fica pronta:
#   rápida (local): git, victory.exe, arquivos NVIDIA/AMD, atalho  -> botões, selo, versão, opções
#   online: commits novos no VIctory-NVIDIA e última release      -> aviso de versão nova
#   cache (local, lenta): tamanhos das pastas e "warm --limit 0"   -> cartões de shaders/pipelines
$varredura = {
    param($R, [int]$geracao, [string]$dest)
    . ([scriptblock]::Create($R.Comum))
    $res = @{}
    $res.Darner = Eh-Darner $dest
    function Tam([string]$dir) {
        $n = 0; $b = 0
        if (Test-Path $dir) {
            try { foreach ($f in [IO.Directory]::EnumerateFiles($dir, '*', 'AllDirectories')) { $n++; $b += ([IO.FileInfo]$f).Length } } catch {}
        }
        , @($n, $b)
    }
    # a instalação desta pasta (rápido)
    $res.Git = Test-Path (Join-Path $dest '.git')
    $exe = Caminho-Exe $dest
    $res.Exe = Test-Path $exe
    # victory.exe pronto (baixado): build-oficial.json diz de qual commit oficial ele é
    $mp = Join-Path $dest 'build-oficial.json'
    if (Test-Path $mp) { try { $res.Pronto = Get-Content $mp -Raw | ConvertFrom-Json } catch {} }
    if ($res.Pronto -and -not $res.Git) {
        # instalado pelo zip, sem git: o código conta como baixado, na versão da marca
        $res.Git = $true; $res.SemGit = $true
        $res.Commit = [string]$res.Pronto.nome
        try { $res.CommitData = ([datetime]$res.Pronto.commit_data).ToLocalTime().ToString('dd/MM HH:mm') } catch {}
    } elseif ($res.Git) {
        if (Get-Command git -ErrorAction SilentlyContinue) {
            $res.Commit = (git -C $dest log -1 --format='%h' 2>$null) -join ''
            $res.CommitData = (git -C $dest log -1 --format='%cd' --date=format:'%d/%m %H:%M' 2>$null) -join ''
        } else { $res.Commit = 'instalado' }
    }
    if ($res.Exe) { $i = Get-Item $exe; $res.ExeData = $i.LastWriteTime; $res.ExeB = $i.Length }
    if ($res.Git -and -not $res.SemGit -and -not $res.Pronto) {
        # código mais novo que o victory.exe (puxado, mas não compilado)?
        $ref = Join-Path $dest '.git\refs\heads\main'
        if (-not (Test-Path $ref)) { $ref = Join-Path $dest '.git\HEAD' }
        if ($res.Exe -and (Test-Path $ref)) { $res.Recompilar = (Get-Item $ref).LastWriteTime -gt $res.ExeData.AddMinutes(1) }
    }
    $res.Nvidia = Test-Path (Join-Path $dest 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll')
    $res.Amd = Test-Path (Join-Path $dest 'amd-sdk\FidelityFX\bin\amd_fidelityfx_framegeneration_dx12.dll')
    $agil = Join-Path $dest 'target\release\D3D12\D3D12Core.dll'
    if (Test-Path $agil) {
        $fv = (Get-Item $agil).VersionInfo.FileVersion
        $res.Agility = if ($fv -match '^(\d+)\.(\d+)') { "$($Matches[1]).$($Matches[2])" } else { 'instalado' }
    }
    $jp = Join-Path $dest 'jogar.ps1'
    if (Test-Path $jp) {
        $m = Select-String -Path $jp -Pattern "-Exe\s*=?\s*'((?:[^']|'')+)'" | Select-Object -First 1
        if ($m) { $res.JogoExe = $m.Matches[0].Groups[1].Value -replace "''", "'" }
    }
    if ($R.Gen -ne $geracao) { return }
    $R.Rapido = $res.Clone(); $R.RapidoPronto = $true

    # cache compartilhado (todas as instalações): pode levar alguns segundos
    $base = Join-Path (Pasta-Dados) 'cache'
    # Nada mudou desde a última leitura (exe, pipelines, shaders, cache do driver)? Usa a de antes: contar
    # 200 mil arquivos e rodar o "warm --limit 0" a cada 5 minutos pesava na CPU, no disco e na memória.
    # Só o exe e os arquivos de pipelines (sem o .lock): o próprio "warm --limit 0" mexe na pasta de
    # shaders e no cache do driver, e com eles na conta ele rodava de novo a cada leitura.
    function Assinatura {
        $marcas = @("$dest")
        if (Test-Path -LiteralPath $exe) { $marcas += (Get-Item -LiteralPath $exe).LastWriteTimeUtc.Ticks }
        foreach ($a in @(Get-ChildItem (Join-Path $base 'pipelines') -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -ne '.lock' } | Sort-Object Name)) {
            $marcas += "$($a.Name):$($a.Length):$($a.LastWriteTimeUtc.Ticks)"
        }
        $marcas -join '|'
    }
    $assin = Assinatura
    # a última leitura fica num arquivo da pasta: abrir o instalador de novo não refaz a conta
    $arqCache = Join-Path $dest '.instalador-cache.json'
    if (-not $R.CacheRes -and -not $R.CacheLido -and (Test-Path -LiteralPath $arqCache)) {
        $R.CacheLido = $true
        try {
            $j = Get-Content -LiteralPath $arqCache -Raw | ConvertFrom-Json
            $h = @{}; foreach ($pr in $j.Res.PSObject.Properties) { $h[$pr.Name] = $pr.Value }
            if ($h.PipesData) { try { $h.PipesData = [datetime]$h.PipesData } catch { $h.Remove('PipesData') } }
            $R.CacheRes = $h; $R.CacheAssin = [string]$j.Assin
        } catch {}
    }
    if ($R.CacheAssin -eq $assin -and $R.CacheRes) {
        foreach ($k in $R.CacheRes.Keys) { $res[$k] = $R.CacheRes[$k] }
        if ($R.Gen -eq $geracao) { $R.Res = $res; $R.Done = $true }
        return
    }
    $sh = Tam (Join-Path $base 'shaders'); $res.ShN = $sh[0]; $res.ShB = $sh[1]
    $res.DxB = (Tam (Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'))[1]
    $wd = Join-Path $base 'pipelines\warm-done.txt'
    $res.PipesData = if (Test-Path $wd) { (Get-Item $wd).LastWriteTime } else { $null }
    # Pipelines prontos PARA ESTE victory.exe: "warm --limit 0" calcula a impressão digital
    # dele (tradutor + driver + caminho do programa + placa) e só conta, sem criar nada.
    $res.Pipes = $null
    # um warm de uma leitura anterior ainda rodando: não abre outro darner.exe junto
    if ($res.Exe -and $R.WarmRodando) {
        foreach ($k in 'Pipes', 'Conhecidos', 'Placa', 'Ruins', 'Faltam') { if ($R.CacheRes -and $R.CacheRes.ContainsKey($k)) { $res[$k] = $R.CacheRes[$k] } }
    } elseif ($res.Exe) {
        $R.WarmRodando = $true
        try {
            $psi = New-Object Diagnostics.ProcessStartInfo
            # o próprio exe (sem cmd no meio), para a prioridade baixa valer nele
            $psi.FileName = $exe
            $psi.Arguments = 'warm --limit 0'
            $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true; $psi.CreateNoWindow = $true
            $psi.WorkingDirectory = $dest
            $psi.EnvironmentVariables['VICTORY_LOG'] = 'error'; $psi.EnvironmentVariables['DARNER_LOG'] = 'error'
            $p = [Diagnostics.Process]::Start($psi)
            try { $p.PriorityClass = 'BelowNormal' } catch {}   # só conta: não disputa a CPU com o resto do PC
            $saida = $p.StandardOutput.ReadToEndAsync(); $erros = $p.StandardError.ReadToEndAsync()
            if (-not $p.WaitForExit(120000)) { try { $p.Kill() } catch {} }
            $R.WarmRodando = $false
            $txt = $saida.Result + "`n" + $erros.Result
            if ($txt -match '(\d+) pipelines known, (\d+) made before \(([0-9a-f]+), on ([^)]*)\), (\d+) bad; (\d+) to make') {
                $res.Conhecidos = [int]$Matches[1]; $res.Pipes = [int]$Matches[2]
                $res.Placa = $Matches[4]; $res.Ruins = [int]$Matches[5]; $res.Faltam = [int]$Matches[6]
            } elseif ($txt -match '(\d+) pipelines known, \d+ to warm, named in [\d.]+ s \(\d+ have no host pipeline here\); (\d+) made before by what is in them \(([0-9a-f]+), on ([^)]*)\), (\d+) the same as another, (\d+) bad; (\d+) to make') {
                # formato do VIctory v2026.11.30.02+ (marcas por nome; os gêmeos contam como prontos)
                $res.Conhecidos = [int]$Matches[1]; $res.Pipes = [int]$Matches[2] + [int]$Matches[5]
                $res.Placa = $Matches[4]; $res.Ruins = [int]$Matches[6]; $res.Faltam = [int]$Matches[7]
            }
        } catch {} finally { $R.WarmRodando = $false }
    }
    $guarda = @{}
    foreach ($k in 'ShN', 'ShB', 'DxB', 'PipesData', 'Pipes', 'Conhecidos', 'Placa', 'Ruins', 'Faltam') { if ($res.ContainsKey($k)) { $guarda[$k] = $res[$k] } }
    $assin = Assinatura   # depois do warm: o que ele mesmo escreveu não conta como mudança
    $R.CacheRes = $guarda; $R.CacheAssin = $assin
    if (Test-Path -LiteralPath $dest) {
        try {
            $gj = $guarda.Clone(); if ($gj.PipesData) { $gj.PipesData = ([datetime]$gj.PipesData).ToString('o') }
            @{ Assin = $assin; Res = $gj } | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $arqCache -Encoding UTF8
        } catch {}
    }
    if ($R.Gen -eq $geracao) { $R.Res = $res; $R.Done = $true }
}
# versão nova? (compara o commit local com o main do Darner no Codeberg), em paralelo
$varreduraOnline = {
    param($R, [int]$geracao, [string]$dest)
    . ([scriptblock]::Create($R.Comum))
    $o = @{ Atras = 0; Verificou = $false; Migrar = $false }
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $cab = @{ 'User-Agent' = 'AJCorrea-Instalador'; 'Accept' = 'application/vnd.github+json' }
    # a versão pronta mais nova (pré-releases darner-oficial-<commit> do ajcorrea/Victory-NVIDIA)
    try {
        $rels = Invoke-RestMethod -Uri 'https://api.github.com/repos/ajcorrea/Victory-NVIDIA/releases?per_page=30' -Headers $cab -TimeoutSec 15
        $rl = @($rels) | Where-Object { -not $_.draft -and $_.tag_name -like 'darner-oficial-*' } | Sort-Object { [datetime]$_.created_at } -Descending | Select-Object -First 1
        if ($rl) {
            $arqs = @{}; foreach ($a in @($rl.assets)) { $arqs[$a.name] = $a.browser_download_url }
            $w = Invoke-WebRequest -Uri $arqs['build.json'] -Headers @{ 'User-Agent' = 'AJCorrea-Instalador' } -TimeoutSec 15 -UseBasicParsing
            $txt = if ($w.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($w.Content) } else { [string]$w.Content }
            $b = $txt.TrimStart([char]0xFEFF) | ConvertFrom-Json
            $en = if ($arqs['darner.exe']) { 'darner.exe' } else { 'victory.exe' }
            if ($b.commit -match '^[0-9a-f]{40}$' -and $b.exe_sha256 -and $arqs[$en] -and $arqs[$b.zip]) {
                $o.Pronto = @{ Nome = [string]$b.nome; Commit = [string]$b.commit; ExeHash = [string]$b.exe_sha256; ZipHash = [string]$b.zip_sha256
                               ExeUrl = $arqs[$en]; ZipUrl = $arqs[$b.zip]; Bytes = [int64]$b.exe_bytes
                               Data = ([datetime]$b.data).ToLocalTime(); Json = $txt.TrimStart([char]0xFEFF) }
            }
        }
    } catch {}
    $local = ''
    if ((Test-Path (Join-Path $dest '.git')) -and (Get-Command git -ErrorAction SilentlyContinue)) { $local = (git -C $dest rev-parse HEAD 2>$null) -join '' }
    elseif (Test-Path (Join-Path $dest 'build-oficial.json')) { try { $local = [string](Get-Content (Join-Path $dest 'build-oficial.json') -Raw | ConvertFrom-Json).commit } catch {} }
    if ($local) {
        $api = 'https://codeberg.org/api/v1/repos/TrustNo1-Coder/Darner'
        $cabCb = @{ 'User-Agent' = 'AJCorrea-Instalador'; 'Accept' = 'application/json' }
        try {
            # os 50 commits mais novos do main: quantos vêm antes do commit desta pasta
            # (o PowerShell 5.1 devolve a lista JSON como um item só: o ForEach-Object abre)
            $cs = @((Invoke-RestMethod -Uri "$api/commits?sha=main&limit=50&stat=false&verification=false&files=false" -Headers $cabCb -TimeoutSec 15) | ForEach-Object { $_ })
            $pos = -1
            for ($k = 0; $k -lt $cs.Count; $k++) { if ([string]$cs[$k].sha -eq $local) { $pos = $k; break } }
            if ($pos -ge 0) { $o.Atras = $pos }
            elseif (-not (Eh-Darner $dest)) { $o.Migrar = $true; $o.Atras = -1 }
            else { $o.Atras = -1 }
            if ($o.Atras -ne 0 -and $cs.Count) {
                $o.NovoData = ([datetime]$cs[0].commit.committer.date).ToLocalTime()
                $o.NovoMsg = ([string]$cs[0].commit.message -split "`n")[0]
            }
            $o.Verificou = $true
        } catch {
            # sem API: pelo menos o commit mais novo
            if (Get-Command git -ErrorAction SilentlyContinue) {
                $remoto = ((git ls-remote https://codeberg.org/TrustNo1-Coder/Darner.git refs/heads/main 2>$null) -join '') -split '\s' | Select-Object -First 1
                if ($remoto) { $o.Verificou = $true; if ($remoto -ne $local) { $o.Atras = -1; if (-not (Eh-Darner $dest)) { $o.Migrar = $true } } }
            }
        }
        try {
            $rel = @((Invoke-RestMethod -Uri "$api/releases?limit=1" -Headers $cabCb -TimeoutSec 10) | ForEach-Object { $_ })
            if ($rel.Count) { $o.Release = [string]$rel[0].tag_name }
        } catch {}
    }
    if ($R.Gen -eq $geracao) { $R.Online = $o; $R.OnlineDone = $true }
}
$R = [hashtable]::Synchronized(@{ Done = $false; RapidoPronto = $false; OnlineDone = $false; Gen = 0; Comum = $ComumTxt })
function Destino-Atual { Pasta-Proj $ui.TxtPasta.Text.Trim().Trim('"') }
# As tarefas em segundo plano das varreduras: as que terminaram são fechadas na próxima, senão
# cada atualização automática deixava um runspace aberto e a memória do instalador só crescia.
$script:jobs = New-Object Collections.ArrayList
function Iniciar-Job($bloco, [object[]]$args2) {
    foreach ($t in @($script:jobs)) {
        if ($t.H.IsCompleted) {
            try { [void]$t.P.EndInvoke($t.H) } catch {}
            try { $t.P.Dispose(); $t.Rs.Dispose() } catch {}
            $script:jobs.Remove($t)
        }
    }
    $rs = [runspacefactory]::CreateRunspace(); $rs.Open()
    $j = [powershell]::Create(); $j.Runspace = $rs
    [void]$j.AddScript($bloco.ToString())
    foreach ($a in $args2) { [void]$j.AddArgument($a) }
    $h = $j.BeginInvoke()
    [void]$script:jobs.Add(@{ P = $j; Rs = $rs; H = $h })
}
$script:aplicou = @{}
$script:modoTocado = $false
function Mostrar-Modo {
    $pr = [bool]$ui.ModoPronto.IsChecked
    if (-not $S.Running) { foreach ($i in 0, 3) { Mostrar-Etapa $i $(if ($pr) { 'off' } else { '' }) } }
    $o = $script:resOnline
    if (-not $pr) {
        $ui.ProntoInfo.Text = 'Compila na sua máquina: Git, Rust e Visual Studio C++ (cerca de 8 GB no C:).'
        $ui.ProntoInfo.Foreground = Pincel '#93A1B5'
    } elseif (-not $script:aplicou.Online -and -not ($script:silencioso -and $o)) {
        $ui.ProntoInfo.Text = 'Procurando o darner.exe pronto' + @('.', '..', '...')[$script:giro % 3]
        $ui.ProntoInfo.Foreground = Pincel '#93A1B5'
    } elseif ($o -and $o.Pronto) {
        $ui.ProntoInfo.Text = 'Oficial {0} · {1} · {2} · sem Git, Rust ou Visual Studio' -f $o.Pronto.Nome, $o.Pronto.Data.ToString('dd/MM HH:mm'), (Fmt-Bytes $o.Pronto.Bytes)
        $ui.ProntoInfo.Foreground = Pincel '#93A1B5'
    } else {
        $ui.ProntoInfo.Text = 'Nenhum darner.exe pronto encontrado (sem internet?): use Compilar no PC.'
        $ui.ProntoInfo.Foreground = Pincel '#F2A93B'
    }
}
$ui.ModoCompilar.Add_Checked({ $script:modoTocado = $true; $ui.Erro.Visibility = 'Collapsed'; Mostrar-Modo; Mostrar-Aviso })
$ui.ModoPronto.Add_Checked({ $script:modoTocado = $true; $ui.Erro.Visibility = 'Collapsed'; Mostrar-Modo; Mostrar-Aviso })
Mostrar-Modo
# -Silencioso: atualização automática, sem apagar o que está na tela enquanto lê de novo;
# -SemOnline: só o que é local (a parte online fica como estava)
$script:silencioso = $false
function Varrer-Pasta([switch]$Silencioso, [switch]$SemOnline) {
    if ($S.Running) { return }
    try { Atualizar-DicaLogs } catch {}
    $p = $ui.TxtPasta.Text.Trim().Trim('"')
    if (-not $p -or -not [IO.Path]::IsPathRooted($p)) { return }
    $R.Gen++; $R.Done = $false; $R.RapidoPronto = $false; $R.OnlineDone = $false
    $script:aplicou = @{}
    $script:silencioso = [bool]$Silencioso -and $null -ne $script:resLocal
    if (-not $script:silencioso) {
        $script:resLocal = $null; $script:resOnline = $null
        $ui.InstEstado.Text = 'procurando...'
        $ui.InstSelo.Background = Pincel '#2F3B4D'; $ui.InstEstado.Foreground = Pincel '#93A1B5'
        $ui.CachePipes.Text = '…'; $ui.CacheShaders.Text = '…'; $ui.CacheDriver.Text = '…'
        $ui.CacheShadersMb.Text = 'shaders traduzidos · lendo…'; $ui.CachePipesData.Text = 'pipelines prontos · lendo…'
    }
    Iniciar-Job $varredura @($R, $R.Gen, (Destino-Atual))
    if ($SemOnline -and $script:silencioso) { $script:aplicou.OnlineSemMudar = $true }
    else { Iniciar-Job $varreduraOnline @($R, $R.Gen, (Destino-Atual)) }
    $script:giro = 0
    $script:ultimaLeitura = Get-Date
    $timerCache.Start()
}
function Selo([string]$texto, [string]$fundo, [string]$cor) {
    $ui.InstEstado.Text = $texto; $ui.InstSelo.Background = Pincel $fundo; $ui.InstEstado.Foreground = Pincel $cor
}
# aviso de versão nova / recompilar: junta a parte local (Recompilar) com a online (commits novos)
function Mostrar-Aviso {
    $res = $script:resLocal; $o = $script:resOnline
    if (-not $res) { return }
    $usaPronto = $ui.ModoPronto.IsChecked -and $o -and $o.Pronto
    if ($res.Git -and $o -and $o.Migrar) {
        $ui.AvisoTxt.Text = '{0} O VIctory-NVIDIA agora é Darner (Codeberg). Clique em Migrar para Darner: opções, shaders e saves vão junto.' -f [char]0x2191
        $ui.AvisoNovo.ToolTip = 'O repositório do GitHub saiu do ar. O código passa a vir de codeberg.org/TrustNo1-Coder/Darner; nada é apagado.'
        $ui.AvisoNovo.Visibility = 'Visible'
        if (-not $S.Running) { $ui.BtnInstalar.Content = 'Migrar para Darner' }
    } elseif ($res.Git -and $usaPronto -and $res.Pronto -and [string]$res.Pronto.commit -ne $o.Pronto.Commit) {
        $ui.AvisoTxt.Text = '{0} darner.exe pronto novo: {1} ({2}). Clique em Atualizar.' -f [char]0x2191, $o.Pronto.Nome, $o.Pronto.Data.ToString('dd/MM HH:mm')
        $ui.AvisoNovo.ToolTip = 'Versão oficial já compilada pelo GitHub Actions.'
        $ui.AvisoNovo.Visibility = 'Visible'
    } elseif ($res.Git -and $usaPronto -and $res.Pronto -and $o.Atras -ne 0) {
        $ui.AvisoTxt.Text = '{0} O oficial tem commits novos; o darner.exe pronto sai em até 2 horas.' -f [char]0x2191
        $ui.AvisoNovo.ToolTip = 'Para usar agora, escolha Compilar no PC.'
        $ui.AvisoNovo.Visibility = 'Visible'
    } elseif ($res.Git -and $o -and $o.Atras -ne 0 -and -not ($usaPronto -and $res.Pronto)) {
        $ui.AvisoTxt.Text = if ($o.Atras -gt 0) {
            '{0} {1} commits novos no Darner (o mais novo de {2}). Clique em Atualizar e compilar.' -f [char]0x2191, $o.Atras, $o.NovoData.ToString('dd/MM HH:mm')
        } else { '{0} Há uma versão nova no Darner. Clique em Atualizar e compilar.' -f [char]0x2191 }
        $ui.AvisoNovo.ToolTip = if ($o.NovoMsg) { "Último commit: $($o.NovoMsg)" } else { $null }
        $ui.AvisoNovo.Visibility = 'Visible'
    } elseif ($res.Recompilar) {
        $ui.AvisoTxt.Text = '{0} O código foi atualizado depois da última compilação. Clique em Atualizar e compilar.' -f [char]0x2191
        $ui.AvisoNovo.ToolTip = $null
        $ui.AvisoNovo.Visibility = 'Visible'
    } elseif ($o) { $ui.AvisoNovo.Visibility = 'Collapsed' }
    if ($res.Git) {
        $sub = if (-not $o) { 'versão do código · conferindo online' + @('.', '..', '...')[$script:giro % 3] }
               elseif (-not $o.Verificou) { 'versão do código · sem conferir' }
               elseif ($o.Atras -eq 0) { 'versão do código · atual' } else { 'versão do código · desatualizada' }
        $ui.InstVersaoSub.Text = $sub
        $ui.InstVersao.ToolTip = (@($(if ($res.CommitData) { "Commit de $($res.CommitData)" }), $(if ($o -and $o.Release) { "Última release publicada: $($o.Release)" })) | Where-Object { $_ }) -join "`n"
    }
}
$timerCache = New-Object Windows.Threading.DispatcherTimer
$timerCache.Interval = [TimeSpan]::FromMilliseconds(250)
$timerCache.Add_Tick({
    $script:giro++
    # 1) parte rápida: botões, selo, versão local, opções do jogo
    if ($R.RapidoPronto -and -not $script:aplicou.Rapido) {
        $script:aplicou.Rapido = $true
        $res = $R.Rapido; $script:resLocal = $res
        # já instalado e com o atalho: libera Jogar e Abrir pasta sem precisar instalar de novo
        if (-not $S.Running) {
            $jc = Join-Path (Destino-Atual) 'jogar.cmd'
            $pronto = $res.Exe -and (Test-Path -LiteralPath $jc) -and $res.JogoExe -and (Test-Path -LiteralPath $res.JogoExe)
            $ui.BtnJogar.IsEnabled = [bool]$pronto
            $ui.BtnAbrir.IsEnabled = Test-Path -LiteralPath (Destino-Atual)
            if ($pronto) {
                $em = Exp-Instalada
                $ui.Status.Text = if ($em) { "Pronto para jogar (exp. $($em.nome))." } else { 'Pronto para jogar.' }
                $ui.Status.Foreground = Pincel '#57C891'
            }
        }
        if ($res.Git -and $res.Exe) {
            Selo 'instalado' '#123524' '#57C891'
            $ui.BtnInstalar.Content = 'Atualizar e compilar'
        } elseif ($res.Git) {
            Selo 'código baixado, falta compilar' '#3A2C10' '#F2A93B'
            $ui.BtnInstalar.Content = 'Compilar e terminar'
        } else {
            Selo 'nova instalação' '#2F3B4D' '#C9D3E0'
            $ui.BtnInstalar.Content = 'Instalar'
        }
        $ui.InstVersao.Text = if ($res.Commit) { $res.Commit } else { '—' }
        $ui.InstVersaoSub.Text = if ($res.CommitData) { "versão do código · $($res.CommitData)" } else { 'versão do código' }
        $ui.InstExe.Text = if ($res.Exe) { $res.ExeData.ToString('dd/MM HH:mm') } else { '—' }
        $ui.InstExeSub.Text = if ($res.Exe) { "darner.exe · $(Fmt-Bytes $res.ExeB)" } else { 'darner.exe compilado' }
        $expUso = Exp-Instalada
        if ($expUso -and $res.Exe) { $ui.InstExeSub.Text = "darner.exe · exp. $($expUso.nome)"; $ui.InstExeSub.Foreground = Pincel '#F2A93B' }
        else { $ui.InstExeSub.Foreground = Pincel '#93A1B5' }
        $ui.InstArq.Text = if ($res.Git) { ('{0}  /  {1}' -f $(if ($res.Nvidia) { 'DLSS ✓' } else { 'DLSS —' }), $(if ($res.Amd) { 'FSR ✓' } else { 'FSR —' })) } else { '—' }
        if ($res.JogoExe -and -not $ui.TxtJogo.Text.Trim()) { $ui.TxtJogo.Text = Split-Path $res.JogoExe }
        Mostrar-DX $res.Agility ([bool]$res.Exe)
        if ($res.Pronto -and -not $script:modoTocado) { $ui.ModoPronto.IsChecked = $true; $script:modoTocado = $false }
        if ($script:pastaOpcoes -ne (Destino-Atual)) { Carregar-Opcoes (Destino-Atual) }
    }
    # 2) online: commits novos (o indicador gira enquanto confere)
    if ($script:aplicou.Rapido -and -not $script:aplicou.Online -and $script:aplicou.OnlineSemMudar) {
        $script:aplicou.Online = $true; Mostrar-Aviso; Mostrar-Modo
    }
    if ($script:aplicou.Rapido -and -not $script:aplicou.Online) {
        if ($R.OnlineDone) { $script:aplicou.Online = $true; $script:resOnline = $R.Online; if ($ui.Erro.Text -like 'Ainda procurando*') { $ui.Erro.Visibility = 'Collapsed' } }
        Mostrar-Aviso
        Mostrar-Modo
    }
    # 3) cache e pipelines
    if ($R.Done -and -not $script:aplicou.Cache) {
        $script:aplicou.Cache = $true
        $res = $R.Res
        $ui.CacheShaders.Text = '{0:N0}' -f $res.ShN
        $ui.CacheShadersMb.Text = "shaders traduzidos · $(Fmt-Bytes $res.ShB)"
        $ui.CacheDriver.Text = Fmt-Bytes $res.DxB
        if ($null -ne $res.Pipes) {
            $ui.CachePipes.Text = ('{0:N0}' -f $res.Pipes) + $(if ($res.Conhecidos) { (' / {0:N0}' -f $res.Conhecidos) } else { '' })
            $soUsados = $res.Conhecidos -and $res.Pipes -lt ($res.Conhecidos * 0.9)
            if ($res.Conhecidos -and $res.Faltam -eq 0 -and $soUsados) {
                $ui.CachePipesData.Text = 'pipelines prontos · só os já usados'; $ui.CachePipes.Foreground = Pincel '#F2A93B'
                $ui.Preload.Content = 'Preparar shaders (todos os pipelines)'
            } elseif ($res.Conhecidos -and $res.Faltam -eq 0) {
                $ui.CachePipesData.Text = 'pipelines prontos · completo'; $ui.CachePipes.Foreground = Pincel '#57C891'
                $ui.Preload.Content = 'Preparar shaders (já está completo)'
            } elseif ($res.Pipes -gt 0) {
                $ui.CachePipesData.Text = ('pipelines prontos · faltam {0:N0}' -f $res.Faltam); $ui.CachePipes.Foreground = Pincel '#F2A93B'
                $ui.Preload.Content = 'Preparar shaders (completa o que falta)'
            } else {
                $ui.CachePipesData.Text = 'pipelines prontos · sem preload'; $ui.CachePipes.Foreground = Pincel '#F2A93B'
                $ui.Preload.Content = 'Preparar shaders (evita travadas)'
            }
            $ui.PipesBox.ToolTip = ('Prontos para este darner.exe, na {0}. O driver guarda por caminho do programa: outra pasta refaz tudo.' -f $res.Placa)
        } else {
            $ui.CachePipes.Text = '—'; $ui.CachePipes.Foreground = Pincel '#E9EEF5'
            $ui.CachePipesData.Text = if ($res.Exe) { 'pipelines: sem resposta' } else { 'pipelines prontos (após compilar)' }
            $ui.Preload.Content = 'Preparar shaders (evita travadas)'
        }
    } elseif (-not $script:aplicou.Cache -and -not $script:silencioso) {
        $ui.CachePipesData.Text = 'pipelines prontos · lendo' + @('.', '..', '...')[$script:giro % 3]
    }
    if ($script:aplicou.Rapido -and $script:aplicou.Online -and $script:aplicou.Cache) { $timerCache.Stop() }
})
# ---------------------------------------------------------------------------- detecção do jogo (em segundo plano)
# Com o campo vazio: procura game_scarlett_master.exe nos discos (até 3 níveis de pasta).
# Com o campo preenchido: confere o exe e lê a versão no appxmanifest.xml (o VIctory pede 1.0.2.1).
$varreduraJogo = {
    param($JG, [int]$geracao, [string]$pasta, [string]$excluir)
    $res = @{ Pasta = ''; Versao = ''; Tamanho = 0; Procurou = $false }
    function Conferir([string]$p) {
        $exe = Join-Path $p 'game_scarlett_master.exe'
        if (-not (Test-Path -LiteralPath $exe)) { return $false }
        $res.Pasta = $p
        $res.Tamanho = (Get-Item -LiteralPath $exe).Length
        $man = Join-Path $p 'appxmanifest.xml'
        if (Test-Path -LiteralPath $man) {
            try { $res.Versao = ([xml](Get-Content -LiteralPath $man -Raw)).Package.Identity.Version } catch {}
        }
        return $true
    }
    if ($pasta) {
        [void](Conferir $pasta)
    } else {
        $res.Procurou = $true
        $pular = @('windows', 'program files', 'program files (x86)', 'programdata', '$recycle.bin', 'system volume information',
                   'appdata', 'recovery', 'perflogs', 'node_modules', '.git', 'target', 'msocache', 'onedrivetemp')
        $discos = [IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady }
        $achou = $false
        foreach ($d in $discos) {
            $fila = New-Object 'System.Collections.Generic.Queue[object]'
            $fila.Enqueue(@($d.RootDirectory.FullName, 0))
            while ($fila.Count -gt 0 -and -not $achou) {
                $item = $fila.Dequeue(); $dir = $item[0]; $nivel = $item[1]
                if ($excluir -and $dir.StartsWith($excluir, [StringComparison]::OrdinalIgnoreCase)) { continue }
                if (Conferir $dir) { $achou = $true; break }
                if ($nivel -ge 3) { continue }
                try {
                    foreach ($sub in [IO.Directory]::EnumerateDirectories($dir)) {
                        $nome = [IO.Path]::GetFileName($sub).ToLower()
                        if ($pular -notcontains $nome) { $fila.Enqueue(@($sub, $nivel + 1)) }
                    }
                } catch {}
            }
            if ($achou) { break }
        }
    }
    if ($JG.Gen -eq $geracao) { $JG.Res = $res; $JG.Done = $true }
}
$JG = [hashtable]::Synchronized(@{ Done = $false; Gen = 0 })
function Varrer-Jogo {
    $JG.Gen++; $JG.Done = $false
    $txt = $ui.TxtJogo.Text.Trim().Trim('"')
    $ui.JogoInfo.Text = if ($txt) { 'conferindo...' } else { 'procurando game_scarlett_master.exe nos discos...' }
    $ui.JogoInfo.Foreground = Pincel '#93A1B5'
    $excl = ''
    try { $excl = [IO.Path]::GetFullPath((Destino-Atual)) } catch {}
    $rs3 = [runspacefactory]::CreateRunspace(); $rs3.Open()
    $jj = [powershell]::Create(); $jj.Runspace = $rs3
    [void]$jj.AddScript($varreduraJogo.ToString()).AddArgument($JG).AddArgument($JG.Gen).AddArgument($txt).AddArgument($excl)
    [void]$jj.BeginInvoke()
    $timerJogo2.Start()
}
$timerJogo2 = New-Object Windows.Threading.DispatcherTimer
$timerJogo2.Interval = [TimeSpan]::FromMilliseconds(250)
$timerJogo2.Add_Tick({
    if (-not $JG.Done) { return }
    $timerJogo2.Stop()
    $jr = $JG.Res
    if ($jr.Pasta) {
        if ($jr.Procurou -and -not $ui.TxtJogo.Text.Trim()) {
            $script:preenchendoJogo = $true
            $ui.TxtJogo.Text = $jr.Pasta
            $script:preenchendoJogo = $false
        }
        $ver = if ($jr.Versao) { "versão $($jr.Versao)" } else { 'versão desconhecida' }
        $ui.JogoInfo.Text = '{0} game_scarlett_master.exe · {1} · {2}{3}' -f [char]0x2713, $ver, (Fmt-Bytes $jr.Tamanho), $(if ($jr.Procurou) { ' · encontrado sozinho' } else { '' })
        if ($jr.Versao -and $jr.Versao -ne '1.0.2.1') {
            $ui.JogoInfo.Text += ' · o Darner espera a 1.0.2.1'
            $ui.JogoInfo.Foreground = Pincel '#F2A93B'
        } else { $ui.JogoInfo.Foreground = Pincel '#57C891' }
    } elseif ($jr.Procurou) {
        $ui.JogoInfo.Text = 'Jogo não encontrado nos discos: escolha a pasta do seu dump.'
        $ui.JogoInfo.Foreground = Pincel '#F2A93B'
    } else {
        $ui.JogoInfo.Text = 'Não achei game_scarlett_master.exe nessa pasta.'
        $ui.JogoInfo.Foreground = Pincel '#EF6B61'
    }
})
$script:preenchendoJogo = $false
$timerJogo = New-Object Windows.Threading.DispatcherTimer
$timerJogo.Interval = [TimeSpan]::FromMilliseconds(700)
$timerJogo.Add_Tick({ $timerJogo.Stop(); Varrer-Jogo })
$ui.TxtJogo.Add_TextChanged({ if (-not $script:preenchendoJogo) { $timerJogo.Stop(); $timerJogo.Start() } })

# reler quando a pasta mudar (espera o usuário parar de digitar)
$timerPasta = New-Object Windows.Threading.DispatcherTimer
$timerPasta.Interval = [TimeSpan]::FromMilliseconds(700)
$timerPasta.Add_Tick({ $timerPasta.Stop(); Varrer-Pasta })
$ui.TxtPasta.Add_TextChanged({ $timerPasta.Stop(); $timerPasta.Start() })

# ---------------------------------------------------------------------------- eventos simples
$ui.LinkGit.Add_MouseLeftButtonUp({ Start-Process $GitHub })
$ui.LinkUp.Add_MouseLeftButtonUp({ Start-Process $Upstream })
function Escolher-Pasta([Windows.Controls.TextBox]$Campo, [string]$Descricao) {
    $d = New-Object System.Windows.Forms.FolderBrowserDialog
    $d.Description = $Descricao
    if ($Campo.Text -and (Test-Path $Campo.Text)) { $d.SelectedPath = $Campo.Text }
    if ($d.ShowDialog() -eq 'OK') { $Campo.Text = $d.SelectedPath }
}
$ui.BtnPasta.Add_Click({ Escolher-Pasta $ui.TxtPasta 'Onde instalar o Darner' })
$ui.BtnJogo.Add_Click({ Escolher-Pasta $ui.TxtJogo 'Pasta do seu dump (com game_scarlett_master.exe)' })
$limparErro = { $ui.Erro.Visibility = 'Collapsed' }
$ui.TxtPasta.Add_TextChanged($limparErro)
$ui.TxtJogo.Add_TextChanged($limparErro)

# ============================================================================ trabalho (em segundo plano)
$worker = {
    param($S)
    $ErrorActionPreference = 'Continue'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $C = $S.Config
    function Log([string]$t, [string]$k = 'info') { $S.Queue.Enqueue(@($k, $t)) }
    function Etapa([int]$i, [string]$st) { $S.Steps[$i] = $st }
    function Falhar([string]$t) { throw $t }
    ${function:Escrever-Jogar} = [scriptblock]::Create($S.FnJogar)
    . ([scriptblock]::Create($S.Comum))
    # leva um repositório do VIctory-NVIDIA (GitHub, fora do ar) ao Darner no Codeberg, sem apagar target, SDKs nem opções
    function Migrar-Origem([string]$d) {
        $url = (git -C $d remote get-url origin 2>$null) -join ''
        if ($url -match 'codeberg\.org/TrustNo1-Coder/Darner') { return $false }
        Log 'O VIctory-NVIDIA agora é Darner: trocando a origem do código para o Codeberg...'
        if ($url) { Rodar 'git' "-C `"$d`" remote set-url origin $($S.UpGit)" | Out-Null }
        else { Rodar 'git' "-C `"$d`" remote add origin $($S.UpGit)" | Out-Null }
        if ((Rodar 'git' "-C `"$d`" fetch --progress origin main") -ne 0) { Falhar 'git fetch do Codeberg falhou.' }
        if ((Rodar 'git' "-C `"$d`" checkout -f -B main origin/main") -ne 0) { Falhar 'git checkout do Darner falhou.' }
        Rodar 'git' "-C `"$d`" branch --set-upstream-to=origin/main main" | Out-Null
        Log 'Código migrado para o Darner (Codeberg)' 'ok'
        return $true
    }
    function Atualizar-Path {
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                    [Environment]::GetEnvironmentVariable('Path', 'User') + ";$env:USERPROFILE\.cargo\bin"
    }
    function Tem([string]$n) { [bool](Get-Command $n -ErrorAction SilentlyContinue) }
    # Executa um programa, mandando cada linha (stdout + stderr) para o log
    function Rodar([string]$exe, [string]$argumentos, [string]$pasta = $null) {
        $psi = New-Object Diagnostics.ProcessStartInfo
        $psi.FileName = "$env:SystemRoot\System32\cmd.exe"
        $psi.Arguments = "/d /s /c `"`"$exe`" $argumentos 2>&1`""
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.CreateNoWindow = $true
        $psi.StandardOutputEncoding = [Text.Encoding]::UTF8
        if ($pasta) { $psi.WorkingDirectory = $pasta }
        $p = [Diagnostics.Process]::Start($psi)
        $S.Proc = $p
        $script:saida = New-Object Collections.Generic.List[string]
        while ($null -ne ($l = $p.StandardOutput.ReadLine())) {
            $l = $l -replace '\x1b\[[0-9;]*[A-Za-z]', ''
            if ($l.Trim()) { Log ('  ' + $l) 'out'; $script:saida.Add($l) }
        }
        $p.WaitForExit()
        $S.Proc = $null
        return $p.ExitCode
    }
    function Msvc {
        $vsw = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
        if (-not (Test-Path $vsw)) { return $null }
        $r = & $vsw -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
        if ($r) { return ($r | Select-Object -First 1) } else { return $null }
    }
    # Ferramenta que falta: pelo winget; sem winget (comum no Windows 10) ou se ele falhar,
    # baixa do site oficial, confere a assinatura digital e instala sem janelas.
    function Instalar-Ferramenta([string]$nome, [string]$id, [string]$extra, [scriptblock]$url, [string]$arqNome, [string]$silencioso, [string]$urlSha = '') {
        if ((Tem 'winget') -and -not $C.SemWinget) {
            Log "Instalando $nome pelo winget (o Windows pode pedir confirmação)..."
            $c = Rodar 'winget' "install --id $id -e --source winget --accept-package-agreements --accept-source-agreements $extra"
            if ($c -eq 0 -or $c -eq -1978335189) { Atualizar-Path; return }
            $motivo = Erro-Conhecido (($script:saida -join ' ') + " $c")
            if ($motivo -eq 'falta espaço no disco') { Falhar "não foi possível instalar ${nome}: falta espaço no disco. Libere espaço no C: (o Visual Studio C++ ocupa uns 7 GB) e tente de novo." }
            Log "O winget não conseguiu instalar $nome (código $c$(if ($motivo) { ": $motivo" })): baixando do site oficial..." 'warn'
        } else {
            Log "winget não encontrado (comum no Windows 10): baixando $nome do site oficial..."
        }
        $pasta = Join-Path $env:TEMP 'victory-ferramentas'
        New-Item -ItemType Directory -Force $pasta | Out-Null
        $arq = Join-Path $pasta $arqNome
        try {
            $u = & $url
            Log "  $u"
            Invoke-WebRequest -Uri $u -OutFile $arq -UseBasicParsing -TimeoutSec 600 -Headers @{ 'User-Agent' = 'AJCorrea-Instalador' }
        } catch { Falhar "não foi possível baixar $nome ($($_.Exception.Message)). Instale manualmente e abra o instalador de novo." }
        Log ("  {0} ({1:N1} MB)" -f $arqNome, ((Get-Item $arq).Length / 1MB))
        if ($urlSha) {
            # sem assinatura digital (o rustup-init.exe não é assinado): confere o SHA-256 publicado pelo próprio site
            $esperado = ''
            try {
                $w = (Invoke-WebRequest -Uri $urlSha -UseBasicParsing -TimeoutSec 30).Content
                if ($w -is [byte[]]) { $w = [Text.Encoding]::ASCII.GetString($w) }
                $esperado = ($w.Trim() -split '\s+')[0].ToUpper()
            } catch {}
            $tem = (Get-FileHash $arq -Algorithm SHA256).Hash
            if (-not $esperado -or $tem -ne $esperado) { Falhar "$nome baixado não confere com o SHA-256 oficial: instalação cancelada." }
            Log "  SHA-256 confere com o publicado ($($tem.Substring(0, 12))…)" 'ok'
        } else {
            $sig = Get-AuthenticodeSignature -FilePath $arq
            if ($sig.Status -ne 'Valid') { Falhar "$nome baixado sem assinatura digital válida ($($sig.Status)): instalação cancelada." }
            Log ("  assinado por: {0}" -f ($sig.SignerCertificate.Subject -replace '^CN="?([^,"]+)"?.*', '$1')) 'ok'
        }
        Log "Instalando $nome (sem janelas, pode demorar)..."
        $c = Rodar $arq $silencioso $pasta
        if ($c -ne 0 -and $c -ne 3010) {
            $motivo = Erro-Conhecido "$c"
            Falhar "o instalador de $nome terminou com o código $c$(if ($motivo) { " ($motivo)" })."
        }
        if ($c -eq 3010) { Log "$nome pede reiniciar o PC no fim (pode continuar agora)." 'warn' }
        Atualizar-Path
    }
    # espaço livre: falha logo no começo, em vez de o Visual Studio ou a compilação falharem no meio
    function Livre-GB([string]$caminho) {
        try { [math]::Round((New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($caminho))).AvailableFreeSpace / 1GB, 1) } catch { -1 }
    }
    function Conferir-Espaco {
        $precisa = @{}
        function Somar([string]$caminho, [double]$gb, [string]$porque) {
            $u = ([IO.Path]::GetPathRoot($caminho)).ToUpper()
            if (-not $precisa[$u]) { $precisa[$u] = @{ GB = 0; Itens = @() } }
            $precisa[$u].GB += $gb; $precisa[$u].Itens += $porque
        }
        $semExe = -not (Test-Path (Caminho-Exe $C.Destino))
        if ($C.Pronto) { Somar $C.Destino 0.5 'darner.exe pronto e código' }
        elseif (-not $C.Exp) {
            if (-not (Msvc)) { Somar ${env:ProgramFiles(x86)} 7 'Visual Studio C++' }
            if ($semExe) { Somar $C.Destino 4 'compilação' } else { Somar $C.Destino 1 'compilação' }
        }
        $sh = Join-Path (Pasta-Dados) 'cache\shaders'
        if ($C.Preload -and -not (Test-Path $sh)) { Somar $env:LOCALAPPDATA 6 'shaders' }
        foreach ($u in $precisa.Keys) {
            $livre = Livre-GB $u
            if ($livre -ge 0 -and $livre -lt $precisa[$u].GB) {
                Falhar ("falta espaço no disco {0} {1} GB livres, a instalação precisa de uns {2} GB ({3}). Libere espaço e tente de novo." -f $u.TrimEnd('\'), $livre, $precisa[$u].GB, ($precisa[$u].Itens -join ', '))
            }
            Log ("Espaço no disco {0} {1} GB livres (precisa de uns {2} GB)" -f $u.TrimEnd('\'), $livre, $precisa[$u].GB) 'ok'
        }
    }
    # códigos de saída conhecidos dos instaladores (Visual Studio e outros)
    function Erro-Conhecido([string]$texto) {
        if ($texto -match '2147942512|0x80070070|-2147024784') { return 'falta espaço no disco' }
        if ($texto -match '\b1602\b') { return 'instalação cancelada' }
        if ($texto -match '\b1618\b') { return 'outra instalação do Windows em andamento: espere terminar' }
        return $null
    }
    $urlGit = {
        $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/git-for-windows/git/releases/latest' -Headers @{ 'User-Agent' = 'AJCorrea-Instalador' } -TimeoutSec 30
        ($rel.assets | Where-Object { $_.name -match '^Git-[\d.]+-64-bit\.exe$' } | Select-Object -First 1).browser_download_url
    }
    $urlRust = { 'https://static.rust-lang.org/rustup/dist/x86_64-pc-windows-msvc/rustup-init.exe' }
    $urlVs = { 'https://aka.ms/vs/17/release/vs_BuildTools.exe' }

    $atual = -1
    try {
        $dest = $C.Destino
        New-Item -ItemType Directory -Force $C.Pasta | Out-Null
        Atualizar-Path

        Conferir-Espaco

        # 1. ferramentas
        $atual = 0
        if ($C.Exp -or $C.Pronto) { Etapa 0 'off'; Log 'darner.exe já compilado: sem Git, Rust ou Visual Studio' 'ok' }
        else {
        Etapa 0 'run'
        if (Tem 'git') { Log "Git: $((git --version) -join ' ')" 'ok' } else { Instalar-Ferramenta 'Git' 'Git.Git' '' $urlGit 'git-instalador.exe' '/VERYSILENT /NORESTART /NOCANCEL /SP- /SUPPRESSMSGBOXES'; if (-not (Tem 'git')) { Falhar 'Git instalado, mas não encontrado. Abra o instalador de novo.' } }
        if (Tem 'rustup') { Log "Rust: $((rustup --version 2>$null) | Select-Object -First 1)" 'ok' } else { Instalar-Ferramenta 'Rust (rustup)' 'Rustlang.Rustup' '' $urlRust 'rustup-init.exe' '-y --profile minimal --default-toolchain stable' 'https://static.rust-lang.org/rustup/dist/x86_64-pc-windows-msvc/rustup-init.exe.sha256'; if (-not (Tem 'rustup')) { Falhar 'Rust instalado, mas não encontrado. Abra o instalador de novo.' } }
        $m = Msvc
        if ($m) { Log "MSVC (C++): $m" 'ok' } else {
            Log 'Visual Studio Build Tools com C++ (cerca de 5 GB, demora)...'
            Instalar-Ferramenta 'VS Build Tools 2022' 'Microsoft.VisualStudio.2022.BuildTools' '--override "--quiet --wait --norestart --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"' $urlVs 'vs_BuildTools.exe' '--quiet --wait --norestart --nocache --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended'
            if (-not (Msvc)) { Falhar 'O compilador C++ não foi encontrado depois da instalação. Reinicie o PC e rode de novo.' }
            Log 'MSVC instalado' 'ok'
        }
        Etapa 0 'ok'
        }
        $S.Progress += $C.Pesos[0]

        # 2. código
        $atual = 1; Etapa 1 'run'
        $marcaPronto = Join-Path $dest 'build-oficial.json'
        $temGit = (Test-Path (Join-Path $dest '.git')) -and (Tem 'git')
        if ($C.Pronto) {
            $P = $C.Pronto
            $tmp = Join-Path $env:TEMP 'Instalador-VIctory-pronto'
            New-Item -ItemType Directory -Force $tmp | Out-Null
            if ($temGit) {
                [void](Migrar-Origem $dest)
                $exe = Caminho-Exe $dest
                # pasta com git (compilada antes): leva o código ao commit do exe pronto e troca só o exe
                $mud = git -C $dest status --porcelain --untracked-files=no
                if ($mud) { Log 'Há arquivos alterados no repositório: o código fica como está.' 'warn' }
                else {
                    Log "Levando o código ao commit do darner.exe pronto ($($P.Nome))..."
                    Rodar 'git' "-C `"$dest`" fetch origin main" | Out-Null
                    if ((Rodar 'git' "-C `"$dest`" merge --ff-only $($P.Commit)") -ne 0 -and (Rodar 'git' "-C `"$dest`" checkout -f -B main $($P.Commit)") -ne 0) { Log 'Não deu para levar o código a esse commit: os scripts podem não bater com o exe.' 'warn' }
                }
                $novo = Join-Path $tmp "victory-$($P.Nome).exe"
                Log ("Baixando o darner.exe pronto {0} ({1:N0} MB)..." -f $P.Nome, ($P.Bytes / 1MB))
                Invoke-WebRequest -Uri $P.ExeUrl -OutFile $novo -UseBasicParsing -TimeoutSec 600
                if ((Get-FileHash $novo -Algorithm SHA256).Hash -ne $P.ExeHash.ToUpper()) { Falhar 'o darner.exe baixado não confere com o SHA-256 publicado.' }
                Log 'SHA-256 do darner.exe conferido' 'ok'
                New-Item -ItemType Directory -Force (Split-Path $exe) | Out-Null
                if (Test-Path $exe) {
                    $velho = "$exe.trocar"
                    if (Test-Path $velho) { Remove-Item $velho -Force }
                    Rename-Item $exe (Split-Path $velho -Leaf)
                    try { Copy-Item $novo $exe -Force } catch { Rename-Item $velho (Split-Path $exe -Leaf); throw }
                    Remove-Item $velho -Force -ErrorAction SilentlyContinue
                } else { Copy-Item $novo $exe -Force }
            } else {
                # sem git: o zip da versão pronta traz o código daquele commit e o exe em target\release
                $zip = Join-Path $tmp "pronto-$($P.Nome).zip"
                Log "Baixando o Darner pronto $($P.Nome) (código + exe)..."
                Invoke-WebRequest -Uri $P.ZipUrl -OutFile $zip -UseBasicParsing -TimeoutSec 900
                if ($P.ZipHash -and (Get-FileHash $zip -Algorithm SHA256).Hash -ne $P.ZipHash.ToUpper()) { Falhar 'o pacote baixado não confere com o SHA-256 publicado.' }
                $ext = Join-Path $tmp "pronto-$($P.Nome)"
                if (Test-Path $ext) { Remove-Item $ext -Recurse -Force }
                Expand-Archive -Path $zip -DestinationPath $ext -Force
                if ((Get-FileHash (Caminho-Exe $ext) -Algorithm SHA256).Hash -ne $P.ExeHash.ToUpper()) { Falhar 'o exe do pacote não confere com o SHA-256 publicado.' }
                Log 'SHA-256 do pacote e do darner.exe conferidos' 'ok'
                New-Item -ItemType Directory -Force $dest | Out-Null
                # por cima: o que é seu (victory-settings.txt, nvidia-sdk, amd-sdk, D3D12, jogar.*) não vem no zip e fica
                Copy-Item -Path (Join-Path $ext '*') -Destination $dest -Recurse -Force
                Remove-Item $ext -Recurse -Force -ErrorAction SilentlyContinue
            }
            [IO.File]::WriteAllText($marcaPronto, $P.Json)
            if (Test-Path (Join-Path $dest 'build-exp.json')) { Remove-Item (Join-Path $dest 'build-exp.json') -Force }
            Log "Versão do código: $($P.Nome) (darner.exe pronto, oficial)" 'ok'
        } elseif ($C.Exp) {
            # a build experimental troca só o victory.exe da instalação oficial: código, arquivos e preload ficam
            if (-not ((Test-Path (Join-Path $dest '.git')) -or (Test-Path $marcaPronto)) -or -not (Test-Path (Caminho-Exe $dest))) {
                Falhar "instale a versão oficial primeiro (aba Instalação): a build experimental usa a mesma pasta, $dest."
            }
            $cab = if ($temGit) { (git -C $dest rev-parse HEAD 2>$null) -join '' } else { try { [string](Get-Content $marcaPronto -Raw | ConvertFrom-Json).commit } catch { '' } }
            if ($cab -and $C.Exp.BaseInteira -and $cab -ne $C.Exp.BaseInteira) {
                Log "O código oficial nesta pasta ($($cab.Substring(0,7))) não é a base da build ($($C.Exp.Base)): os scripts podem não bater com o exe." 'warn'
            } else { Log "Código oficial na base da build ($($C.Exp.Base))" 'ok' }
        } elseif (Test-Path (Join-Path $dest '.git')) {
            $mud = git -C $dest status --porcelain --untracked-files=no
            if (Migrar-Origem $dest) { }
            elseif ($mud) { Log 'Há arquivos alterados no repositório: atualização pulada para não perder nada.' 'warn' }
            else {
                Log 'Atualizando o Darner...'
                Rodar 'git' "-C `"$dest`" pull --ff-only" | Out-Null
            }
        } elseif (Test-Path $marcaPronto) {
            # instalada pelo zip (sem git) e agora vai compilar: a pasta vira um repositório, sem perder o que é seu
            Log 'Transformando a pasta (instalada pronta) num repositório git para compilar...'
            Rodar 'git' "-C `"$dest`" init -q" | Out-Null
            Rodar 'git' "-C `"$dest`" remote add origin $($S.UpGit)" | Out-Null
            if ((Rodar 'git' "-C `"$dest`" fetch --progress origin main") -ne 0) { Falhar 'git fetch falhou.' }
            if ((Rodar 'git' "-C `"$dest`" checkout -f -B main origin/main") -ne 0) { Falhar 'git checkout falhou.' }
            Rodar 'git' "-C `"$dest`" branch --set-upstream-to=origin/main main" | Out-Null
        } else {
            Log "Baixando o Darner (Codeberg) em $dest..."
            if ((Rodar 'git' "clone --progress $($S.UpGit) `"$dest`"") -ne 0) { Falhar 'git clone falhou.' }
        }
        if (-not $C.Pronto) { Log ("Versão do código: " + ((git -C $dest log -1 --format='%h %ad %s' --date=short) -join '')) 'ok' }
        Etapa 1 'ok'; $S.Progress += $C.Pesos[1]

        # 3. NVIDIA e AMD
        $atual = 2; Etapa 2 'run'
        if ($C.Dlss -ne 'off' -or $C.Fg -eq 'dlss') {
            $sl = Join-Path $dest 'nvidia-sdk\Streamline\bin\x64\sl.interposer.dll'
            if (Test-Path $sl) { Log 'NVIDIA Streamline (DLSS) já baixado' 'ok' } else {
                Log 'NVIDIA Streamline, do GitHub oficial NVIDIA-RTX/Streamline (~70 MB)...'
                Rodar 'powershell' "-NoProfile -ExecutionPolicy Bypass -File `"$dest\scripts\get-nvidia-sdks.ps1`"" | Out-Null
                if (Test-Path $sl) { Log 'NVIDIA Streamline baixado' 'ok' } else { Log 'Streamline não baixado: o jogo roda sem DLSS.' 'warn' }
            }
        }
        if ($C.Fg -eq 'fsr') {
            $bin = Join-Path $dest 'amd-sdk\FidelityFX\bin'
            $fsr = Join-Path $dest 'scripts\get-amd-fsr.ps1'
            Log 'AMD FSR 3, do GitHub oficial GPUOpen-LibrariesAndSDKs/FidelityFX-SDK (~30 MB)...'
            if (Test-Path $fsr) { Rodar 'powershell' "-NoProfile -ExecutionPolicy Bypass -File `"$fsr`" -To `"$bin`"" | Out-Null }
            else {
                $base = 'https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX'
                $arqs = [ordered]@{
                    'amd_fidelityfx_loader_dx12.dll'          = 'E2191D3C0828BE45EB8AFFD4E3EC0378F2293ADC345B772A7170EDCF3B021ECB'
                    'amd_fidelityfx_framegeneration_dx12.dll' = 'E6843252F58B0341A0D80F6A20BC0D840643EE95BC48C22CAC08745344577BB6'
                }
                New-Item -ItemType Directory -Force $bin | Out-Null
                foreach ($n in $arqs.Keys) {
                    $alvo = Join-Path $bin $n
                    if ((Test-Path $alvo) -and (Get-FileHash $alvo -Algorithm SHA256).Hash -eq $arqs[$n]) { continue }
                    Invoke-WebRequest -Uri "$base/signedbin/$n" -OutFile "$alvo.part" -UseBasicParsing
                    if ((Get-FileHash "$alvo.part" -Algorithm SHA256).Hash -ne $arqs[$n]) { Remove-Item "$alvo.part" -Force; Falhar "$n não confere com o SHA-256 esperado." }
                    Move-Item "$alvo.part" $alvo -Force
                }
            }
            $dlls = @(Get-ChildItem $bin -Filter 'amd_fidelityfx_*_dx12.dll' -ErrorAction SilentlyContinue)
            if ($dlls.Count -ge 2) {
                $ruim = $dlls | Where-Object { (Get-AuthenticodeSignature $_.FullName).Status -ne 'Valid' }
                if ($ruim) { Falhar "assinatura digital inválida em: $($ruim.Name -join ', ')" }
                Log 'AMD FSR 3: DLLs com assinatura digital da AMD válida' 'ok'
            } else { Log 'DLLs do FSR 3 não encontradas: o frame generation fica desligado.' 'warn' }
        }
        Etapa 2 'ok'; $S.Progress += $C.Pesos[2]

        # 4. compilação
        $atual = 3
        if (-not $C.Pronto) { Etapa 3 'run' }
        $exe = Caminho-Exe $dest
        $marca = Join-Path $dest 'build-exp.json'
        $copiaOficial = $exe -replace '\.exe$', '-oficial.exe'
        if ($C.Pronto) {
            # victory.exe pronto já foi posto na etapa 2
        } elseif ($C.Exp) {
            $E = $C.Exp
            $tmp = Join-Path $env:TEMP 'Instalador-VIctory-exp'
            New-Item -ItemType Directory -Force $tmp | Out-Null
            $novo = Join-Path $tmp "victory-$($E.Nome).exe"
            Log "Baixando o darner.exe da build experimental $($E.Nome) (~11 MB)..."
            Invoke-WebRequest -Uri $E.ExeUrl -OutFile $novo -UseBasicParsing
            if ((Get-FileHash $novo -Algorithm SHA256).Hash -ne $E.ExeHash.ToUpper()) { Falhar 'o darner.exe baixado não confere com o SHA-256 da build.' }
            Log 'SHA-256 do darner.exe conferido' 'ok'
            # guarda o oficial uma vez (enquanto ele está no lugar), para o "Voltar à oficial"
            if (-not (Test-Path $marca)) { Copy-Item $exe $copiaOficial -Force; Log 'darner.exe oficial guardado em target\release\darner-oficial.exe' 'ok' }
            $velho = "$exe.trocar"
            if (Test-Path $velho) { Remove-Item $velho -Force }
            Rename-Item $exe (Split-Path $velho -Leaf)
            try { Copy-Item $novo $exe -Force } catch { Rename-Item $velho (Split-Path $exe -Leaf); throw }
            Remove-Item $velho -Force -ErrorAction SilentlyContinue
            [IO.File]::WriteAllText($marca, $E.Json)
            Log "darner.exe trocado pela build experimental $($E.Nome): compilação pulada" 'ok'
        } else {
            if (Test-Path $marca) {
                # havia uma build experimental: sem o exe, o cargo refaz o oficial
                Remove-Item $exe -Force -ErrorAction SilentlyContinue
                Remove-Item $marca -Force
                Log 'Voltando à versão oficial: o darner.exe experimental será substituído pela compilação.' 'warn'
            }
            if (Test-Path $marcaPronto) { Remove-Item $marcaPronto -Force; Log 'O darner.exe pronto será substituído pelo compilado no PC.' }
            Log "Compilando o $(Split-Path $exe -Leaf) (a primeira vez leva alguns minutos)..."
            $cod = Rodar 'cargo' "build --release --locked -p $(Nome-Projeto $dest)" $dest
            if ($cod -ne 0 -or -not (Test-Path $exe)) { Falhar "a compilação falhou (código $cod). Veja o log acima." }
            Log ("{0} pronto ({1:N1} MB)" -f (Split-Path $exe -Leaf), ((Get-Item $exe).Length / 1MB)) 'ok'
        }
        # Windows 10: o Direct3D 12 do sistema para no Shader Model 6.5 e os shaders traduzidos exigem 6.6.
        # O projeto usa então o runtime mais novo da Microsoft (Agility SDK, D3D12Core.dll) numa pasta D3D12
        # ao lado do victory.exe. No Windows 11 o do sistema já serve.
        if ($C.Build -lt 22000) {
            $d3d = Join-Path $dest 'target\release\D3D12\D3D12Core.dll'
            $script = Join-Path $dest 'scripts\get-d3d12.ps1'
            if (Test-Path $d3d) { Log 'Direct3D 12 da Microsoft (Agility SDK) já está ao lado do darner.exe' 'ok' }
            elseif (Test-Path $script) {
                Log 'Windows 10: baixando o Direct3D 12 da Microsoft (Agility SDK, ~22 MB, nuget.org)...'
                Rodar 'powershell' "-NoProfile -ExecutionPolicy Bypass -File `"$script`"" | Out-Null
                if (Test-Path $d3d) { Log 'Direct3D 12 da Microsoft instalado em target\release\D3D12' 'ok' }
                else { Log 'Não foi possível baixar o Direct3D 12 da Microsoft: no Windows 10 o jogo não abre sem ele.' 'warn' }
            } else { Log 'Esta versão do Darner não tem o scripts\get-d3d12.ps1: atualize o código para rodar no Windows 10.' 'warn' }
        }
        Etapa 3 $(if ($C.Pronto) { 'off' } else { 'ok' }); $S.Progress += $C.Pesos[3]

        # 5. shaders
        $atual = 4
        if ($C.ExeJogo -and $C.Preload) {
            Etapa 4 'run'
            Log 'Preparando os shaders (preload de todos os pipelines). Pode levar 30 min ou mais; se fechar, continua de onde parou.'
            # O VIctory novo prepara só os pipelines da última sessão quando ela deixou a lista
            # (early-pipelines.txt): --all prepara todos. A biblioteca não é reduzida no fim
            # (VICTORY_LIBRARY_KEEP_MB=0), como a opção "Manter todos os pipelines".
            if ([string]$C.Opcoes -match '(?m)^VICTORY_LIBRARY_KEEP_MB=(.*?)\s*$' -and $Matches[1]) { $env:VICTORY_LIBRARY_KEEP_MB = $Matches[1] }
            $cod = Rodar $exe "preload --all `"$($C.Jogo)`"" $dest
            if ($cod -ne 0 -and (($script:saida -join ' ') -match "unexpected argument|unknown (option|argument)|found argument '--all'")) {
                Log 'Este darner.exe não conhece o --all (versão antiga): preload normal.' 'warn'
                $cod = Rodar $exe "preload `"$($C.Jogo)`"" $dest
            }
            # o que a saída do preload diz
            foreach ($l in $script:saida) {
                if ($l -match '(\d+) shaders in the cache, (\d+) do not translate') {
                    $tot = [int]$Matches[1]; $nao = [int]$Matches[2]
                    if ($nao -gt 1000 -or $nao -gt $tot * 0.05) {
                        Log "$nao de $tot shaders não traduzem (o normal é ~240). Confira a versão do jogo e, se o cache de shaders veio de outro PC, apague %LOCALAPPDATA%\darner\cache\shaders e rode de novo." 'warn'
                    }
                }
                if ($l -match '^\s*0 pipelines known') {
                    Log 'Nenhum pipeline conhecido ainda: o preload só prepara o que o jogo já usou. Jogue uma vez (alguns minutos) e depois instale de novo com "Preparar shaders" marcado.' 'warn'
                }
            }
            if ($cod -eq 0) { Log 'Preload concluído' 'ok'; Etapa 4 'ok' } else {
                Log "O preload terminou com código $cod; dá para rodar de novo." 'warn'
                Log 'Se apareceu "Shader Model 6.6": no Windows 10 falta o Direct3D 12 da Microsoft (instale de novo para baixar); no Windows 11, atualize o driver da NVIDIA.' 'warn'
                Etapa 4 'fail'
            }
        } else { Etapa 4 'skip' }
        $S.Progress += $C.Pesos[4]

        # 6. opções e atalho
        $atual = 5; Etapa 5 'run'
        $arqOp = Arq-Opcoes $dest -Gravar
        [IO.File]::WriteAllText($arqOp, (Texto-Para $dest $C.Opcoes))
        Log "Opções do jogo gravadas em $(Split-Path $arqOp -Leaf) (as mesmas do F1)" 'ok'
        if ($C.ExeJogo) {
            Escrever-Jogar $dest $C.ExeJogo
            Log "Atalho criado: $(Join-Path $dest 'jogar.cmd')" 'ok'
        } else { Log 'Sem a pasta do jogo: o atalho jogar.cmd não foi criado.' 'warn' }
        Etapa 5 'ok'
        $S.Progress = 100

        Log ''
        Log 'NVIDIA App > Gráficos > Configurações globais: deixe "Substituição do DLSS - Modo de Super Resolution"' 'warn'
        Log 'em "Usar a configuração do aplicativo 3D" (um override faz o DLSS falhar no Series S).' 'warn'
        if ($C.Serie -eq 20 -or $C.Serie -eq 30) { Log 'Se o jogo oferecer o "MFG Unlocker", a recomendação é responder não e usar o FSR 3.' }
        $S.Ok = $true
    } catch {
        if ($atual -ge 0) { Etapa $atual 'fail' }
        Log ("Erro: " + $_.Exception.Message) 'err'
        $S.Error = $_.Exception.Message
    } finally {
        $S.Done = $true
    }
}

# ============================================================================ iniciar / acompanhar
$S = [hashtable]::Synchronized(@{})
$S.Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
$S.Steps = New-Object 'string[]' 6
$S.Progress = 0
$S.Done = $false
$S.Running = $false
$logArquivo = $null

function Validar {
    $p = $ui.TxtPasta.Text.Trim().Trim('"')
    if (-not $p -or -not [IO.Path]::IsPathRooted($p)) { return 'Escolha a pasta de instalação (caminho completo, ex.: C:\Darner).' }
    $j = $ui.TxtJogo.Text.Trim().Trim('"')
    if ($j) {
        if (-not (Test-Path (Join-Path $j 'game_scarlett_master.exe'))) { return 'Não achei game_scarlett_master.exe nessa pasta do jogo.' }
        $destino = [IO.Path]::GetFullPath((Pasta-Proj $p)).TrimEnd('\') + '\'
        if (([IO.Path]::GetFullPath($j).TrimEnd('\') + '\').StartsWith($destino, [StringComparison]::OrdinalIgnoreCase)) {
            return 'A pasta do jogo não pode ficar dentro da pasta do Darner.'
        }
    }
    return $null
}

function Iniciar-Instalacao($exp) {
    if ($S.Running) { return }
    $erro = Validar
    if ($erro) { $ui.Erro.Text = $erro; $ui.Erro.Visibility = 'Visible'; return }
    $p = $ui.TxtPasta.Text.Trim().Trim('"')
    $j = $ui.TxtJogo.Text.Trim().Trim('"')
    $frames = Valor-Opcao 'VICTORY_MENU_FRAMEGEN'
    $tipoFg = Valor-Opcao 'VICTORY_MENU_FG_TYPE'
    $fg = if ($frames -eq '0') { 'off' } elseif ($tipoFg -eq 'dlss' -or ($tipoFg -eq 'auto' -and $pc.Serie -ge 40)) { 'dlss' } else { 'fsr' }
    $oficial = Pasta-Proj $p
    $destino = $oficial
    if (-not $exp -and (Exp-Instalada)) {
        $r = [Windows.MessageBox]::Show('A build experimental está em uso nesta pasta. Compilar volta para a versão oficial. Continuar?', 'AJCorrea · Instalador', 'YesNo', 'Question')
        if ($r -ne 'Yes') { return }
    }
    $infoExp = $null
    $infoPronto = $null
    if (-not $exp -and $ui.ModoPronto.IsChecked) {
        $o = $script:resOnline
        if (-not $script:aplicou.Online) { $ui.Erro.Text = 'Ainda procurando o darner.exe pronto: espere a linha abaixo de "darner.exe" mostrar a versão.'; $ui.Erro.Visibility = 'Visible'; return }
        if (-not ($o -and $o.Pronto)) { $ui.Erro.Text = 'Nenhum darner.exe pronto encontrado. Confira a internet ou escolha Compilar no PC.'; $ui.Erro.Visibility = 'Visible'; return }
        $infoPronto = $o.Pronto
    }
    if ($exp) {
        $b = $exp.Info
        $infoExp = @{
            Nome = $b.nome; Base = ([string]$b.base).Substring(0, 7); BaseInteira = [string]$b.base; ExeHash = [string]$b.exe_sha256
            ExeUrl = $(if ($exp.Arquivos['darner.exe']) { $exp.Arquivos['darner.exe'] } else { $exp.Arquivos['victory.exe'] }); Json = ($b | ConvertTo-Json -Depth 4)
        }
        if (-not $infoExp.ExeUrl -or $infoExp.ExeHash.Length -ne 64) { $ui.ExpStatus.Text = 'Esta build está sem o darner.exe ou o SHA-256.'; return }
        $ui.AbaInst.IsChecked = $true
    }
    $S.Config = @{
        Pasta = $p; Destino = $destino; Jogo = $j; Exp = $infoExp; Oficial = $oficial; Pronto = $infoPronto
        ExeJogo = $(if ($j) { Join-Path $j 'game_scarlett_master.exe' } else { '' })
        Fg = $fg; Dlss = (Valor-Opcao 'VICTORY_MENU_DLSS')
        Opcoes = (Texto-Opcoes (Arq-Opcoes $destino))
        Preload = [bool]$ui.Preload.IsChecked; Serie = $pc.Serie; Build = $pc.BuildReal; Pesos = $pesos; SemWinget = (-not $pc.Winget)
    }
    $S.Done = $false; $S.Ok = $false; $S.Error = $null; $S.Progress = 0; $S.Running = $true
    for ($i = 0; $i -lt 6; $i++) { $S.Steps[$i] = ''; Mostrar-Etapa $i '' }
    if ($infoPronto) { $S.Steps[0] = 'off'; $S.Steps[3] = 'off' } elseif ($infoExp) { $S.Steps[0] = 'off' }
    for ($i = 0; $i -lt 6; $i++) { Mostrar-Etapa $i ([string]$S.Steps[$i]) }
    $ui.Log.Clear()
    foreach ($n in 'Pastas', 'BtnInstalar', 'BtnJogar', 'BtnAbrir', 'Opcoes', 'BtnSalvar', 'BtnPadrao', 'BtnAtuInst', 'ListaExp', 'BtnExpAtualizar', 'BtnExpVoltar') { $ui[$n].IsEnabled = $false }
    $ui.BtnInstalar.Content = 'Instalando...'
    $ui.Status.Text = 'Instalando. Pode deixar a janela aberta e fazer outra coisa.'
    New-Item -ItemType Directory -Force $p | Out-Null
    $script:logArquivo = Join-Path $p ('instalar-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date))
    $rs = [runspacefactory]::CreateRunspace(); $rs.Open()
    $script:job = [powershell]::Create()
    $script:job.Runspace = $rs
    $S.FnJogar = ${function:Escrever-Jogar}.ToString()   # o worker roda em outro runspace
    $S.Comum = $ComumTxt; $S.UpGit = $UpstreamGit
    [void]$script:job.AddScript($worker.ToString()).AddArgument($S)
    [void]$script:job.BeginInvoke()
    $timer.Start()
}
$ui.BtnInstalar.Add_Click({ Iniciar-Instalacao $null })

$cores = @{ ok = '#57C891'; warn = '#F2A93B'; err = '#EF6B61' }
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(150)
$timer.Add_Tick({
    $item = $null
    $linhas = New-Object System.Text.StringBuilder
    while ($S.Queue.TryDequeue([ref]$item)) {
        $prefixo = switch ($item[0]) { 'ok' { '✓ ' } 'warn' { '! ' } 'err' { '✗ ' } 'out' { '' } default { '· ' } }
        [void]$linhas.AppendLine($prefixo + $item[1])
        if ($item[0] -ne 'out' -and $item[1]) { $ui.Status.Text = $item[1].Trim() }
    }
    if ($linhas.Length -gt 0) {
        $txt = $linhas.ToString()
        $ui.Log.AppendText($txt)
        if ($ui.Log.Text.Length -gt 300000) { $ui.Log.Text = $ui.Log.Text.Substring($ui.Log.Text.Length - 200000) }
        $ui.Log.ScrollToEnd()
        if ($script:logArquivo) { Add-Content -Path $script:logArquivo -Value $txt.TrimEnd() -Encoding UTF8 }
    }
    for ($i = 0; $i -lt 6; $i++) { Mostrar-Etapa $i ([string]$S.Steps[$i]) }
    $ui.Barra.Value = [math]::Min(100, $S.Progress)
    if ($S.Done) {
        $timer.Stop()
        $S.Running = $false
        foreach ($n in 'Pastas', 'BtnInstalar', 'Opcoes', 'BtnSalvar', 'BtnPadrao', 'BtnAtuInst', 'ListaExp', 'BtnExpAtualizar', 'BtnExpVoltar') { $ui[$n].IsEnabled = $true }
        if ($X.Done -and $X.Ok) { Mostrar-Exp }
        $ui.BtnAbrir.IsEnabled = $true
        Varrer-Pasta
        if ($S.Ok) {
            $ui.BtnInstalar.Content = 'Instalar de novo'
            $ui.Status.Text = 'Pronto.' + $(if ($S.Config.ExeJogo) { ' Clique em Jogar.' } else { '' })
            $ui.Status.Foreground = Pincel '#57C891'
            $ui.BtnJogar.IsEnabled = [bool]$S.Config.ExeJogo
        } else {
            $ui.BtnInstalar.Content = 'Tentar de novo'
            $ui.Status.Text = "Falhou: $($S.Error)"
            $ui.Status.Foreground = Pincel '#EF6B61'
        }
    }
})

# ---------------------------------------------------------------------------- aba Builds experimentais
# Pré-releases victory-exp-<commit> do ajcorrea/Victory-NVIDIA: victory.exe já compilado pelo GitHub Actions
# a partir da branch victory-exp (oficial + PRs). Instala em <pasta>\VIctory-NVIDIA-exp, sem Rust nem VS.
$listaExp = {
    param($X)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $cab = @{ 'User-Agent' = 'AJCorrea-Instalador'; 'Accept' = 'application/vnd.github+json' }
        $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/ajcorrea/Victory-NVIDIA/releases?per_page=30' -Headers $cab -TimeoutSec 15
        $itens = @()
        foreach ($r in @($rel)) {
            if ($r.draft -or $r.tag_name -notlike $X.Prefixo) { continue }
            $arqs = @{}
            foreach ($a in @($r.assets)) { $arqs[$a.name] = $a.browser_download_url }
            if (-not $arqs['build.json']) { continue }
            try {
                # o GitHub entrega o asset como octet-stream: lê como texto e converte
                $w = Invoke-WebRequest -Uri $arqs['build.json'] -Headers @{ 'User-Agent' = 'AJCorrea-Instalador' } -TimeoutSec 15 -UseBasicParsing
                $txt = if ($w.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($w.Content) } else { [string]$w.Content }
                $b = $txt.TrimStart([char]0xFEFF) | ConvertFrom-Json
            } catch { continue }
            $itens += @{ Info = $b; Arquivos = $arqs; Pagina = $r.html_url; Data = ([datetime]$r.published_at).ToLocalTime() }
        }
        # a API do GitHub ordena pela data da tag: aqui, pela de publicação, a mais nova primeiro
        $X.Itens = @($itens | Sort-Object { $_.Data } -Descending | Select-Object -First 5); $X.Ok = $true
    } catch { $X.Ok = $false; $X.Erro = $_.Exception.Message }
    $X.Done = $true
}
$X = [hashtable]::Synchronized(@{ Done = $false })
function Destino-Exp { Destino-Atual }
function Exp-Instalada {
    $m = Join-Path (Destino-Exp) 'build-exp.json'
    if (Test-Path -LiteralPath $m) { try { return (Get-Content -LiteralPath $m -Raw | ConvertFrom-Json) } catch {} }
    return $null
}
function Carregar-Exp {
    $ui.ExpStatus.Text = 'Procurando builds no GitHub...'
    $ui.ListaExp.Children.Clear()
    $X.Clear(); $X.Done = $false
    $X.Prefixo = if (Eh-Darner (Destino-Atual)) { 'darner-exp-*' } else { 'victory-exp-*' }
    $rs4 = [runspacefactory]::CreateRunspace(); $rs4.Open()
    $j4 = [powershell]::Create(); $j4.Runspace = $rs4
    [void]$j4.AddScript($listaExp.ToString()).AddArgument($X)
    [void]$j4.BeginInvoke()
    $timerExp.Start()
}
function Texto-Exp([string]$t, [string]$cor = '#E9EEF5', [int]$tam = 12, [string]$fonte = $null) {
    $tb = New-Object Windows.Controls.TextBlock
    $tb.Text = $t; $tb.FontSize = $tam; $tb.Foreground = Pincel $cor; $tb.TextWrapping = 'Wrap'; $tb.VerticalAlignment = 'Center'
    if ($fonte) { $tb.FontFamily = $fonte }
    $tb
}
function Mostrar-Exp {
    $ui.ListaExp.Children.Clear()
    $inst = Exp-Instalada
    if (-not $X.Ok) { $ui.ExpStatus.Text = "Não foi possível ler as builds no GitHub: $($X.Erro)"; return }
    if (-not $X.Itens -or $X.Itens.Count -eq 0) { $ui.ExpStatus.Text = 'Nenhuma build experimental publicada ainda.'; return }
    $ui.ExpStatus.Text = if ($inst) { "Em uso: $($inst.nome). Oficial guardado." } else { 'Troca só o darner.exe; o oficial fica guardado.' }
    $ui.BtnExpVoltar.Visibility = $(if ($inst) { 'Visible' } else { 'Collapsed' })
    $primeira = $true
    foreach ($it in $X.Itens) {
        $b = $it.Info
        $eInst = $inst -and $inst.commit -eq $b.commit
        $card = New-Object Windows.Controls.Border
        $card.CornerRadius = 8; $card.BorderThickness = 1; $card.Padding = '10,8'; $card.Margin = '0,0,0,8'
        $card.BorderBrush = Pincel $(if ($eInst -or ($primeira -and -not $inst)) { '#F2A93B' } else { '#2F3B4D' })
        $sp = New-Object Windows.Controls.StackPanel
        # linha 1: commit, data, base, selo
        $g1 = New-Object Windows.Controls.DockPanel
        $selo = $null
        if ($eInst) { $selo = @('instalada', '#123524', '#57C891') } elseif ($primeira) { $selo = @('mais nova', '#3A2C10', '#F2A93B') }
        if ($selo) {
            $seloB = New-Object Windows.Controls.Border
            $seloB.CornerRadius = 5; $seloB.Padding = '7,1'; $seloB.Background = Pincel $selo[1]
            $seloB.Child = Texto-Exp $selo[0] $selo[2] 11
            [Windows.Controls.DockPanel]::SetDock($seloB, 'Right'); [void]$g1.Children.Add($seloB)
        }
        $l1 = New-Object Windows.Controls.StackPanel; $l1.Orientation = 'Horizontal'
        [void]$l1.Children.Add((Texto-Exp $b.nome '#E9EEF5' 14 'Cascadia Mono, Consolas'))
        $t = Texto-Exp ('  {0:dd/MM/yyyy} · base oficial {1}' -f $it.Data, ([string]$b.base).Substring(0, 7)) '#93A1B5' 11
        [void]$l1.Children.Add($t)
        [void]$g1.Children.Add($l1)
        [void]$sp.Children.Add($g1)
        # linha 2 e 3: PRs e teste
        $prs = (@($b.prs) | ForEach-Object { "#$_" }) -join ' · '
        $l2 = Texto-Exp "PRs  $prs" '#C9D3E0' 12; $l2.Margin = '0,5,0,0'; [void]$sp.Children.Add($l2)
        $teste = if ($b.testada) { $b.testada } else { 'ainda não' }
        $l3 = Texto-Exp "Testada  $teste" '#C9D3E0' 12; $l3.Margin = '0,2,0,0'; [void]$sp.Children.Add($l3)
        if ($b.observacao) { $l4 = Texto-Exp $b.observacao '#6E7D92' 11; $l4.Margin = '0,2,0,0'; [void]$sp.Children.Add($l4) }
        # botões
        $g2 = New-Object Windows.Controls.DockPanel; $g2.Margin = '0,8,0,0'
        $bt = New-Object Windows.Controls.StackPanel; $bt.Orientation = 'Horizontal'
        [Windows.Controls.DockPanel]::SetDock($bt, 'Right')
        $ver = New-Object Windows.Controls.Button
        $ver.Content = 'Ver PRs'; $ver.Style = $win.FindResource('Botao'); $ver.Padding = '10,4'; $ver.FontSize = 12; $ver.Margin = '0,0,6,0'
        $ver.Tag = $it.Pagina; $ver.Add_Click({ param($o) Start-Process $o.Tag })
        [void]$bt.Children.Add($ver)
        $ins = New-Object Windows.Controls.Button
        $ins.Content = $(if ($eInst) { 'Reinstalar' } else { 'Instalar esta build' })
        $ins.Style = $win.FindResource($(if ($eInst) { 'Botao' } else { 'Primario' })); $ins.Padding = '12,4'; $ins.FontSize = 12
        $ins.Tag = $it; $ins.IsEnabled = -not $S.Running
        $ins.Add_Click({ param($o) Iniciar-Instalacao $o.Tag })
        [void]$bt.Children.Add($ins)
        [void]$g2.Children.Add($bt)
        $h = ([string]$b.exe_sha256)
        if ($h.Length -ge 8) { [void]$g2.Children.Add((Texto-Exp ('SHA-256 {0}…{1}' -f $h.Substring(0, 4), $h.Substring($h.Length - 4)) '#6E7D92' 11 'Cascadia Mono, Consolas')) }
        [void]$sp.Children.Add($g2)
        $card.Child = $sp
        [void]$ui.ListaExp.Children.Add($card)
        $primeira = $false
    }
}
$timerExp = New-Object Windows.Threading.DispatcherTimer
$timerExp.Interval = [TimeSpan]::FromMilliseconds(300)
$timerExp.Add_Tick({ if ($X.Done) { $timerExp.Stop(); Mostrar-Exp } })
$ui.BtnExpAtualizar.Add_Click({ Carregar-Exp })
$ui.BtnExpVoltar.Add_Click({
    if ($S.Running) { return }
    $d = Destino-Atual
    $exe = Caminho-Exe $d
    $copia = $exe -replace '\.exe$', '-oficial.exe'
    if (-not (Test-Path -LiteralPath $copia)) { $ui.ExpStatus.Text = 'Não achei a cópia do exe oficial: use Atualizar e compilar na aba Instalação.'; return }
    try {
        Copy-Item -LiteralPath $copia -Destination $exe -Force
        Remove-Item -LiteralPath (Join-Path $d 'build-exp.json') -Force
        $ui.Status.Text = 'Versão oficial de volta.'; $ui.Status.Foreground = Pincel '#57C891'
        Mostrar-Exp; Varrer-Pasta
    } catch { $ui.ExpStatus.Text = "Não deu para voltar: $($_.Exception.Message) (o jogo está aberto?)" }
})

# ---------------------------------------------------------------------------- verificar arquivos do jogo (integridade)
# Referência: instalador/integridade.json do repositório (SHA-256 de um dump que funciona), por versão do jogo.
# Básica = "basico"; completa = "basico" + "demais". Só lê os arquivos.
$UrlIntegridade = 'https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/integridade.json'
function Escrever-Log([string]$t, [string]$tipo = 'info') {
    $prefixo = switch ($tipo) { 'ok' { '✓ ' } 'warn' { '! ' } 'fail' { '✗ ' } 'out' { '  ' } default { '· ' } }
    $ui.Log.AppendText($prefixo + $t + "`r`n"); $ui.Log.ScrollToEnd()
}
$V = [hashtable]::Synchronized(@{ Done = $true; Cancelar = $false; Fila = [Collections.Queue]::Synchronized((New-Object Collections.Queue)) })
$verifica = {
    param($V, [string]$raiz, $itens, [string]$modo)
    function Diz([string]$t, [string]$tipo = 'info') { $V.Fila.Enqueue(@($t, $tipo)) }
    try {
        $ini = Get-Date
        $total = 0; foreach ($i in $itens) { $total += [int64]$i.bytes }
        # 1) tamanhos de todos, na hora
        $paraHash = New-Object Collections.Generic.List[object]
        $faltam = 0; $tamanho = 0
        foreach ($i in $itens) {
            $p = Join-Path $raiz $i.nome
            if (-not [IO.File]::Exists($p)) { Diz "FALTA      $($i.nome)" 'fail'; $faltam++; continue }
            $len = (New-Object IO.FileInfo $p).Length
            if ($len -ne [int64]$i.bytes) { Diz ("TAMANHO    {0}  (tem {1:N0}, esperado {2:N0} bytes)" -f $i.nome, $len, [int64]$i.bytes) 'fail'; $tamanho++; continue }
            $paraHash.Add($i)
        }
        Diz ("Tamanhos conferidos: {0} de {1} arquivos batem; calculando o SHA-256 deles..." -f $paraHash.Count, $itens.Count)
        # 2) SHA-256 (CNG: usa as instruções SHA da CPU), com progresso e cancelamento dentro do arquivo
        $alvo = 0; foreach ($i in $paraHash) { $alvo += [int64]$i.bytes }
        $lido = 0; $ok = 0; $diferente = 0
        $buf = New-Object byte[] (4MB)
        foreach ($i in $paraHash) {
            if ($V.Cancelar) { break }
            $V.Arquivo = $i.nome
            try { $sha = New-Object Security.Cryptography.SHA256Cng } catch { $sha = [Security.Cryptography.SHA256]::Create() }
            $fs = New-Object IO.FileStream((Join-Path $raiz $i.nome), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read, 1MB, [IO.FileOptions]::SequentialScan)
            try {
                while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) {
                    [void]$sha.TransformBlock($buf, 0, $n, $null, 0)
                    $lido += $n
                    $V.Pct = if ($alvo) { 100.0 * $lido / $alvo } else { 100 }
                    $seg = ((Get-Date) - $ini).TotalSeconds
                    $V.Vel = if ($seg -gt 0.5) { $lido / 1MB / $seg } else { 0 }
                    if ($V.Cancelar) { break }
                }
                if ($V.Cancelar) { break }
                [void]$sha.TransformFinalBlock($buf, 0, 0)
                $h = ([BitConverter]::ToString($sha.Hash)).Replace('-', '')
            } finally { $fs.Dispose(); $sha.Dispose() }
            if ($h -eq ([string]$i.sha256).ToUpper()) { $ok++; Diz "OK         $($i.nome)" 'out' }
            else { $diferente++; Diz "DIFERENTE  $($i.nome)  (o conteúdo não bate com a referência)" 'fail' }
        }
        $min = ((Get-Date) - $ini).TotalMinutes
        $V.Resumo = '{0}: {1} ok, {2} faltando, {3} com tamanho diferente, {4} com conteúdo diferente ({5:N1} min)' -f $modo, $ok, $faltam, $tamanho, $diferente, $min
        $V.Problemas = $faltam + $tamanho + $diferente
        if ($V.Cancelar) { Diz "Verificação cancelada. $($V.Resumo)" 'warn' }
        elseif ($V.Problemas) {
            Diz $V.Resumo 'fail'
            Diz 'Há arquivos diferentes do dump de referência: baixe ou copie de novo os que aparecem acima.' 'warn'
        } else { Diz $V.Resumo 'ok'; Diz 'Os arquivos batem com o dump de referência.' 'ok' }
    } catch { Diz "Não deu para verificar: $($_.Exception.Message)" 'fail' }
    $V.Done = $true
}
function Versao-Jogo([string]$raiz) {
    $m = Join-Path $raiz 'appxmanifest.xml'
    if (-not (Test-Path -LiteralPath $m)) { return $null }
    try { ([xml](Get-Content -LiteralPath $m -Raw)).Package.Identity.Version } catch { $null }
}
# janela de escolha: básica ou completa
function Escolher-Verificacao([string]$ver, $ref) {
    $nb = @($ref.basico.PSObject.Properties).Count
    $gb = [double]$ref.resumo.bytes / 1GB
    [xml]$x = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Verificar arquivos do jogo" SizeToContent="WidthAndHeight" ResizeMode="NoResize" WindowStartupLocation="CenterOwner"
        Background="#222C3B" Foreground="#E9EEF5" FontFamily="Segoe UI" FontSize="12">
  <StackPanel Margin="18,16" Width="380">
    <TextBlock Text="Verificar arquivos do jogo" FontSize="15" FontWeight="SemiBold"/>
    <TextBlock Text="Versão $ver · referência de $($script:refIntegridade.atualizado)" Foreground="#93A1B5" Margin="0,2,0,12"/>
    <RadioButton x:Name="OpBasica" GroupName="m" IsChecked="True" Foreground="#E9EEF5" Margin="0,0,0,8">
      <StackPanel>
        <TextBlock><Run Text="Básica" FontWeight="SemiBold"/><Run Text=" · $nb arquivos principais, cerca de 1 min"/></TextBlock>
        <TextBlock Text="Exe, shaders e pacotes pequenos. Pega a maioria dos problemas." Foreground="#93A1B5" FontSize="11"/>
      </StackPanel>
    </RadioButton>
    <RadioButton x:Name="OpCompleta" GroupName="m" Foreground="#E9EEF5">
      <StackPanel>
        <TextBlock><Run Text="Completa" FontWeight="SemiBold"/><Run Text=" · $($ref.resumo.arquivos) arquivos, $('{0:N0}' -f $gb) GB"/></TextBlock>
        <TextBlock Text="Pode demorar de alguns minutos (SSD) a mais de 1 hora (HD)." Foreground="#F2A93B" FontSize="11"/>
      </StackPanel>
    </RadioButton>
    <TextBlock Text="Só lê os arquivos. O tamanho de todos é conferido primeiro, na hora." Foreground="#6E7D92" FontSize="11" Margin="0,10,0,12"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
      <Button x:Name="Cancela" Content="Cancelar" Padding="12,4" Margin="0,0,6,0" IsCancel="True"/>
      <Button x:Name="Ok" Content="Verificar" Padding="14,4" IsDefault="True" Background="#F2A93B" Foreground="#2A1A00" BorderThickness="0"/>
    </StackPanel>
  </StackPanel>
</Window>
"@
    $w = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x))
    $w.Owner = $win
    $w.FindName('Ok').Add_Click({ $w.DialogResult = $true })
    if (-not $w.ShowDialog()) { return $null }
    if ($w.FindName('OpCompleta').IsChecked) { 'completa' } else { 'basica' }
}
$timerVer = New-Object Windows.Threading.DispatcherTimer
$timerVer.Interval = [TimeSpan]::FromMilliseconds(250)
$timerVer.Add_Tick({
    while ($V.Fila.Count -gt 0) { $l = $V.Fila.Dequeue(); Escrever-Log $l[0] $l[1] }
    $ui.Barra.Value = [math]::Min(100, [double]$V.Pct)
    if ($V.Arquivo) { $ui.Status.Text = ('Verificando {0} ({1:N0} MB/s)...' -f $V.Arquivo, [double]$V.Vel); $ui.Status.Foreground = Pincel '#93A1B5' }
    if ($V.Done) {
        $timerVer.Stop()
        $S.Running = $false
        foreach ($n in 'TxtPasta', 'BtnPasta', 'TxtJogo', 'BtnJogo', 'Preload', 'BtnInstalar', 'Opcoes', 'BtnSalvar', 'BtnPadrao', 'BtnAtuInst', 'ListaExp', 'BtnExpAtualizar', 'BtnExpVoltar', 'BtnJogar', 'BtnAbrir') { $ui[$n].IsEnabled = $true }
        $ui.BtnVerificar.Content = 'Verificar arquivos'
        $ui.Status.Text = if ($V.Resumo) { $V.Resumo } else { 'Verificação terminada.' }
        $ui.Status.Foreground = Pincel $(if ($V.Problemas) { '#EF6B61' } else { '#57C891' })
        $ui.BtnVerificar.ToolTip = "Última verificação: $($ui.Status.Text)"
        Varrer-Pasta
    }
})
$ui.BtnVerificar.Add_Click({
    if (-not $V.Done) { $V.Cancelar = $true; $ui.BtnVerificar.Content = 'Cancelando...'; return }
    if ($S.Running) { return }
    $raiz = $ui.TxtJogo.Text.Trim().Trim('"').TrimEnd('\')
    if (-not $raiz -or -not (Test-Path -LiteralPath (Join-Path $raiz 'game_scarlett_master.exe'))) {
        $ui.Status.Text = 'Escolha antes a pasta do jogo (com o game_scarlett_master.exe).'; $ui.Status.Foreground = Pincel '#EF6B61'; return
    }
    $ver = Versao-Jogo $raiz
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $local = Join-Path $AppDir 'integridade.json'   # uma referência ao lado do instalador tem prioridade (teste, sem internet)
        if (Test-Path -LiteralPath $local) { $txt = [IO.File]::ReadAllText($local) }
        else {
            $w = Invoke-WebRequest -Uri "$UrlIntegridade`?t=$([DateTime]::UtcNow.Ticks)" -UseBasicParsing -TimeoutSec 15
            $txt = if ($w.Content -is [byte[]]) { [Text.Encoding]::UTF8.GetString($w.Content) } else { [string]$w.Content }
        }
        $script:refIntegridade = $txt.TrimStart([char]0xFEFF) | ConvertFrom-Json
    } catch { $ui.Status.Text = "Não deu para baixar a referência: $($_.Exception.Message)"; $ui.Status.Foreground = Pincel '#EF6B61'; return }
    $ref = if ($ver) { $script:refIntegridade.versoes.$ver } else { $null }
    if (-not $ref) {
        $tem = (@($script:refIntegridade.versoes.PSObject.Properties) | ForEach-Object Name) -join ', '
        [void][Windows.MessageBox]::Show("Ainda não há referência para a versão $(if ($ver) { $ver } else { 'deste jogo' }).`nVersões com referência: $tem.", 'AJCorrea · Instalador', 'OK', 'Information')
        return
    }
    $modo = Escolher-Verificacao $ver $ref
    if (-not $modo) { return }
    $itens = New-Object Collections.Generic.List[object]
    $listas = if ($modo -eq 'completa') { @($ref.basico, $ref.demais) } else { @($ref.basico) }
    foreach ($lista in $listas) { foreach ($p in $lista.PSObject.Properties) { $itens.Add([pscustomobject]@{ nome = $p.Name; bytes = [int64]$p.Value.bytes; sha256 = $p.Value.sha256 }) } }
    $rotulo = if ($modo -eq 'completa') { 'Verificação completa' } else { 'Verificação básica' }
    Escrever-Log "$rotulo dos arquivos do jogo (versão $ver, $($itens.Count) arquivos) em $raiz" 'info'
    $S.Running = $true
    foreach ($n in 'TxtPasta', 'BtnPasta', 'TxtJogo', 'BtnJogo', 'Preload', 'BtnInstalar', 'Opcoes', 'BtnSalvar', 'BtnPadrao', 'BtnAtuInst', 'ListaExp', 'BtnExpAtualizar', 'BtnExpVoltar', 'BtnJogar', 'BtnAbrir') { $ui[$n].IsEnabled = $false }
    $ui.BtnVerificar.Content = 'Cancelar verificação'
    $ui.Barra.Value = 0
    $V.Done = $false; $V.Cancelar = $false; $V.Pct = 0; $V.Vel = 0; $V.Arquivo = $null; $V.Resumo = $null; $V.Problemas = 0; $V.Fila.Clear()
    $rs5 = [runspacefactory]::CreateRunspace(); $rs5.Open()
    $j5 = [powershell]::Create(); $j5.Runspace = $rs5
    [void]$j5.AddScript($verifica.ToString()).AddArgument($V).AddArgument($raiz).AddArgument($itens.ToArray()).AddArgument($rotulo)
    [void]$j5.BeginInvoke()
    $timerVer.Start()
})

# ---------------------------------------------------------------------------- logs do jogo (VIctory)
$PastaLogsJogo = Join-Path (Pasta-Dados) 'logs'
function Ultimo-LogJogo {
    if (-not (Test-Path -LiteralPath $PastaLogsJogo)) { return $null }
    Get-ChildItem -LiteralPath $PastaLogsJogo -Filter '*-nvidia-*.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
}
# resumo de um log do VIctory: duração, tempo de quadro, travadas, memória, avisos e erros
function Resumo-LogJogo($arq) {
    $esc = [char]27
    $ini = $null; $fim = $null; $cabecalho = $null
    $med = New-Object Collections.Generic.List[double]
    $quadros = 0; $acima100 = 0; $pressao = 0; $semEspaco = 0
    $avisos = @{}; $erros = @{}
    foreach ($l in [IO.File]::ReadLines($arq.FullName)) {
        if ($l.IndexOf($esc) -ge 0) { $l = $l -replace '\x1b\[[0-9;]*m', '' }
        if (-not $cabecalho -and $l.StartsWith('# console=')) { $cabecalho = $l.Substring(0, [math]::Min(220, $l.Length)) }
        if ($l.Length -gt 27 -and $l[4] -eq '-' -and $l[10] -eq 'T') {
            $ts = $l.Substring(0, 19); if (-not $ini) { $ini = $ts }; $fim = $ts
        }
        if ($l -match 'frame times: (\d+) frames, median ([\d.]+) ms.*; (\d+) over 50 ms, (\d+) over 100') {
            $m = [double]::Parse($Matches[2], [Globalization.CultureInfo]::InvariantCulture)
            if ($m -gt 10) { $med.Add($m); $quadros += [int]$Matches[1]; $acima100 += [int]$Matches[4] }
        } elseif ($l -match '\s(WARN|ERROR)\s+(\S+?):?\s+(.*)$') {
            $chave = ($Matches[2] + ': ' + ($Matches[3] -replace '\d+', 'N')); $chave = $chave.Substring(0, [math]::Min(130, $chave.Length))
            $alvo = if ($Matches[1] -eq 'ERROR') { $erros } else { $avisos }
            $alvo[$chave] = 1 + [int]$alvo[$chave]
            if ($l -match 'host memory pressure') { $pressao++ }
            if ($l -match 'no room for more') { $semEspaco++ }
        }
    }
    $s = New-Object Collections.Generic.List[string]
    $s.Add("Log do jogo: $($arq.Name)  ($([math]::Round($arq.Length / 1MB, 1)) MB)")
    if ($ini) { $s.Add("Sessão: $ini -> $fim (UTC)") }
    if ($cabecalho) { $s.Add($cabecalho) }
    if ($med.Count) {
        $o = $med.ToArray(); [Array]::Sort($o)
        $s.Add(('Tempo de quadro: mediana {0:N1} ms (p25 {1:N1}, p75 {2:N1}), {3} quadros, {4:N2}% acima de 100 ms' -f $o[[int]($o.Length / 2)], $o[[int]($o.Length / 4)], $o[[int](3 * $o.Length / 4)], $quadros, (100.0 * $acima100 / [math]::Max(1, $quadros))))
    }
    if ($pressao) { $s.Add("Memória do PC apertada (host memory pressure): $pressao vez(es)") }
    if ($semEspaco) { $s.Add("VRAM cheia (texturas esperando): $semEspaco vez(es)") }
    foreach ($par in @(@('Erros', $erros), @('Avisos', $avisos))) {
        $h = $par[1]
        if ($h.Count) {
            $s.Add("$($par[0]) ($(($h.Values | Measure-Object -Sum).Sum)):")
            $h.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 8 | ForEach-Object { $s.Add(('  {0,5}  {1}' -f $_.Value, $_.Key)) }
        }
    }
    $s -join "`r`n"
}
$ui.BtnLogsJogo.Add_Click({
    if (Test-Path -LiteralPath $PastaLogsJogo) { Start-Process explorer.exe $PastaLogsJogo }
    else { $ui.Status.Text = 'O jogo ainda não gravou nenhum log.'; $ui.Status.Foreground = Pincel '#93A1B5' }
})
function Atualizar-DicaLogs {
    $u = Ultimo-LogJogo
    $ui.BtnLogsJogo.ToolTip = if ($u) { "Último: $($u.Name) ($($u.LastWriteTime.ToString('dd/MM HH:mm')), $([math]::Round($u.Length / 1MB, 1)) MB)" } else { 'O jogo ainda não gravou nenhum log.' }
}

# salva o log da tela, com um cabeçalho do PC e da versão e o resumo do último log do jogo
$ui.BtnSalvarLog.Add_Click({
    $ultimo = Ultimo-LogJogo
    if (-not $ui.Log.Text.Trim() -and -not $ultimo) { $ui.Status.Text = 'Não há log para salvar ainda.'; $ui.Status.Foreground = Pincel '#93A1B5'; return }
    $d = New-Object Microsoft.Win32.SaveFileDialog
    $d.Title = 'Salvar o log'
    $d.Filter = 'Log (*.log)|*.log|Texto (*.txt)|*.txt'
    $d.FileName = 'instalador-victory-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date)
    $pIni = $ui.TxtPasta.Text.Trim().Trim('"')
    if ($pIni -and (Test-Path -LiteralPath $pIni)) { $d.InitialDirectory = $pIni }
    if (-not $d.ShowDialog($win)) { return }
    $cab = @(
        "Instalador Darner v$AppVersao ($AppBuild, $Modo) - $(Get-Date -Format 'dd/MM/yyyy HH:mm')",
        "PC: $($pc.Gpu) $($pc.VramGB) GB | $($pc.Cpu) | $($pc.RamGB) GB | $($pc.Windows)",
        "Pasta: $($ui.TxtPasta.Text) | Jogo: $($ui.TxtJogo.Text)",
        ('-' * 80), ''
    ) -join "`r`n"
    if ($ultimo) {
        $ui.Status.Text = 'Lendo o log do jogo...'; $ui.Status.Foreground = Pincel '#93A1B5'
        $win.Dispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background)
        try { $cab += (Resumo-LogJogo $ultimo) + "`r`n" + ('-' * 80) + "`r`n`r`n" } catch { $cab += "Log do jogo: não deu para ler $($ultimo.Name) ($($_.Exception.Message))`r`n`r`n" }
    }
    try {
        [IO.File]::WriteAllText($d.FileName, $cab + ($ui.Log.Text -replace "(?<!`r)`n", "`r`n"), (New-Object Text.UTF8Encoding $true))
        $ui.Status.Text = "Log salvo em $($d.FileName)"; $ui.Status.Foreground = Pincel '#57C891'
    } catch {
        $ui.Status.Text = "Não deu para salvar o log: $($_.Exception.Message)"; $ui.Status.Foreground = Pincel '#EF6B61'
    }
})

$ui.BtnAbrir.Add_Click({
    $d = if ($S.Config -and $S.Config.Destino) { $S.Config.Destino } else { Destino-Atual }
    if (Test-Path -LiteralPath $d) { Start-Process explorer.exe $d } else { Start-Process explorer.exe (Split-Path $d) }
})
$ui.BtnJogar.Add_Click({
    $d = if ($S.Config -and $S.Config.Destino) { $S.Config.Destino } else { Destino-Atual }
    $cmd = Join-Path $d 'jogar.cmd'
    [void](Reparar-Jogar $d)
    try { [void](Alinhar-Padroes $d) } catch {}
    if (Test-Path -LiteralPath $cmd) {
        Start-Process $cmd -WorkingDirectory $d
        $ui.Status.Text = 'Jogo iniciado. O log fica em %LOCALAPPDATA%\darner\logs.'; $ui.Status.Foreground = Pincel '#93A1B5'
    } else { $ui.Status.Text = 'Não achei o jogar.cmd: clique em Instalar.'; $ui.Status.Foreground = Pincel '#EF6B61' }
})

# ---------------------------------------------------------------------------- atualização do próprio instalador
$modoTxt = @{ exe = 'exe'; ps1 = 'script (.ps1)'; irm = 'remoto (irm)' }[$Modo]
# 13 dá azar: na tela aparece 12+1 (a versão de verdade não muda)
function Versao-Tela([string]$v) { $v -replace '(^|\.)13$', '${1}12+1' }
$ui.InstVer.Text = 'Instalador v{0} · {1}' -f (Versao-Tela $AppVersao), $(if ($AppBuild -eq 'dev') { 'dev' } else { "build $AppBuild" })
$ui.InstVer.ToolTip = "Rodando como $modoTxt."

# consulta as releases do instalador (tags instalador-v*) e acha a mais nova
$verificaInst = {
    param($U, [string]$atual)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $cab = @{ 'User-Agent' = 'AJCorrea-Instalador'; 'Accept' = 'application/vnd.github+json' }
        $lista = Invoke-RestMethod -Uri 'https://api.github.com/repos/ajcorrea/Victory-NVIDIA/releases?per_page=30' -Headers $cab -TimeoutSec 10
        $melhor = $null; $vm = [version]'0.0.0'
        foreach ($r in @($lista)) {
            if ($r.draft -or $r.prerelease -or $r.tag_name -notmatch '^instalador-v(\d+\.\d+\.\d+)$') { continue }
            $v = [version]$Matches[1]
            if ($v -gt $vm) { $vm = $v; $melhor = $r }
        }
        if ($melhor) {
            $arqs = @{}
            foreach ($a in @($melhor.assets)) { $arqs[$a.name] = $a.browser_download_url }
            $U.Arquivos = $arqs; $U.Ultima = $vm.ToString(); $U.Pagina = $melhor.html_url
            $U.Nova = $vm -gt [version]$atual
        }
        $U.Verificou = $true
    } catch { $U.Verificou = $false }
    $U.Done = $true
}

# baixa o exe ou o .ps1 novo e confere com o SHA256SUMS.txt da mesma release
$baixaInst = {
    param($U, [string]$nome, [string]$url, [string]$urlSomas)
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $ProgressPreference = 'SilentlyContinue'
        $dir = Join-Path $env:TEMP 'Instalador-VIctory-atualizacao'
        New-Item -ItemType Directory -Force $dir | Out-Null
        $arq = Join-Path $dir $nome
        $somas = Join-Path $dir 'SHA256SUMS.txt'
        Invoke-WebRequest -Uri $url -OutFile $arq -UseBasicParsing -TimeoutSec 180
        Invoke-WebRequest -Uri $urlSomas -OutFile $somas -UseBasicParsing -TimeoutSec 30
        $esperado = $null
        foreach ($l in Get-Content $somas) {
            if ($l -match '^([0-9A-Fa-f]{64})\s+(\S+)$' -and $Matches[2] -eq $nome) { $esperado = $Matches[1].ToUpper() }
        }
        if (-not $esperado) { throw "o SHA256SUMS.txt da release não lista o $nome" }
        $h = (Get-FileHash $arq -Algorithm SHA256).Hash
        if ($h -ne $esperado) { throw "o SHA-256 do $nome não confere com a release" }
        if ($nome -like '*.exe') {
            $sig = Get-AuthenticodeSignature $arq
            if ($sig.Status -notin 'Valid', 'NotSigned') { throw "assinatura digital inválida ($($sig.Status))" }
        }
        $U.Baixado = $arq; $U.Ok = $true
    } catch { $U.Erro = $_.Exception.Message; $U.Ok = $false }
    $U.Done = $true
}

$U = [hashtable]::Synchronized(@{ Done = $false })
$abrirPagina = $false
function Rodar-Inst([scriptblock]$bloco, [object[]]$argumentos) {
    $rs3 = [runspacefactory]::CreateRunspace(); $rs3.Open()
    $j3 = [powershell]::Create(); $j3.Runspace = $rs3
    [void]$j3.AddScript($bloco.ToString())
    foreach ($a in $argumentos) { [void]$j3.AddArgument($a) }
    [void]$j3.BeginInvoke()
    $timerInst.Start()
}
function Verificar-Instalador {
    if ($AppBuild -eq 'dev') { return }   # cópia do repositório: não se atualiza sozinha
    $U.Clear(); $U.Done = $false; $U.Fase = 'verificar'
    Rodar-Inst $verificaInst @($U, $AppVersao)
}
function Falha-Inst([string]$msg) {
    $ui.FaixaTxt.Text = "Não deu para atualizar: $msg Baixe a v$(Versao-Tela $U.Ultima) na página da release."
    $ui.BtnAtuInst.Content = 'Abrir página'; $script:abrirPagina = $true
    $ui.BtnAtuInst.IsEnabled = $true; $ui.BtnAtuDepois.IsEnabled = $true
}
# troca o arquivo e reabre o instalador com as mesmas pastas
function Trocar-Instalador([string]$novo) {
    $argsNovo = @('-Pasta', "`"$($ui.TxtPasta.Text.Trim().Trim('"'))`"")
    $jg = $ui.TxtJogo.Text.Trim().Trim('"')
    if ($jg) { $argsNovo += @('-Jogo', "`"$jg`"") }
    try {
        if ($Modo -eq 'exe') {
            # o Windows deixa renomear um exe aberto: o atual vira .old (apagado na próxima abertura)
            $velho = "$ExeAtual.old"
            if (Test-Path -LiteralPath $velho) { Remove-Item -LiteralPath $velho -Force }
            [IO.File]::Move($ExeAtual, $velho)
            try { Copy-Item -LiteralPath $novo -Destination $ExeAtual -Force }
            catch { [IO.File]::Move($velho, $ExeAtual); throw }
            Start-Process -FilePath $ExeAtual -ArgumentList $argsNovo -WorkingDirectory (Split-Path $ExeAtual)
        } else {
            Copy-Item -LiteralPath $novo -Destination $ScriptAtual -Force
            $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-File', "`"$ScriptAtual`"") + $argsNovo
            if ($Modo -eq 'irm') { $a += '-ViaWeb' }
            Start-Process powershell.exe -ArgumentList $a
        }
        $win.Close()
    } catch {
        $m = $_.Exception.Message
        if ($_.Exception -is [UnauthorizedAccessException]) { $m = 'sem permissão para trocar o arquivo nesta pasta.' }
        Falha-Inst $m
    }
}

$timerInst = New-Object Windows.Threading.DispatcherTimer
$timerInst.Interval = [TimeSpan]::FromMilliseconds(300)
$timerInst.Add_Tick({
    if (-not $U.Done) { return }
    $timerInst.Stop()
    if ($U.Fase -eq 'verificar') {
        if (-not $U.Verificou) { $ui.InstVer.ToolTip = "Rodando como $modoTxt. Não foi possível verificar se há versão nova."; return }
        if ($U.Nova -and $U.Ultima -ne $script:avisoDispensado) {
            $ui.FaixaTxt.Text = if ($Modo -eq 'irm') {
                "Você está rodando uma versão antiga do instalador (v$(Versao-Tela $AppVersao)). A atual é a v$(Versao-Tela $U.Ultima)."
            } else { "Nova versão do instalador: v$(Versao-Tela $U.Ultima). Você tem a v$(Versao-Tela $AppVersao)." }
            $ui.BtnAtuInst.IsEnabled = -not $S.Running
            $ui.FaixaInst.Visibility = 'Visible'
        } else {
            $ui.InstVer.ToolTip = "Rodando como $modoTxt. É a versão mais nova."
        }
    } elseif ($U.Ok) {
        Trocar-Instalador $U.Baixado
    } else {
        Falha-Inst "$($U.Erro)."
    }
})

$ui.BtnAtuInst.Add_Click({
    if ($S.Running) { return }
    if ($script:abrirPagina -or -not $U.Arquivos) { if ($U.Pagina) { Start-Process $U.Pagina } else { Start-Process "$GitHub/releases" }; return }
    $nome = if ($Modo -eq 'exe') { 'Instalador-VIctory.exe' } else { 'instalar-victory.ps1' }
    $url = $U.Arquivos[$nome]; $urlS = $U.Arquivos['SHA256SUMS.txt']
    if (-not $url -or -not $urlS) { Falha-Inst "a release não tem o $nome."; return }
    $ui.BtnAtuInst.IsEnabled = $false; $ui.BtnAtuDepois.IsEnabled = $false
    $ui.BtnAtuInst.Content = 'Baixando...'
    $U.Done = $false; $U.Fase = 'baixar'; $U.Ok = $false; $U.Erro = $null
    Rodar-Inst $baixaInst @($U, $nome, $url, $urlS)
})
$ui.BtnAtuDepois.Add_Click({ $ui.FaixaInst.Visibility = 'Collapsed'; $script:avisoDispensado = $U.Ultima })

# ---------------------------------------------------------------------------- atualização automática da tela
# A cada 5 min relê a pasta (shaders, pipelines, exe) sem apagar a tela; a cada 15 min também o GitHub
# (commits novos, exe pronto) e se há instalador novo. Ao fechar o jogo, relê na hora. Nada roda
# enquanto instala ou com o jogo aberto (o "warm --limit 0" usaria o victory.exe junto com o jogo).
$script:jogoAberto = $false; $script:voltasAuto = 0
function Jogo-Aberto { [bool](Get-Process -Name 'victory', 'darner' -ErrorAction SilentlyContinue) }
$ui.BtnRefresh.Add_MouseLeftButtonUp({
    if ($S.Running) { return }
    if (Jogo-Aberto) { $ui.Status.Text = 'Feche o jogo para atualizar os números.'; $ui.Status.Foreground = Pincel '#93A1B5'; return }
    $R.CacheAssin = $null   # o ↻ lê tudo de novo
    Varrer-Pasta -Silencioso
    if (-not $timerInst.IsEnabled) { Verificar-Instalador }
})
$ui.BtnRefresh.Add_MouseEnter({ $ui.BtnRefresh.Foreground = Pincel '#F2A93B' })
$ui.BtnRefresh.Add_MouseLeave({ $ui.BtnRefresh.Foreground = Pincel '#6E7D92' })
$timerAuto = New-Object Windows.Threading.DispatcherTimer
$timerAuto.Interval = [TimeSpan]::FromSeconds(5)
$script:proximaAuto = (Get-Date).AddMinutes(5)
$timerAuto.Add_Tick({
    $aberto = Jogo-Aberto
    if ($script:jogoAberto -and -not $aberto -and -not $S.Running) {
        # o jogo acabou de fechar: pipelines e log mudaram
        $script:jogoAberto = $false
        Varrer-Pasta -Silencioso -SemOnline
        $script:proximaAuto = (Get-Date).AddMinutes(5)
        return
    }
    $script:jogoAberto = $aberto
    if ($aberto -or $S.Running -or $timerInst.IsEnabled -or (Get-Date) -lt $script:proximaAuto) { return }
    $script:proximaAuto = (Get-Date).AddMinutes(5)
    $script:voltasAuto++
    $online = ($script:voltasAuto % 3) -eq 0
    if ($online) { Varrer-Pasta -Silencioso; Verificar-Instalador } else { Varrer-Pasta -Silencioso -SemOnline }
})
$timerAuto.Start()

$win.Add_Closing({
    param($sender, $e)
    if ($S.Running) {
        $resp = [Windows.MessageBox]::Show('A instalação ainda está em andamento. Parar e fechar?', 'AJCorrea · Instalador', 'YesNo', 'Warning')
        if ($resp -ne 'Yes') { $e.Cancel = $true; return }
        try { if ($S.Proc -and -not $S.Proc.HasExited) { $S.Proc.Kill() } } catch {}
        try { $script:job.Stop() } catch {}
    }
    Parar-Ping
})

# barra de título escura (Windows 11) e console escondido
$win.Add_SourceInitialized({
    try {
        $h = (New-Object Windows.Interop.WindowInteropHelper $win).Handle
        $um = 1
        [void][VicUi.Native]::DwmSetWindowAttribute($h, 20, [ref]$um, 4)
    } catch {}
})
try { [void][VicUi.Native]::ShowWindow([VicUi.Native]::GetConsoleWindow(), 0) } catch {}

$win.Add_ContentRendered({
    try { if (Reparar-Jogar (Destino-Atual)) { Log 'Atalho jogar.cmd ajustado para o scripts\play-nvidia.ps1 (VIctory v2026.11.30.03 ou mais novo)' 'ok' } } catch {}
    try { $np = Alinhar-Padroes (Destino-Atual); if ($np -gt 0) { Log "darner-settings.txt: $np padrões do darner play postos (o jogo inicia igual ao preload)" 'ok' } } catch {}
    Varrer-Pasta; Varrer-Jogo; Verificar-Instalador
    Iniciar-Ping
    # sobra da troca do exe (a versão anterior, renomeada para .old)
    if ($Modo -eq 'exe') { try { Remove-Item -LiteralPath "$ExeAtual.old" -Force -ErrorAction Stop } catch {} }
})
[void]$win.ShowDialog()

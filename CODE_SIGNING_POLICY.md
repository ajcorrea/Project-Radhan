# Política de assinatura de código / Code signing policy

Free code signing provided by [SignPath.io](https://signpath.io), certificate by [SignPath Foundation](https://signpath.org).

## O que é assinado

Somente o **`Instalador-VIctory.exe`**, gerado pelo GitHub Actions
([`.github/workflows/instalador.yml`](.github/workflows/instalador.yml)) a partir do código público em
[`instalador/`](instalador/) deste repositório. Nada é assinado a partir de builds feitos fora do GitHub Actions.

Programas de terceiros que o instalador baixa (Git, Rust, Visual Studio Build Tools, NVIDIA Streamline, AMD
FidelityFX, o código do [VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA)) **não** são assinados por
este projeto. Cada um é distribuído pelo próprio autor, e o instalador confere a assinatura digital e o SHA-256 deles
quando o autor os publica.

## Equipe

| Papel | Quem |
|---|---|
| Autores (commits) | [@ajcorrea](https://github.com/ajcorrea) |
| Revisores | [@ajcorrea](https://github.com/ajcorrea) |
| Aprovadores (pedidos de assinatura) | [@ajcorrea](https://github.com/ajcorrea) |

Todos usam autenticação de dois fatores no GitHub e no SignPath.

## Privacidade

O instalador não envia informações pessoais a ninguém. Ele só se conecta a outros sistemas para fazer o que o
usuário pediu, cada um no site oficial do autor:

- **GitHub** (`github.com`, `api.github.com`, `raw.githubusercontent.com`): baixar e atualizar o código do
  VIctory-NVIDIA, os arquivos da NVIDIA (Streamline) e da AMD (FidelityFX), e ver se há versão nova;
- **winget** (repositório da Microsoft): instalar o Git, o Rust e o Visual Studio Build Tools, se faltarem;
- **crates.io** (pelo `cargo`): baixar as bibliotecas usadas para compilar o VIctory.

Nenhum arquivo do jogo é enviado ou baixado. Tudo o que o instalador grava fica na pasta de instalação escolhida e em
`%LOCALAPPDATA%\victory` (cache e logs do próprio VIctory).

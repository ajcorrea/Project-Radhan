<div align="center">

<img src="docs/img/logo.png" alt="Project Radhan" width="440">

**Launcher para rodar a versão Xbox Series do jogo no PC**, com os runners da comunidade num lugar só:<br>
instala, atualiza, configura, faz backup dos saves e conecta ao online.

[![versão](https://img.shields.io/badge/vers%C3%A3o-3.0.10-4FA3F7)](https://github.com/ajcorrea/Project-Radhan/releases/latest)
![Windows](https://img.shields.io/badge/Windows-10%20%C2%B7%2011-0078d4)
![NVIDIA](https://img.shields.io/badge/GPU-NVIDIA%20RTX-76b900)
![AMD](https://img.shields.io/badge/GPU-AMD%20RX%206000%2B-ed1c24)
![idiomas](https://img.shields.io/badge/idiomas-PT%20%C2%B7%20EN-6e7681)

### [⬇ Baixar Project-Radhan.exe](https://github.com/ajcorrea/Project-Radhan/releases/latest/download/Project-Radhan.exe)

Última versão em [Releases](https://github.com/ajcorrea/Project-Radhan/releases/latest) · confira o SHA-256 no `SHA256SUMS.txt`

</div>

<p align="center"><img src="docs/img/inicio.png" alt="Tela Início do Project Radhan"></p>

> O Project Radhan não contém nem baixa o jogo. Você precisa da **sua própria cópia** da versão Xbox Series.

## O que ele faz

- **Um launcher, vários runners:** escolha o runner no Início e jogue; o Radhan mostra só as opções dele.
- **Instala e atualiza:** baixa a versão compilada (SHA-256 conferido) ou compila no seu PC; avisa quando sai versão nova.
- **Configurar para este PC:** recomenda as opções de cada runner pela sua placa de vídeo e verifica o PC (memória virtual, agendamento de GPU, driver, Resizable BAR, disco, uso de memória).
- **Opções do jogo (F10)** numa tela só, com explicação em cada uma.
- **Saves:** backup automático, restaurar e copiar entre runners.
- **Radhan Conecta:** jogar online com o sixm oficial: lista de servidores com região e ping, entrar com um clique.
- **Suporte:** chat com o desenvolvedor dentro do launcher, com logs e configuração anexados com um clique ([mais abaixo](#suporte-direto-com-o-desenvolvedor)).

## Suporte direto com o desenvolvedor

O Radhan tem um **chat de suporte dentro do launcher**: você fala com quem desenvolve, sem precisar de Discord, e-mail ou outra conta.

- **Anexos com um clique:** o resumo da última partida, os logs do jogo (zip) e a configuração do PC (placa, driver, opções), para quem for ajudar não precisar perguntar.
- **Quando o jogo fecha com erro**, o Radhan explica o código do erro, diz o que fazer (vários passos com um clique, como apagar o cache ou aumentar o limite de shaders), avisa se o Resizable BAR ou o agendamento de GPU estão desligados e oferece enviar os logs na hora.
- **Aviso no Windows** quando chega resposta, mesmo com o launcher minimizado.
- **Você escolhe o que vai:** nada é enviado sem você clicar, e em **Meu PC → Ver conteúdo** dá para ver a configuração antes de mandar. Você aparece pelo apelido que escolher.

<p align="center"><img src="docs/img/suporte.png" alt="Suporte do Project Radhan" width="760"></p>

## Runners

| Runner | Placa | De onde vem |
|---|---|---|
| **Darner** | NVIDIA RTX | TrustNo1 (git.gtahub.st) |
| **larp** | NVIDIA RTX | larpcity (git.larpcity.xyz) |
| **CNF** | NVIDIA RTX | fork do larp (gtahub) |
| **VODKA** | NVIDIA RTX · AMD RX 6000+ (experimental) | skuza ([skuza-oss/vodka](https://github.com/skuza-oss/vodka)) |
| **larp-amd** | AMD | larp para AMD |
| **larpcity-amd** | AMD | build AMD oficial do larpcity |

## Telas

| Instalação | Opções do jogo (F10) |
|---|---|
| <img src="docs/img/instalacao.png" alt="Instalação"> | <img src="docs/img/opcoes.png" alt="Opções do jogo"> |
| **Configurar para este PC** | **Builds** |
| <img src="docs/img/configurar.png" alt="Configurar para este PC"> | <img src="docs/img/builds.png" alt="Builds"> |
| **Saves** | **Radhan Conecta** |
| <img src="docs/img/saves.png" alt="Saves"> | <img src="docs/img/conecta.png" alt="Radhan Conecta"> |
| **Meu PC** | **Ajustes do launcher** |
| <img src="docs/img/meupc.png" alt="Meu PC"> | <img src="docs/img/ajustes.png" alt="Ajustes do launcher"> |
| **Verificar arquivos do jogo** | |
| <img src="docs/img/verificar.png" alt="Verificar arquivos do jogo"> | |

## Como usar

1. Baixe o `Project-Radhan.exe` em [Releases](https://github.com/ajcorrea/Project-Radhan/releases/latest) e confira o SHA-256.
2. Abra, escolha a pasta dos runners e a pasta do jogo (a sua cópia).
3. No Início, escolha a placa (NVIDIA ou AMD) e o runner; vá em **Instalação** e instale.
4. Em **Configurar para este PC**, aplique o recomendado. Clique em **Jogar**.

## Requisitos

| | |
|---|---|
| Sistema | Windows 10 ou 11, 64 bits |
| Placa de vídeo | NVIDIA RTX (8 GB ou mais) · AMD Radeon RX 6000 ou mais nova para os runners AMD |
| Memória | 16 GB de RAM (32 GB recomendado) |
| Disco | SSD, com espaço para o jogo (~210 GB) e o cache de shaders |

> [!WARNING]
> **Sem assinatura digital.** O exe não é assinado, então o SmartScreen do Windows pode avisar. Confira o SHA-256 no `SHA256SUMS.txt` da release antes de abrir. Não rode como administrador.

## Perguntas frequentes

<details><summary><b>O jogo abre e fecha. E agora?</b></summary>

Use **Ajustes → Verificar arquivos** e, se continuar, envie os logs pelo **Suporte** do launcher: quando o jogo fecha com erro, o Radhan oferece o envio com um clique.
</details>

<details><summary><b>Qual runner escolher?</b></summary>

Na NVIDIA (RTX), o VODKA é hoje o runner mais avançado: comece por ele e, se quiser, teste os outros, porque cada um tem o seu ritmo de versões e as suas opções. Na AMD (RX 6000 ou mais nova), também recomendamos o VODKA, mas a versão AMD ainda é experimental: se tiver travamentos ou instabilidade, teste o larpcity-amd ou o larp-amd.
</details>

<details><summary><b>Onde ficam os saves?</b></summary>

Cada runner guarda os seus. A tela **Saves** mostra os de cada um, faz backup automático na pasta escolhida em **Ajustes → Backup saves** e copia um backup de um runner para outro.
</details>

## Créditos

Os runners são dos seus autores: Darner (TrustNo1), larp (larpcity), CNF, VODKA (skuza e contribuidores), sixm (traidy2222). O Project Radhan é um launcher por [@ajcorrea](https://github.com/ajcorrea).

## English

Project Radhan is a Windows launcher for the community runners (Darner, larp, CNF, VODKA, larp-amd, larpcity-amd) that run the Xbox Series version of the game on PC: install and update runners, PC-specific recommended settings, in-game options, save backups, online play with Radhan Conecta and a built-in support chat with the developer (logs and PC config attached in one click, crash reports offered automatically). You need your own copy of the game. Download the latest `Project-Radhan.exe` from [Releases](https://github.com/ajcorrea/Project-Radhan/releases/latest) and check its SHA-256.

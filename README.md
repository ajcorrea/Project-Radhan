# Darner (antigo VIctory-NVIDIA) — guia de estudo

> [!IMPORTANT]
> **O VIctory-NVIDIA agora se chama Darner** (01/12/2026).
>
> | Antes (VIctory-NVIDIA) | Agora (Darner) |
> |---|---|
> | `victory.exe` | `darner.exe` |
> | variáveis `VICTORY_*` | `DARNER_*` (as antigas ainda são lidas) |
> | `victory-settings.txt` (opções do F1) | `darner-settings.txt` |
> | `%LOCALAPPDATA%\victory` (cache, logs, saves) | `%LOCALAPPDATA%\darner` (movida na 1ª abertura) |
>
> O guia abaixo foi escrito para o VIctory-NVIDIA (27/11/2026): os nomes mudaram, o funcionamento é o mesmo.
> O instalador AJCorrea a partir da **v1.1.0** já instala o Darner e migra as instalações antigas.

> [!IMPORTANT]
> **Antes de usar, leia [Entenda a estrutura: projetos, builds e launchers](ENTENDA.md).**

> Repositório original do guia: `github.com/trustno1-coder/VIctory-NVIDIA` (commit `29d8dbf`, 27/11/2026)
> Clone local: `C:\Estudo\VIctory-NVIDIA`
> Autor do guia: Claude, para Alexandre Jeronimo Correa — 27/11/2026

---

## Instalador gráfico (AJCorrea)

**[⬇ Baixar o Instalador-VIctory.exe](https://github.com/ajcorrea/Victory-NVIDIA/releases/latest/download/Instalador-VIctory.exe)** · Windows 10/11 · [todas as versões](https://github.com/ajcorrea/Victory-NVIDIA/releases)

A versão e o build do instalador aparecem no rodapé da tela. A partir da v1.0.4, ao abrir, ele confere se saiu uma versão
nova e oferece **Atualizar**: baixa o exe (ou o `.ps1`), confere o SHA-256 com a release, troca o arquivo e reabre.

**Darner (v1.1.0+).** O instalador já baixa o código do Darner. Numa instalação antiga do
VIctory-NVIDIA aparece o aviso **Migrar para Darner**: o instalador troca a origem do código, compila o `darner.exe` e
converte o `victory-settings.txt` da pasta em `darner-settings.txt` (`VICTORY_` → `DARNER_`). Nada é apagado: `target`,
arquivos da NVIDIA/AMD, opções e atalho ficam. Na 1ª abertura o próprio Darner move `%LOCALAPPDATA%\victory` (shaders e
saves) para `%LOCALAPPDATA%\darner`. Instalações novas vão para `C:\Darner\Darner`; as antigas continuam em
`C:\Victory\VIctory-NVIDIA` (mudar de pasta faria o driver refazer o cache de shaders).

**Pronto (baixar).** `darner.exe` da versão oficial já compilado pelo GitHub Actions, sem Git, Rust ou Visual Studio:
a cada 2 horas o workflow confere a versão oficial do Darner e publica uma pré-release `darner-oficial-<commit>` (código-fonte + exe +
SHA-256).

**Builds experimentais** (aba própria): exe compilado pelo GitHub Actions a partir de uma branch deste repositório
(oficial + PRs de desempenho ainda não aceitos), publicado como pré-release `darner-exp-<commit>` (as antigas,
`victory-exp-<commit>`, continuam para instalações do VIctory). O instalador troca só o exe da sua instalação (o oficial
fica em `target\release\darner-oficial.exe`, botão **Voltar à oficial**) e o preload continua valendo.
Experimental: medido só numa RTX 3060 Ti, sem assinatura digital.

<sub>Contador de uso: com a janela aberta, o instalador envia a cada minuto um ID aleatório gerado no PC e a sua versão,
só para contar quantos o usam. Não envia nome, arquivos nem dados do PC, e o IP não é guardado.</sub>

### Sem o exe: pelo PowerShell

É o mesmo programa do exe, em PowerShell legível. Escolha uma das três formas:

**1. Uma linha, direto da internet.** Abra o PowerShell (não precisa ser administrador) e cole:
```powershell
irm https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/web.ps1 | iex
```
O [`web.ps1`](instalador/web.ps1) baixa o `instalar-victory.ps1` da última release para `%TEMP%\Instalador-VIctory`,
confere o SHA-256 com o `SHA256SUMS.txt` da release e abre a tela no Windows PowerShell (modo STA, que a interface
exige). Para ler antes de rodar: `irm https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/web.ps1`.

**2. Baixando o script.** Baixe o **[Instalador-VIctory-script.zip](https://github.com/ajcorrea/Victory-NVIDIA/releases/latest/download/Instalador-VIctory-script.zip)**,
extraia e dê dois cliques em `Instalador.cmd`.

**3. Pelo terminal**, na pasta onde está o `instalar-victory.ps1`:
```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File .\instalar-victory.ps1
# opcional: já com as pastas
powershell -STA -NoProfile -ExecutionPolicy Bypass -File .\instalar-victory.ps1 -Pasta C:\Darner -Jogo 'C:\MeuDump\Jogo'
```

Prepara o ambiente inteiro e compila o Darner:
- instala pelo winget o que faltar (Git, Rust e o compilador C++);
- baixa o código do Darner (ou o `darner.exe` pronto);
- baixa os arquivos da NVIDIA (DLSS) e da AMD (FSR 3), conferindo a assinatura digital;
- compila, roda o preload dos shaders e cria o `jogar.cmd`.

Ele detecta a placa (RTX 20/30 já vem com FSR 3 e Series S), avisa quando sai versão nova e tem uma aba com as principais opções do menu F1. **Não inclui nem baixa nenhum arquivo do jogo.**

| | |
|---|---|
| SHA-256 | nas notas de cada [release](https://github.com/ajcorrea/Victory-NVIDIA/releases) e no `SHA256SUMS.txt` que vem junto |
| Gerado com | [ps2exe](https://github.com/MScholtes/PS2EXE) 1.0.18 (`-noConsole -noOutput -STA`), a partir de um script PowerShell + WPF, no GitHub Actions |

```powershell
Get-FileHash .\Instalador-VIctory.exe -Algorithm SHA256   # tem que dar o SHA-256 da release
```

> O exe **ainda não é assinado**: o SmartScreen pode mostrar "Editor desconhecido" (*Mais informações* → *Executar
> assim mesmo*). Executáveis do ps2exe às vezes são marcados como **falso positivo** por antivírus. Confira o SHA-256 antes
> de executar.

**Código e build.** O código do instalador está em [`instalador/`](instalador/) (GPL-3.0). O exe é gerado pelo
GitHub Actions ([`instalador.yml`](.github/workflows/instalador.yml)) a cada versão nova em `instalador/VERSION`, e sai publicado em
[Releases](https://github.com/ajcorrea/Victory-NVIDIA/releases) junto com o SHA-256. Também dá para rodar direto o
script pelo PowerShell (acima).

**Assinatura.** A assinatura de código gratuita pela [SignPath Foundation](https://signpath.org) está sendo solicitada;
ver a [política de assinatura de código](CODE_SIGNING_POLICY.md).

---

## Sumário

1. [O que é](#1-o-que-é)
2. [A ideia central](#2-a-ideia-central)
3. [Por que não é um emulador](#3-por-que-não-é-um-emulador)
4. [Arquitetura e crates](#4-arquitetura-e-crates)
5. [O caminho de uma execução, passo a passo](#5-o-caminho-de-uma-execução-passo-a-passo)
6. [Gráficos e shaders](#6-gráficos-e-shaders)
7. [O problema da memória (o gargalo)](#7-o-problema-da-memória-o-gargalo)
8. [O que este fork acrescenta para NVIDIA](#8-o-que-este-fork-acrescenta-para-nvidia)
9. [Requisitos](#9-requisitos)
10. [A compilação feita neste PC](#10-a-compilação-feita-neste-pc)
11. [O que foi gerado](#11-o-que-foi-gerado)
12. [Subcomandos do `victory.exe`](#12-subcomandos-do-victoryexe)
13. [Jogar: launcher, opções e teclas](#13-jogar-launcher-opções-e-teclas)
14. [Configuração e pastas](#14-configuração-e-pastas)
15. [Estudar sem o jogo](#15-estudar-sem-o-jogo)
16. [Roteiro de leitura do código](#16-roteiro-de-leitura-do-código)
17. [Cuidados](#17-cuidados)
18. [Glossário](#18-glossário)
19. [Referências](#19-referências)

---

## 1. O que é

O **VIctory-NVIDIA** é um fork do [VIctory](https://github.com/Marvisak/VIctory), uma **camada de
compatibilidade** que roda nativamente no Windows um jogo de **Xbox Series X|S** a partir do dump
que o próprio usuário fez do jogo. Este fork é ajustado para placas **NVIDIA GeForce RTX**.

- O "título" alvo é a build **v1.0.2.1** de Xbox Series cujo executável é `game_scarlett_master.exe`
  (os scripts e nomes internos, como `play-gta6-framegen.ps1` e "Leonida", indicam GTA VI).
- **O repositório não contém nenhum arquivo do jogo.** Sem o seu próprio dump, nada roda.
- Linguagem: **Rust** (edition 2024, toolchain fixado em 1.98.1), cerca de **208 mil linhas**,
  licença **GPL-3.0-or-later**.
- Antes de escolher a base atual, o fork comparou vários projetos: Marvisak/VIctory, o fork do
  fxceless, 7900 XTX, Belobug, DexNom, cool_fox, Neptune, xcl e foxhound. A base atual veio do
  foxhound.

---

## 2. A ideia central

> O Xbox Series usa uma CPU **x86-64 (AMD Zen 2)**, a mesma família do seu PC.
> Por isso **o código do jogo roda direto no seu processador, sem tradução**.
> O que muda é **tudo o que fica em volta do jogo**, e o VIctory troca cada peça por uma equivalente do Windows.

Analogia: é como pegar o motor de um carro e colocá-lo em outro chassi. O motor (o código do jogo)
continua o mesmo. O VIctory faz o papel do kit de adaptação: os suportes, a central e o chicote.

| No Xbox Series | No PC com VIctory |
|---|---|
| Código do jogo (x86-64) | **O mesmo código**, carregado pelo `victory-loader` |
| Sistema do Xbox (APIs, arquivos, saves) | `victory-hle` reimplementa essas APIs |
| D3D12.X + GPU AMD (shaders nativos AMD) | `victory-gpu` + `victory-shader` → D3D12 do PC na sua RTX |
| Memória única (CPU e GPU compartilham) | RAM e VRAM separadas → **vigiar e copiar** (o gargalo) |

---

## 3. Por que não é um emulador

| | Emulador clássico | VIctory |
|---|---|---|
| CPU | Interpreta ou recompila cada instrução | **Executa nativamente** (mesmo conjunto de instruções) |
| Sistema operacional | Emulado | APIs **reimplementadas** (HLE, *high-level emulation*) ou repassadas ao Windows |
| GPU | Emulada | Comandos **traduzidos** de D3D12.X para D3D12; shaders **recompilados** |
| Analogia mais próxima | — | **Wine/Proton** (Windows→Linux), aqui Xbox→Windows |

---

## 4. Arquitetura e crates

```
 arquivos do usuário (fora do repo)       VIctory
 ──────────────────────────────────       ─────────────────────────────────────────
 assets do jogo ────────────────────────► victory-pipeline + victory-game
                                          (victory-formats, victory-shader)
                                                     │
                                                     ▼
                                          cache_dir: dados convertidos
                                                     │
 executável do jogo ─► victory-loader ──► código do jogo (x86-64 nativo)
                       prepara, mapeia,      │ imports
                       liga                  ▼
                                          victory-hle ── Windows do host (APIs comuns)
                                             │ D3D12.X
                                             ▼
                                          victory-gpu ─► D3D12 do host
                                             │ shaders ao criar pipelines
                                             ▼
                                          victory-shader ◄─► cache_dir
```

| Crate | Papel |
|---|---|
| `victory-core` | Configuração, guarda da política de assets (recusa gravar dados do jogo dentro do repo), logging |
| `victory-pe` | Análise **somente leitura** de imagens PE32+ e bibliotecas de import |
| `victory-loader` | Prepara, mapeia, liga as imports e dá a partida no executável do jogo |
| `victory-hle` | Implementação das APIs do sistema do Xbox e política de repasse ao Windows |
| `victory-gpu` | Objetos D3D12.X, listas de comandos e memória de GPU → D3D12 do host (a maior parte do código) |
| `victory-shader` | Shaders do Xbox (DXBC/DXIL/GFX10) → shaders do host |
| `victory-formats` | Layouts de textura da GPU (tiling/detiling), BCPack, áudio XMA/Opus |
| `victory-pipeline` | Conversões offline e cache endereçado por conteúdo (BLAKE3) |
| `victory-game` | Tudo o que é **específico do jogo**: formatos (SGD5), identidades de build, hooks |
| `apps/victory` | O executável `victory.exe` (linha de comando + modo "play") |
| `xtask` | Checagem da política de assets, git hooks |
| `tests/fixtures/hle-probe` | Um "jogo falso" escrito pelos autores, usado nos testes do loader |

Tudo, exceto o `victory-game`, é de nível de plataforma e vale para qualquer título de Xbox Series.

Maiores arquivos (dá uma ideia de onde está a complexidade):

| Arquivo | Linhas |
|---|---|
| `crates/victory-shader/src/emit/lower.rs` | ~14.000 |
| `crates/victory-gpu/src/host.rs` | ~11.500 |
| `crates/victory-gpu/src/descriptor/host.rs` | ~7.000 |
| `crates/victory-gpu/src/draw.rs` | ~6.000 |
| `crates/victory-gpu/src/shadow.rs` | ~5.900 |

---

## 5. O caminho de uma execução, passo a passo

### 5.1 Preparar o .exe — `victory-loader/src/prepare.rs`

O loader faz uma **cópia** do `game_scarlett_master.exe` e altera alguns bytes do cabeçalho PE:

- liga a flag `IMAGE_FILE_DLL` e **zera o entry point**: o Windows carrega o arquivo como DLL e não executa nada dele;
- aponta o diretório de imports para o terminador vazio e zera os *bound imports*: as imports são ligadas pelo VIctory;
- zera o ponteiro de *TLS callbacks*: o Windows ainda aloca a TLS estática, mas os callbacks só rodam quando o VIctory chamar;
- zera `FORCE_INTEGRITY` e o checksum, porque a cópia não é assinada.

A cópia vai para o cache com o nome `victory-image-<hash BLAKE3>.dll`, que identifica a build exata.
O efeito é que o **próprio Windows** mapeia o código, reloca os endereços, aloca a TLS e registra as
tabelas de unwind. Por isso debuggers, profilers e crash dumps enxergam o jogo como um módulo normal.

### 5.2 Ligar as imports — `victory-hle` + `victory-loader/src/resolve.rs`

Para cada `dll!função` que o jogo importa, a resolução segue esta ordem:

1. **implementação própria** em `victory-hle::modules` (sempre tem prioridade);
2. a **função do Windows**, se a `HostPolicy` libera aquela DLL;
3. um export de uma **DLL que veio junto com o jogo**;
4. um **stub gerado** que avisa qual import foi chamada (`--unimplemented trap` para no debugger; `zero` registra uma vez e retorna 0).

Tipos de DLL que o jogo importa:

| Tipo | Exemplos | Quem atende |
|---|---|---|
| APIs do Windows que o console compartilha com o PC | `api-ms-win-core-synch-*`, `ws2_32.dll` | Repasse ao Windows, com override onde o console difere (caminhos, memória) |
| APIs exclusivas do console | `xgameruntime.dll`, `xmem.dll`, `d3d12_xs.dll` | Implementadas no `victory-hle` |

Detalhes:
- `LoadLibrary` de uma DLL do console devolve um *pseudo-handle*, e o `GetProcAddress` encontra as funções do VIctory.
- As áreas online respondem como um **console offline**.
- Os caminhos de drives virtuais do console são reescritos para pastas do host. Os saves vão para `VICTORY_DATA_DIR`.
- A TLS do exe é redirecionada (`victory-loader::tls`), porque mapeado como DLL ele ganharia outro slot.

### 5.3 Dar a partida

O loader inicializa as DLLs do jogo, roda os TLS callbacks e chama o **entry point original** numa
thread com o tamanho de pilha que a imagem pede. A partir daí é o código do jogo rodando no seu
processador. O `victory run --execute` também instala um **reporter de crash** que identifica as
falhas como `módulo+rva` e faz o unwind da pilha.

---

## 6. Gráficos e shaders

### 6.1 Comandos — `victory-gpu`

O D3D12.X grava comandos com código *inline* no próprio jogo: pacotes escritos direto na lista
enquanto o ponteiro estiver abaixo de um limite. O VIctory mantém esses limites em **zero**, então
**todo comando vira uma chamada de função**, que o `victory-gpu` executa no D3D12 do PC. Os endereços
de GPU do jogo são endereços de CPU, porque no console a memória é unificada.

### 6.2 Shaders — `victory-shader`

Um shader do Xbox vem num container DXBC padrão. A parte DXIL pode trazer extras do Xbox (tabela
`XDAT`, opções `xbop`) e o **código GFX10 da GPU AMD comprimido em zlib**. Como o bitcode pode usar
intrínsecos exclusivos do console, o tradutor trabalha a partir do código GFX10:

1. `ir::build`: transforma o programa nativo em **SSA**, uma instrução IR por instrução de máquina;
2. `structure`: **remove a máscara EXEC** (máscaras de lanes viram booleanos por lane, testes de máscara da wave viram branches por lane);
3. `resource`: rastreia cada descritor até o parâmetro raiz de onde vem (tabela, heap, root descriptor ou constante), incluindo os *waterfall loops* (`v_readfirstlane_b32`);
4. `emit`: gera o shader do host (DXIL).

A tradução acontece **quando o jogo cria um pipeline**, a partir dos bytes que ele passa. Por isso
a primeira partida engasga. O resultado fica num cache, e os comandos `shaders` / `warm` /
`preload` podem fazer esse trabalho antecipadamente.

---

## 7. O problema da memória (o gargalo)

No console, **CPU e GPU compartilham a mesma RAM**. No PC elas não compartilham, então tudo o que um
lado escreve e o outro lê precisa ser **percebido e movido**. Segundo `docs/findings.md`, todo custo
grande cai numa destas quatro categorias:

1. **perceber** as escritas do jogo (write watch, guards);
2. **perceber** as escritas dos shaders (hashes na GPU, comparações na CPU);
3. **mover** os dados;
4. **esperar** até a ordem ser segura.

Os ganhos de desempenho vieram de deixar cada etapa **mais estreita** (dwords em vez de páginas),
**mais larga** (threads, AVX2) ou **mais tardia** (na GPU, depois do frame).

Medições citadas (RX 7900 XTX, 1440p, perfil Series X): o frame mediano caiu de **280 ms → 46–65 ms**.
O jogo pede 33 ms (30 fps). A thread que prepara as submissões leva cerca de 48 ms e é o limite
principal; a GPU, ocupada por cerca de 41 ms, vem logo depois.

---

## 8. O que este fork acrescenta para NVIDIA

**Correções de renderização**
- **Draws não são mais descartados na NVIDIA**: o driver limita o heap de views abaixo do que o jogo pede, e milhares de draws por frame eram perdidos. O pool de descritores foi refeito.
- Menus, telas de carregamento e legendas no perfil Series S; rostos que se movem (ports dos PRs 1189 e 927 do fxceless).
- O vídeo de introdução sem flicker (os frames saíam fora de ordem).
- Fim das "manchas pretas": um NaN de shader era espalhado pelo blur e pelo upscaler.
- **Builder de BVH de ray tracing funcionando**, o que resolve as cenas brancas e enevoadas (antes todo raio errava).

**Desempenho**
- Comparações de memória movidas para a GPU (de 11 para cerca de 22 fps na base da época).
- A base escolhida por medição (de 15–17 para 26–30 fps, em resolução maior).
- A trava de 30 fps era o intervalo de frame do próprio jogo, não da camada, e foi liberada.

**Imagem e frames**
- **DLSS** no lugar do upscaler do jogo (modelo e modo escolhíveis).
- **Frame generation**:

| Placa | Frame generation | Limite |
|---|---|---|
| RTX 40 e RTX 50 | **DLSS FG** | 2x na RTX 40; mais de 2x (até **6x**) só na RTX 50 |
| RTX 20 e RTX 30 | **AMD FSR 3 FG** | 2x; o upscaling DLSS continua funcionando |
| Outras (sem DLSS) | **AMD FSR 3 FG** | 2x, apenas no perfil Series S (não testado) |

- O FG pode ser ligado e alterado **durante o jogo**, pelo menu F1, sem reiniciar.
- Contador no canto da tela: `FPS: 28.4  FG: 170.4`.
- O FSR 3 precisa das DLLs do AMD FidelityFX SDK (`amd_fidelityfx_loader_dx12.dll`, `amd_fidelityfx_framegeneration_dx12.dll`), que não vêm no repositório.

### 8.1 Onde baixar as DLLs do FSR 3 (RTX 20/30 e outras placas)

As DLLs são da AMD, assinadas digitalmente por ela, e ficam no repositório oficial do
**AMD FidelityFX SDK**: <https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK>.
A versão testada é a **v2.4.0**, na pasta `Kits/FidelityFX/signedbin/`:

| Arquivo | Link direto (v2.4.0) | SHA-256 |
|---|---|---|
| `amd_fidelityfx_loader_dx12.dll` (39 KB) | [baixar](https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/signedbin/amd_fidelityfx_loader_dx12.dll) | `E2191D3C0828BE45EB8AFFD4E3EC0378F2293ADC345B772A7170EDCF3B021ECB` |
| `amd_fidelityfx_framegeneration_dx12.dll` (29,7 MB) | [baixar](https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/signedbin/amd_fidelityfx_framegeneration_dx12.dll) | `E6843252F58B0341A0D80F6A20BC0D840643EE95BC48C22CAC08745344577BB6` |
| Licença da AMD | [license.md](https://raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/v2.4.0/Kits/FidelityFX/docs/license.md) | — |

Coloque as duas DLLs em **`<pasta do VIctory-NVIDIA>\amd-sdk\FidelityFX\bin\`**, que é onde o
launcher procura (ou indique outra pasta com `VICTORY_FIDELITYFX_DIR`).

Formas mais fáceis:
- **Nas versões novas do VIctory-NVIDIA**: dois cliques no `Get-AMD-FSR.cmd` na pasta do repositório.
  Ele baixa da AMD e confere o SHA-256.
- **Manual**: baixe pelos links acima e confira no PowerShell:
  ```powershell
  Get-FileHash .\amd-sdk\FidelityFX\bin\*.dll -Algorithm SHA256
  Get-AuthenticodeSignature .\amd-sdk\FidelityFX\bin\*.dll | ft Status, SignerCertificate -AutoSize   # Status = Valid
  ```
- No log da partida deve aparecer: `FSR 3 frame generation: AMD's FidelityFX DLLs loaded (signatures valid)`.

> **"DLLs originais da NVIDIA" para frame generation não servem na série 20/30.** São as mesmas DLLs do
> Streamline (`nvidia-sdk\`), e o próprio Streamline desliga o DLSS FG nessas placas:
> `Disabling DLSS-G since it is not supported on current hardware`. Na série 20/30, as opções são o FSR 3
> ou o MFG Unlocker, um mod de terceiros que não é testado pelo projeto.

### 8.2 O que foi aprendido numa RTX 3060 Ti 8 GB (Ryzen 7 7800X3D, 32 GB)

Medições dos logs das partidas (`%LOCALAPPDATA%\victory\logs`):

| Configuração | FPS renderizado | GPU / frame | CPU (preparo) / frame | VRAM em uso / limite |
|---|---|---|---|---|
| Series X, DLSS Balanced, FSR 3 | ~20 | ~24 ms | ~16 ms | 6882 / 6729 MB (estoura) |
| Series X, DLSS Performance, 1080p | ~17–22 | ~17–29 ms | ~21 ms | 6884 / 6669 MB (estoura) |
| Series S, DLSS falhando (override) | ~17–21 | ~18–25 ms | ~21 ms | 6181 / 6530 MB |
| **Series S, DLSS Quality, FSR 3** | **~23** (45–49 com FG) | ~10–15 ms | ~19–23 ms | ~6450 / 6800 MB |

Conclusões:
- **Com 8 GB de VRAM, use o perfil Series S.** No Series X a VRAM estoura e as texturas ficam na fila (pop-in).
- **O limite é a CPU, não a GPU**: a placa trabalha só ~10–15 ms dos ~43 ms de cada frame. Baixar a resolução
  quase não muda o FPS.
- **NVIDIA App**: em *Gráficos → Configurações globais*, deixe **"Substituição do DLSS – Modo de Super
  Resolution"** em *"Usar a configuração do aplicativo 3D"*. Um override como *Equilibrado (58%)* faz o
  DLSS falhar no Series S (`no DLSS mode takes a [1280, 720] render for a [1920, 1080] output`).
- **Rode `victory.exe preload <pasta do jogo>`** uma vez, e de novo depois de cada atualização do VIctory
  (o tradutor muda e o cache é refeito). Com o preload, a fila de texturas caiu 78%, e o tempo de frame
  mediano foi de 46,5 para 35,5 ms.
- **Áreas pretas sem ray tracing**: no F1, coloque **LIGHT ESTIMATE = 1**, ou use
  `-More @{VICTORY_AMBIENT='1'}`. Ligar o ray tracing ("SLOW, BROKEN") custa muita CPU: numa RTX 5080
  foi de 35 para 23,5 fps, com a imagem pior.
- **Não use Series S + DLAA (1080)**: o jogo para na inicialização (assert `0x80000003`, "Game Init").
- **Para usar `-More @{...}`**, chame o `play-foxhound.ps1` dentro da própria sessão do PowerShell. Pelo
  `powershell -File`, a hashtable chega como texto e dá erro:
  ```powershell
  Set-ExecutionPolicy -Scope Process Bypass -Force
  .\scripts\play-foxhound.ps1 -Exe 'C:\Estudo\Jogo\game_scarlett_master.exe' -FrameGen -FgType fsr -SeriesS -Dlss quality -More @{VICTORY_AMBIENT='1'}
  ```

---

### 8.3 Darner numa RTX 3060 Ti 8 GB (01/12/2026, commit `a7d321b`)

Medições dos logs (`%LOCALAPPDATA%\darner\logs`), mundo aberto, shaders com preload, mediana de cada minuto:

| Configuração | GPU / frame | Frame mediano | Memória do PC usada pela placa |
|---|---|---|---|
| Series S, DLSS Quality (1280x720 interno), FSR 3 2x | 42–52 ms | 47,7 ms | 5,7–6,5 GB |
| Series S, DLSS Performance (960x540), sem estimativa de luz, VRAM limitada em 6 GB | 38–52 ms | 42,2 ms | 5,8–7,5 GB |

O que mudou desde o VIctory (seção 8.2):
- **Travadas resolvidas**: a regressão da v2026.11.29.05 (fila de remapeamento, commit `2fe2d4cc`) foi achada por
  eliminação, com builds experimentais A a F, e corrigida pelo PR #3733 (já no oficial).
- **Agora o limite é a GPU**, e ele **não cai com a resolução**: com quase metade dos pixels o tempo ficou igual.
  O custo está espalhado por ~230 listas (a maior, 5 ms) e parte da memória vai para a RAM do PC (5,7–7,5 GB),
  lida pela placa pelo PCIe. Nenhuma opção de qualidade (DLSS, luz, `RESIDENCY_PRIORITY`) chegou a 33 ms.
- **Primeira abertura de um build novo**: o Darner compila no jogo os pipelines que o preload não fez (~2.600 aqui,
  ~1 s cada): travadas de até 12 s nos primeiros minutos. Da segunda partida em diante: zero.
- `DARNER_VRAM_BUDGET_MB=6144` (o limite da predefinição Ultra) **piora as texturas** em 8 GB: a placa recusa
  textura nova já em ~4,9 GB.

---

## 9. Requisitos

- Windows 10/11 x64, CPU com **AVX2**
- **32 GB de RAM** ou mais, **SSD**
- NVIDIA **GeForce RTX** com driver recente
  - Frame generation: RTX 40 ou mais nova, com **Agendamento de GPU acelerado por hardware** ligado
    (DLSS FG); RTX 20/30 usam o **FSR 3** da AMD ([seção 8.1](#81-onde-baixar-as-dlls-do-fsr-3-rtx-2030-e-outras-placas))
- [Rust](https://rustup.rs) (o toolchain 1.98.1 é instalado automaticamente pelo `rust-toolchain.toml`)
- **Visual Studio Build Tools** com "Desktop development with C++"
- **O seu próprio dump** da build v1.0.2.1 do Xbox Series (a pasta que contém `game_scarlett_master.exe`)

---

## 10. A compilação feita neste PC

PC: `pc-estudo-01` (Windows), em 27/11/2026.

1. **Clone** em `C:\Estudo\VIctory-NVIDIA`: 280 arquivos, commit `29d8dbf`.
   - Uma primeira tentativa, que falhou, foi movida para `C:\Estudo\_to_delete\` (pode ser apagada).
2. **Scripts criados** (pelo Claude, com autorização do usuário):
   - `compilar.cmd`: chama o `compilar.ps1` (é o arquivo que se executa com dois cliques);
   - `compilar.ps1`: coloca `%USERPROFILE%\.cargo\bin` no PATH, confere as ferramentas, baixa o Streamline se ainda não existir, roda o build e grava tudo em `compilar.log`.
3. **Resultado** (`compilar.log`):

| Etapa | Resultado |
|---|---|
| Ferramentas | rustc/cargo **1.98.1**, MSVC em `C:\Program Files\Microsoft Visual Studio\2022\Community` |
| NVIDIA Streamline | **v2.14.16** baixado do GitHub oficial `NVIDIA-RTX/Streamline` |
| `cargo build --release --locked -p victory` | **Sucesso** em ~1 min 03 s; 13 warnings, 0 erros |

Os warnings são de estilo no código do projeto (por exemplo, um `drop()` sem efeito em
`victory-gpu/src/pipeline/known.rs:236`) e não afetam a execução.

Para recompilar: dois cliques em `compilar.cmd`, ou no PowerShell:

```powershell
cd C:\Estudo\VIctory-NVIDIA
cargo build --release --locked -p victory
# build de diagnóstico (mais lento; capturas, timelines):
cargo build --profile diag -p victory --features diagnostics
```

---

## 11. O que foi gerado

**Compilado**, em `target\release\`:

| Arquivo | Tamanho | O que é |
|---|---|---|
| `victory.exe` | 10,9 MB | O programa inteiro: loader, HLE, tradutores de GPU e de shaders |
| `victory.pdb` | 40,8 MB | Símbolos de depuração (nomes de funções em crashes e debuggers) |
| `victory.d` | 16 KB | Lista de dependências para recompilação incremental |
| `deps\`, `build\`, `incremental\` | ~370 MB | Intermediários; deixam as próximas compilações mais rápidas |

A pasta `target` inteira tem cerca de 422 MB.

**Baixado** (não compilado), em `nvidia-sdk\Streamline\bin\x64\` (67 MB):

| DLL | Função |
|---|---|
| `nvngx_dlss.dll` | DLSS Super Resolution (upscaling) |
| `nvngx_dlssg.dll` | DLSS Frame Generation |
| `sl.interposer.dll`, `sl.common.dll` | Núcleo do Streamline |
| `sl.dlss.dll`, `sl.dlss_g.dll`, `sl.reflex.dll`, `sl.pcl.dll` | Plugins do Streamline (DLSS, FG, Reflex, latência) |

As licenças da NVIDIA ficam ao lado das DLLs (`*.license.txt`). A pasta `nvidia-sdk\` está no
`.gitignore`, então não vai para o repositório.

---

## 12. Subcomandos do `victory.exe`

| Comando | O que faz | Precisa do jogo? |
|---|---|---|
| `config` | Mostra a configuração resolvida e confere se está válida | Não |
| `upscaler-check` | Testa o Streamline, o DLSS e o DLSS FG nesta placa, sem o jogo (`--device`, `--present`) | **Não** |
| `get-dlss` | Baixa os arquivos DLSS/FG da NVIDIA (~70 MB) | Não |
| `inspect <exe>` | Resumo de uma imagem PE: cabeçalhos, seções, imports, TLS, build id | Qualquer PE |
| `lib-exports <lib>` | Lista os pares `dll!export` de uma biblioteca de import | Não |
| `census` | Agrega as imports de todos os PEs e mostra o que o runtime cobre e o que falta | Sim (ou outro título) |
| `shader-info` | Encontra containers de shader em arquivos e mostra o layout | Sim |
| `translate` | Passa todos os shaders pelo tradutor e lista o que ainda não é suportado | Sim |
| `shaders` | Pré-traduz todos os shaders para o cache | Sim |
| `warm` | Cria antecipadamente os pipelines que o jogo já usou (cache do driver) | Sim |
| `preload` | `shaders` + `warm` + pipelines de carregamento | Sim |
| `run <exe>` | Prepara, mapeia e liga as imports; com `--execute`, roda o jogo | Sim |
| `play` | Roda o jogo com as configurações do fork (mesmo efeito de dois cliques no exe) | Sim |
| `replay` | Repete o trabalho de GPU de um frame capturado (build diag; `docs/replay.md`) | Captura |

O `inspect` aceita **qualquer** executável PE do Windows. Ele é útil para estudar o formato mesmo
sem o jogo, por exemplo com `victory inspect C:\Windows\System32\notepad.exe`.

---

## 13. Jogar: launcher, opções e teclas

```powershell
cd C:\Estudo\VIctory-NVIDIA
powershell -ExecutionPolicy Bypass -File scripts\play-nvidia.ps1 -Exe 'C:\Estudo\Jogo\game_scarlett_master.exe'
```

O `play-nvidia.ps1` só repassa para o `play-foxhound.ps1`. Opções:

| Opção | Efeito |
|---|---|
| *(nenhuma)* | Perfil Series X, 2560x1440, DLSS Quality, sem limite de fps, FG pronto mas desligado |
| `-FrameGen`, `-FrameGenX 4` | FG ligado desde o início, de 2 a 6 frames por frame renderizado |
| `-Dlss off\|dlaa\|quality\|balanced\|performance` | Upscaler do jogo ou outro modo de DLSS |
| `-Fps 60` | Limite de fps (30 é o do próprio jogo) |
| `-SeriesS` | Perfil Series S (720p interno, mais rápido e mais suave) |
| `-Res 1440\|1080to1440\|4k` | Resolução |
| `-FgType auto\|dlss\|fsr` | Tipo de frame generation |
| `-Preload` | Pré-carrega shaders e pipelines antes de começar |
| `-Build diag` | Usa o build de diagnóstico |
| `-More @{VICTORY_X='1'}` | Adiciona ou sobrescreve qualquer switch `VICTORY_*` |

No jogo:
- **F1**: menu de configurações (setas escolhem e alteram, Enter aplica): DLSS, FG, tipo de FG, limite de fps, console, pré-carregar shaders. O que for salvo vai para `victory-settings.txt` e se sobrepõe às opções acima (apague o arquivo para voltar ao padrão).
- **F3**: painel de estatísticas (fps, FG, draws, GPU, memória).
- Tela cheia: com o jogo aberto, rode `.\scripts\fullscreen.ps1` em outra janela.

---

## 14. Configuração e pastas

`victory.example.toml` → copie para `victory.toml` (está no `.gitignore`). **Todos os caminhos
precisam ficar fora do repositório**, senão as ferramentas recusam.

| Chave | Variável de ambiente | Padrão |
|---|---|---|
| `game_dir` | `VICTORY_GAME_DIR` | — (a pasta do seu dump) |
| `cache_dir` | `VICTORY_CACHE_DIR` | `%LOCALAPPDATA%\victory\cache` |
| `data_dir` (saves) | `VICTORY_DATA_DIR` | `%LOCALAPPDATA%\victory\data` |
| `test_titles` | `VICTORY_TEST_TITLES` | `[]` |

Outras variáveis úteis: `VICTORY_CONFIG` (outro arquivo de configuração), `VICTORY_STREAMLINE_DIR`,
`VICTORY_FIDELITYFX_DIR`, `VICTORY_DLSS_MODE`, `VICTORY_DLSS_PRESET`. Cada switch `VICTORY_*` é
documentado num comentário no ponto do código onde é lido.

Logs: `%LOCALAPPDATA%\victory\logs`. O VIctory não grava nada na pasta do jogo.

---

## 15. Estudar sem o jogo

Este PC **não tem** o `game_scarlett_master.exe`, e ele só pode vir de um console seu. Mesmo assim, dá para:

1. **Testar o loader com o "jogo falso"**: `tests/fixtures/hle-probe` é um executável escrito pelos
   autores que faz o papel do jogo. O teste `loads_binds_and_calls_probe` (em
   `crates/victory-loader/tests/load_probe.rs`) carrega esse programa, liga imports falsas
   (`fake_xgameruntime_initialize`, `fake_get_tick_count`) e confere que ele chama cada uma.
   ```powershell
   cargo test -p victory-loader
   ```
2. **Rodar todos os testes**: `cargo test --workspace`. Cobre tradução de shaders, formatos de textura, BCPack, áudio e cache.
3. **Testar o DLSS na sua placa**: `target\release\victory.exe upscaler-check --device --present`.
4. **Ver a configuração**: `target\release\victory.exe config`.
5. **Estudar o formato PE**: `target\release\victory.exe inspect C:\Windows\System32\notepad.exe`.

---

## 16. Roteiro de leitura do código

| Ordem | Arquivo | Por quê |
|---|---|---|
| 1 | `docs/architecture.md` | Visão geral oficial |
| 2 | `crates/victory-loader/src/lib.rs` | Os 5 passos do loader, comentados |
| 3 | `crates/victory-loader/src/prepare.rs` | O patch do PE: pequeno, puro e fácil de seguir |
| 4 | `crates/victory-loader/src/resolve.rs` + `thunks.rs` | Como cada import é ligada |
| 5 | `crates/victory-loader/tests/load_probe.rs` | Exemplo completo com o "jogo falso" |
| 6 | `crates/victory-hle/src/lib.rs` | Política de DLLs: o que é repassado e o que é implementado |
| 7 | `docs/findings.md` | Onde vai o tempo de um frame e por quê |
| 8 | `crates/victory-gpu/src/lib.rs` | Como o D3D12.X vira chamadas |
| 9 | `crates/victory-shader/src/lib.rs` → `ir.rs` → `structure.rs` → `resource.rs` | Pipeline de tradução de shaders |
| 10 | `docs/dlss.md`, `docs/fork-ray-tracing.md` | As adições do fork |

---

## 17. Cuidados

- Os `victory.exe` dos releases do GitHub **não são assinados**. É mais seguro compilar você mesmo, como foi feito aqui.
- Os scripts só baixam o Streamline do GitHub oficial da NVIDIA. Nenhum outro download foi encontrado.
- **Não rode como administrador.**
- Aspecto legal: o projeto exige o **seu próprio dump obtido legalmente**. Distribuir ou baixar arquivos do jogo é pirataria. Veja `docs/asset-policy.md`.
- O código é experimental, com muitos switches de diagnóstico. Espere bugs visuais e de desempenho.

---

## 18. Glossário

| Termo | Significado |
|---|---|
| **Título** | O jogo (termo da indústria de consoles) |
| **Dump** | Cópia dos arquivos do jogo extraída do seu console |
| **Scarlett** | Codinome do Xbox Series X\|S |
| **PE32+** | Formato de executável de 64 bits do Windows (e do Xbox) |
| **Import** | Função de uma DLL que o executável chama (`dll!função`) |
| **HLE** | *High-level emulation*: reimplementar APIs em vez de emular hardware |
| **Stub** | Função de mentira que só avisa que foi chamada |
| **TLS** | *Thread-local storage*: variáveis próprias de cada thread |
| **D3D12.X** | A variante de Direct3D 12 do Xbox |
| **GFX10 / RDNA2** | Arquitetura da GPU AMD do Xbox Series |
| **DXBC / DXIL** | Formatos de container/bytecode de shaders do DirectX |
| **SSA** | *Static single assignment*: forma intermediária usada por compiladores |
| **EXEC mask** | Máscara AMD que diz quais lanes de uma wave estão ativas |
| **Wave / lane** | Grupo de threads da GPU que executam juntas / cada thread desse grupo |
| **Descritor / heap** | Referências da GPU a texturas e buffers / tabela que as guarda |
| **BVH** | Estrutura de aceleração para ray tracing |
| **Streamline** | SDK da NVIDIA que integra DLSS, FG e Reflex |
| **FG** | *Frame generation*: frames intermediários gerados por IA |
| **BCPack** | Compressão de texturas do Xbox |
| **XMA** | Codec de áudio do Xbox |

---

## 19. Referências

- Darner (o novo nome deste fork; quando o guia foi escrito, `github.com/trustno1-coder/VIctory-NVIDIA`)
- Projeto original: <https://github.com/Marvisak/VIctory>
- NVIDIA Streamline: <https://github.com/NVIDIA-RTX/Streamline>
- Rust: <https://rustup.rs>
- VS Build Tools: <https://visualstudio.microsoft.com/visual-cpp-build-tools/>
- Documentos no repositório original (pasta `docs/` do trustno1-coder): `docs/architecture.md`, `docs/findings.md`, `docs/dlss.md`,
  `docs/fork-ray-tracing.md`, `docs/replay.md`, `docs/asset-policy.md`, `docs/bug-journal.md`

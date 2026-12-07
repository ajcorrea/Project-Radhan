# Entenda a estrutura: projetos, builds e launchers

> **Resumo rápido**
> - **Darner** (antigo VIctory-NVIDIA), **larp** e **larp-amd** são *runners*: o código que roda o jogo no PC.
> - Uma **build** é um executável compilado a partir desse código (`darner.exe`, `larp.exe`).
> - O **Project Radhan** (antes Instalador AJCorrea) é um *launcher*: instala, configura, mantém atualizado e abre o jogo para você, com o runner que você escolher.
>
> [**Baixar o Project Radhan**](https://github.com/ajcorrea/Project-Radhan/releases/latest/download/Project-Radhan.exe)

> [!NOTE]
> O Project Radhan é **independente**: não tem ligação com os autores do Darner, do larp ou do larp-amd.
> Problemas do launcher: [abra uma issue aqui](https://github.com/ajcorrea/Project-Radhan/issues) ou use a tela **Suporte** dele.
> Problemas do jogo em si: repositório oficial do runner que você usa.

Como esse assunto ganhou bastante atenção, também aumentou a confusão sobre o que é cada coisa. Projetos, builds, recompilações, executáveis e launchers acabam sendo tratados como sinônimos, mas são componentes diferentes. Este texto explica, de forma simples, como essa estrutura se organiza e apresenta o **Project Radhan**.

---

## 1. A base conhecida

Os projetos atualmente conhecidos utilizam como base a build do Cyberleek que vazou, um pacote de aproximadamente 209 GB. O Cyberleek também criou o executável `game_scarlett_master.exe`, utilizado para carregar o jogo.

A partir dessa base, surgiram diferentes projetos, com implementações, recursos, métodos e ritmos de desenvolvimento próprios.

## 2. Projeto, build e launcher não são a mesma coisa

| | O que é | Exemplo |
|---|---|---|
| **Projeto** (runner) | O código que faz o jogo rodar no PC | Darner (antigo VIctory-NVIDIA), larp, larp-amd, Belobug, DexNom, Kelvaroq, hyphennn |
| **Build** (ou *recomp*) | Um executável compilado a partir do código de um projeto | o `darner.exe` oficial, o `larp.exe` de uma release, ou uma build experimental |
| **Launcher** | A ferramenta que prepara, configura e abre tudo | Project Radhan, o launcher do Pedro (Acontese) |

```mermaid
flowchart LR
    A["Projeto<br/>Darner, larp ou larp-amd"] --> B["Compilação<br/>no seu PC ou pelo autor"]
    B --> C["Build<br/>darner.exe / larp.exe"]
    C --> D["Launcher<br/>Project Radhan"]
    E["Seu dump do jogo"] --> D
    D --> F["Jogo rodando"]
```

Cada projeto tem sua própria organização e forma de desenvolvimento. Alguns são fechados e não disponibilizam o código-fonte. Outros, como o Darner e o larp, publicam seu código, permitindo que pessoas interessadas colaborem, testem, reportem problemas e contribuam. É possível acompanhar projetos e novidades pelo [Portwatch](https://portwatch-vi.xyz/).

> **Darner, larp, Belobug, DexNom, Kelvaroq e hyphennn são nomes de projetos ou grupos, não nomes de recompilações.**

## 3. Os runners que o Project Radhan usa

| Runner | Placa de vídeo | Código | Como o Radhan obtém o executável |
|---|---|---|---|
| **Darner** (antigo VIctory-NVIDIA) | NVIDIA | [git.gtahub.st/TrustNo1/Darner](https://git.gtahub.st/TrustNo1/Darner) | compila no seu PC ou baixa o compilado oficial |
| **larp** | NVIDIA | [github.com/larpcity/larp](https://github.com/larpcity/larp) (código também no Radicle) | baixa o pacote oficial ou compila no seu PC |
| **larp-amd** | AMD | [github.com/iceboerg00/larp-amd](https://github.com/iceboerg00/larp-amd) (cópia no [gtahub](https://git.gtahub.st/github/iceboerg00--larp-amd)) | baixa o pacote oficial ou compila no seu PC |

Em qualquer um deles, existem duas formas de obter o executável:

1. **Usar um binário pronto.** Prefira sempre a fonte oficial do desenvolvedor. Arquivos publicados por terceiros podem ter sido alterados e só devem ser usados quando você conhece e confia em quem os disponibilizou. O Radhan só baixa das fontes oficiais e confere o SHA-256 publicado.
2. **Compilar por conta própria.** Você baixa o código e compila na sua máquina, gerando o seu executável. Isso não torna qualquer código automaticamente confiável, mas reduz o risco de executar arquivos de origem desconhecida.

## 4. O que é um launcher

Um launcher é uma **ferramenta facilitadora**. Ele não é o projeto nem uma build do jogo: ele reúne e automatiza tarefas que, de outra forma, você faria à mão. Dependendo de quem o desenvolveu, um launcher pode:

- verificar versões e atualizações;
- baixar e organizar os componentes necessários;
- identificar o hardware;
- oferecer módulos para recursos específicos;
- automatizar a preparação e a configuração;
- facilitar a inicialização do jogo.

Cada launcher tem sua própria proposta, e launchers diferentes podem usar projetos-base ou métodos diferentes.

## 5. Project Radhan

A proposta é **automatizar o máximo possível e deixar o processo simples**, inclusive para quem não quer lidar com arquivos, versões, dependências e recompilações. Ele usa o **Darner, o larp e o larp-amd como base** e não pretende ser um novo projeto de emulação.

### Plataforma: NVIDIA ou AMD

No Início você escolhe a placa de vídeo: **NVIDIA** (Darner e larp) ou **AMD** (larp-amd). O Radhan lê as placas do PC, inclusive quando há duas (por exemplo, a integrada do processador e uma dedicada), e marca a sugerida. As telas passam a mostrar só o que vale para o runner escolhido.

### Sincronização com os runners

Ao abrir, o Radhan compara a sua instalação com a versão oficial mais recente do runner e avisa quando há novidade. Um clique em **Atualizar** baixa a versão nova (ou o código, para compilar) e refaz o preload dos shaders quando necessário.

### Detecção de hardware e componentes

O Radhan identifica a sua placa e usa o que ela precisa, sempre das fontes oficiais:

| Componente | De onde vem | Para quê |
|---|---|---|
| NVIDIA Streamline (DLSS / DLAA) | GitHub oficial da NVIDIA (no Darner) ou o pacote do larp | Melhorar a imagem com DLSS ou DLAA |
| AMD FSR (FidelityFX SDK) | GitHub oficial da AMD (GPUOpen) ou o pacote do larp | Frame generation nas RTX 20 e 30 e nas placas AMD |
| Intel XeSS (larp-amd) | GitHub oficial da Intel, baixado pelo próprio larp-amd | Frame generation XeSS, se você escolher |

> [!TIP]
> **Frame generation nas RTX 20 e 30:** o frame generation do DLSS só existe nas RTX 40 e mais novas. Nas RTX 20 e 30, use o **FSR** da AMD, que **funciona normalmente em placas NVIDIA**. O DLSS continua cuidando da imagem, e o FSR gera os quadros extras.

A ideia é que você não precise procurar DLLs, módulos ou arquivos avulsos pela internet sem saber a procedência.

### O que diferencia o Project Radhan

- **Dinâmico:** acompanha a evolução dos runners e avisa quando há versão nova.
- **Automatizado:** baixa o compilado oficial ou instala Git, Rust e o compilador, baixa o código, compila e prepara os shaders.
- **Orientado ao hardware:** detecta a placa (NVIDIA ou AMD) e sugere o runner, o perfil e as opções certas.
- **Atento à origem dos arquivos:** busca tudo nas fontes oficiais e confere o SHA-256 dos downloads.
- **Verifica o seu dump:** confere os arquivos do jogo contra uma referência e aponta o que falta ou está diferente.
- **Explica os erros:** quando o jogo fecha com erro, mostra o motivo em português e oferece enviar os logs ao suporte.
- **Pensado para facilitar:** você não precisa conhecer todos os detalhes técnicos para saber o que fazer.

### Builds

A tela **Builds** lista as versões do runner escolhido. No larp e no larp-amd, são as releases oficiais (as de teste e as retiradas pelo autor aparecem marcadas). No Darner, são **builds experimentais**: um `darner.exe` já compilado que junta o Darner oficial a **Pull Requests (PRs) de desempenho que ainda não foram aceitos pelo projeto**. Eu testo essas mudanças no meu ambiente e, quando uma combinação funciona bem, publico para mais gente testar.

- Cada build experimental é identificada pelo **código do commit** (por exemplo `d3d6c22`) e mostra a base oficial, os PRs incluídos e o resultado do meu teste.
- O código fica na branch [`victory-exp`](https://github.com/ajcorrea/Project-Radhan/tree/victory-exp), e o exe é **compilado pelo GitHub Actions** e publicado com o SHA-256.
- O Radhan troca só o `darner.exe` da sua instalação. O oficial fica guardado, e o botão **Voltar à oficial** desfaz a troca.

> [!WARNING]
> **Experimental:** não é uma versão oficial do Darner e não tem assinatura digital. Funcionar bem no meu PC não garante o mesmo no seu: hardware, drivers, sistema e configurações mudam o resultado. Essas builds são uma forma de ampliar os testes e reunir retorno da comunidade, não uma garantia de desempenho.

## 6. Outros launchers

Também existem outras iniciativas, como o launcher desenvolvido pelo Pedro (Acontese), além de alternativas que podem aparecer com o tempo. Cada um tem suas próprias funcionalidades, decisões, vantagens e eventuais bugs, e a escolha é pessoal.

O foco do Project Radhan é **uma experiência automatizada e integrada, que acompanha os runners e cuida da maior parte das etapas por você**.

---

## Demonstração em vídeo

[![Demonstração no YouTube](https://img.youtube.com/vi/l7J09T0Dwa0/hqdefault.jpg)](https://www.youtube.com/watch?v=l7J09T0Dwa0)

| | |
|---|---|
| Build | experimental `d3d6c22` (VIctory, hoje Darner, oficial `63b902f` + PRs #850, #856, #881, #891, #884) |
| Perfil | Series S, DLSS Quality, FSR 3 frame generation 2x |

O vídeo mostra um resultado real no meu equipamento, com o instalador da época. O desempenho pode variar conforme o hardware, os drivers, o sistema e as configurações.

## Ambiente dos meus testes

| Peça | Modelo |
|---|---|
| Processador | AMD Ryzen 7 7800X3D |
| Memória | 32 GB DDR5 6000 MHz |
| Placa-mãe | ASUS TUF Gaming X670E-Plus2 |
| Placa de vídeo | NVIDIA GeForce RTX 3060 Ti, 8 GB |
| Sistema | Windows 11 Insider Preview, build 26340 |

## Perguntas frequentes

<details>
<summary><b>Qual runner devo usar?</b></summary>

Placa NVIDIA: <b>larp</b> (recomendado) ou <b>Darner</b>. Placa AMD: <b>larp-amd</b>. O Radhan sugere sozinho pela placa detectada; dá para trocar no Início (plataforma) e em Ajustes (runner).
</details>

<details>
<summary><b>Preciso compilar?</b></summary>

Não. Na tela <b>Instalação</b>, escolha <b>Baixar compilado</b>: o Radhan baixa a versão oficial e confere o SHA-256. <b>Compilar no PC</b> é opcional: ele instala o que falta e compila.
</details>

<details>
<summary><b>Por que a primeira partida (ou o preload) demora tanto?</b></summary>

Os shaders do jogo são preparados uma vez, para o jogo não travar compilando enquanto você joga. Precisa ser refeito quando o runner muda o tradutor de shaders ou quando o driver da placa é atualizado. No larp-amd, quem compila é o driver da AMD, na primeira partida (de 5 a 30 minutos): não feche a janela.
</details>

<details>
<summary><b>O jogo fecha com o erro -2147483645. O que é?</b></summary>

É o próprio jogo parando numa checagem interna. Quase sempre falta um arquivo no seu dump (por exemplo, <code>data\ttdb\graphics\ttdb_graphics.ttpf</code> em alguns repacks). Use <b>Ajustes → Verificar arquivos</b>: o Radhan aponta o que falta ou está diferente.
</details>

<details>
<summary><b>Como volto para a versão oficial?</b></summary>

No Darner, na tela <b>Builds</b>, clique em <b>Voltar à oficial</b>. No larp e no larp-amd, instale a release mais nova pela tela <b>Builds</b> ou pela <b>Instalação</b>.
</details>

<details>
<summary><b>Encontrei um problema. O que mando?</b></summary>

Pela tela <b>Suporte</b> do launcher, use <b>+ Logs</b> para anexar os logs da última partida. Ou clique em <b>Salvar</b> no registro da tela <b>Instalação</b>.
</details>

---

<sub>Este artigo esclarece a terminologia e a estrutura geral e apresenta o Project Radhan, para evitar confusões e informações incorretas na comunidade. Darner, larp e larp-amd são distribuídos sob a licença GPL-3.0 pelos seus autores.</sub>

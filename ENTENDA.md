# Entenda a estrutura: projetos, builds e launchers

> **Resumo rápido**
> - **VIctory (agora Darner)** é o *projeto*: o código que roda o jogo no PC.
> - Uma **build** é um `victory.exe` (agora `darner.exe`) compilado a partir desse código.
> - O **Instalador VIctory-NVIDIA (agora Darner) AJCorrea** é um *launcher*: instala, configura, mantém atualizado e abre o jogo para você.
>
> [**Baixar o instalador**](https://github.com/ajcorrea/Victory-NVIDIA/releases/latest/download/Instalador-VIctory.exe) · ou pelo PowerShell: `irm https://raw.githubusercontent.com/ajcorrea/Victory-NVIDIA/main/instalador/web.ps1 | iex`

> [!NOTE]
> Este instalador é **independente**: não tem ligação com o projeto VIctory (agora Darner) nem com o trustno1-coder.
> Problemas do instalador: [abra uma issue aqui](https://github.com/ajcorrea/Victory-NVIDIA/issues).
> Problemas do jogo em si: repositório oficial do VIctory (agora Darner).

Como esse assunto ganhou bastante atenção, também aumentou a confusão sobre o que é cada coisa. Projetos, builds, recompilações, executáveis e launchers acabam sendo tratados como sinônimos, mas são componentes diferentes. Este texto explica, de forma simples, como essa estrutura se organiza e apresenta o **Instalador VIctory-NVIDIA (agora Darner) AJCorrea**.

---

## 1. A base conhecida

Os projetos atualmente conhecidos utilizam como base a build do Cyberleek que vazou, um pacote de aproximadamente 209 GB. O Cyberleek também criou o executável `game_scarlett_master.exe`, utilizado para carregar o jogo.

A partir dessa base, surgiram diferentes projetos, com implementações, recursos, métodos e ritmos de desenvolvimento próprios.

## 2. Projeto, build e launcher não são a mesma coisa

| | O que é | Exemplo |
|---|---|---|
| **Projeto** | O código que faz o jogo rodar no PC | VIctory (agora Darner), Belobug, DexNom, Kelvaroq, hyphennn |
| **Build** (ou *recomp*) | Um executável compilado a partir do código de um projeto | o `victory.exe` (agora `darner.exe`) oficial, ou a build experimental `d3d6c22` |
| **Launcher** | A ferramenta que prepara, configura e abre tudo | Instalador VIctory-NVIDIA (agora Darner) AJCorrea, o launcher do Pedro (Acontese) |

```mermaid
flowchart LR
    A["Projeto<br/>código do VIctory"] --> B["Compilação<br/>no seu PC ou no GitHub Actions"]
    B --> C["Build<br/>victory.exe"]
    C --> D["Launcher<br/>Instalador AJCorrea"]
    E["Seu dump do jogo"] --> D
    D --> F["Jogo rodando"]
```

Cada projeto tem sua própria organização e forma de desenvolvimento. Alguns são fechados e não disponibilizam o código-fonte. Outros, como o VIctory (agora Darner), publicam seu código, permitindo que pessoas interessadas colaborem, testem, reportem problemas e contribuam. É possível acompanhar projetos e novidades pelo [Portwatch](https://portwatch-vi.xyz/).

> **VIctory (agora Darner), Belobug, DexNom, Kelvaroq e hyphennn são nomes de projetos ou grupos, não nomes de recompilações.**

## 3. VIctory-NVIDIA (agora Darner) e as formas de obter o executável

O VIctory (agora Darner) é um projeto que vem apresentando progresso, com uma variante voltada para placas NVIDIA conhecida como **VIctory-NVIDIA**. Existem duas formas de obter o executável:

1. **Usar um binário pronto.** Prefira sempre a fonte oficial do desenvolvedor. Arquivos publicados por terceiros podem ter sido alterados e só devem ser usados quando você conhece e confia em quem os disponibilizou.
2. **Compilar por conta própria.** Você baixa o código e compila na sua máquina, gerando o seu executável. É a alternativa que eu recomendo, porque evita depender de um binário distribuído por outra pessoa. Isso não torna qualquer código automaticamente confiável, mas reduz o risco de executar arquivos de origem desconhecida.

## 4. O que é um launcher

Um launcher é uma **ferramenta facilitadora**. Ele não é o projeto nem uma build do jogo: ele reúne e automatiza tarefas que, de outra forma, você faria à mão. Dependendo de quem o desenvolveu, um launcher pode:

- verificar versões e atualizações;
- baixar e organizar os componentes necessários;
- identificar o hardware;
- oferecer módulos para recursos específicos;
- automatizar a preparação e a configuração;
- facilitar a inicialização do jogo.

Cada launcher tem sua própria proposta, e launchers diferentes podem usar projetos-base ou métodos diferentes.

## 5. Instalador VIctory-NVIDIA (agora Darner) AJCorrea

A proposta é **automatizar o máximo possível e deixar o processo simples**, inclusive para quem não quer lidar com arquivos, versões, dependências e recompilações. Ele usa o **VIctory-NVIDIA (agora Darner) como base** e não pretende ser um novo projeto de emulação.

### Sincronização com o VIctory (agora Darner)

Ao abrir, o instalador compara a sua instalação com a versão mais recente do VIctory (agora Darner) e avisa quando há novidade. Um clique em **Atualizar e compilar** baixa o código novo, recompila e refaz o preload dos shaders quando necessário.

### Detecção de hardware e componentes

O instalador identifica a sua placa e baixa o que ela precisa, sempre das fontes oficiais dos fabricantes:

| Componente | De onde vem | Para quê |
|---|---|---|
| NVIDIA Streamline (DLSS / DLAA) | GitHub oficial da NVIDIA | Melhorar a imagem com DLSS ou DLAA |
| AMD FSR 3 (FidelityFX SDK) | GitHub oficial da AMD (GPUOpen) | Frame generation nas RTX 20 e 30 |

> [!TIP]
> **Frame generation nas RTX 20 e 30:** o frame generation do DLSS só existe nas RTX 40 e mais novas. Nas RTX 20 e 30, o instalador usa o **FSR 3 da AMD**, que, mesmo sendo da AMD, **funciona normalmente em placas NVIDIA**. O DLSS continua cuidando da imagem, e o FSR 3 gera os quadros extras.

A ideia é que você não precise procurar DLLs, módulos ou arquivos avulsos pela internet sem saber a procedência.

### O que diferencia este instalador

- **Dinâmico:** acompanha a evolução do VIctory (agora Darner) e avisa quando há versão nova.
- **Automatizado:** instala Git, Rust e o compilador, baixa o código, compila e prepara os shaders.
- **Orientado ao hardware:** detecta a placa e sugere o perfil e os componentes certos.
- **Atento à origem dos arquivos:** busca tudo nas fontes oficiais e confere o SHA-256 dos downloads.
- **Pensado para facilitar:** você não precisa conhecer todos os detalhes técnicos para saber o que fazer.

### Builds experimentais

Além da versão oficial, o instalador tem a aba **Builds experimentais**, com um `victory.exe` (agora `darner.exe`) já compilado que junta o VIctory oficial a **Pull Requests (PRs) de desempenho que ainda não foram aceitos pelo projeto**. Como o VIctory é um projeto grande, a validação oficial pode demorar. Eu testo essas mudanças no meu ambiente e, quando uma combinação funciona bem, publico como build experimental para mais gente testar.

- Cada build é identificada pelo **código do commit** (por exemplo `d3d6c22`) e mostra a base oficial, os PRs incluídos e o resultado do meu teste.
- O código fica na branch [`victory-exp`](https://github.com/ajcorrea/Victory-NVIDIA/tree/victory-exp), e o exe é **compilado pelo GitHub Actions** e publicado com o SHA-256.
- O instalador troca só o `victory.exe` (agora `darner.exe`) da sua instalação. O oficial fica guardado, e o botão **Voltar à oficial** desfaz a troca.

> [!WARNING]
> **Experimental:** não é uma versão oficial do VIctory (agora Darner) e não tem assinatura digital. Funcionar bem no meu PC não garante o mesmo no seu: hardware, drivers, sistema e configurações mudam o resultado. Nos meus testes, a diferença entre as versões foi principalmente em **travadas**; o **FPS médio ficou praticamente igual**. Essas builds são uma forma de ampliar os testes e reunir retorno da comunidade, não uma garantia de desempenho.

## 6. Outros launchers

Também existem outras iniciativas, como o launcher desenvolvido pelo Pedro (Acontese), além de alternativas que podem aparecer com o tempo. Cada um tem suas próprias funcionalidades, decisões, vantagens e eventuais bugs, e a escolha é pessoal.

O foco deste instalador é **uma experiência automatizada e integrada, que acompanha o VIctory (agora Darner) e cuida da maior parte das etapas por você**.

---

## Demonstração em vídeo

[![Demonstração no YouTube](https://img.youtube.com/vi/l7J09T0Dwa0/hqdefault.jpg)](https://www.youtube.com/watch?v=l7J09T0Dwa0)

| | |
|---|---|
| Build | experimental `d3d6c22` (VIctory (agora Darner) oficial `63b902f` + PRs #850, #856, #881, #891, #884) |
| Perfil | Series S, DLSS Quality, FSR 3 frame generation 2x |

O vídeo mostra um resultado real no meu equipamento. O desempenho pode variar conforme o hardware, os drivers, o sistema e as configurações.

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
<summary><b>Preciso compilar?</b></summary>

Não obrigatoriamente. Na aba <b>Instalação</b>, o instalador faz tudo sozinho: instala o que falta e compila. Na aba <b>Builds experimentais</b>, o exe já vem compilado.
</details>

<details>
<summary><b>Por que o preload demora tanto?</b></summary>

Ele prepara de uma vez os shaders do jogo, para o jogo não travar compilando enquanto você joga. Precisa ser refeito quando o VIctory (agora Darner) muda o tradutor de shaders ou quando o driver da NVIDIA é atualizado. Na primeira instalação, ele só prepara o que o jogo já usou: jogue alguns minutos e rode o preload de novo.
</details>

<details>
<summary><b>Como volto para a versão oficial?</b></summary>

Na aba <b>Builds experimentais</b>, clique em <b>Voltar à oficial</b>. Ou, na aba <b>Instalação</b>, clique em <b>Atualizar e compilar</b>.
</details>

<details>
<summary><b>Encontrei um problema. O que mando?</b></summary>

Clique em <b>Salvar log</b> no instalador: o arquivo traz o log da instalação e um resumo do último log do jogo. Envie junto com a descrição do problema.
</details>

---

<sub>Este artigo esclarece a terminologia e a estrutura geral e apresenta o Instalador VIctory-NVIDIA (agora Darner) AJCorrea, para evitar confusões e informações incorretas na comunidade. O VIctory é distribuído sob a licença GPL-3.0 pelo seu autor.</sub>

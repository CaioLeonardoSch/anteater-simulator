# Teste de peso e conferência do plano do modo Cupinzeiro

Roteiro para uma **sessão local do Claude Code**, no PC do Caio, medir no
jogo de verdade o que o plano do modo Cupinzeiro
([`modo-cupinzeiro.md`](modo-cupinzeiro.md)) só supõe. As sessões na nuvem
rodam num servidor sem placa de vídeo, que não mede quadros por segundo; por
isso esta parte é local. É a etapa **B2** do plano, feita antes da B0 e da
B1, mais uma medição do jogo de hoje para comparar.

Escrito em 28/11/2026. **O modo Cupinzeiro não é construído aqui**: nada de
menu novo, mata, ninhos novos, cupinzeiro ou habilidades novas.

## Prompt para colar na sessão local

> Antes de tudo, atualize a branch `main` deste repositório, que no meu
> computador está desatualizada: veja o `git status` (se houver mudanças
> minhas sem commit, me pergunte antes de mexer), depois
> `git checkout main` e `git pull origin main`. Em seguida, traga a branch do
> plano, que ainda não entrou na `main`:
> `git fetch origin claude/wizardly-archimedes-a3hi6k`, e crie a branch de
> trabalho `teste-de-peso` a partir dela
> (`git checkout -b teste-de-peso origin/claude/wizardly-archimedes-a3hi6k`).
> Se a `main` tiver commits que essa branch não tem, junte a `main` nela.
>
> Depois leia `docs/teste-de-peso.md` (este roteiro, com as regras e os
> passos), `docs/modo-cupinzeiro.md` (o plano) e o `README.md`. O trabalho é
> medir no meu computador, que tem placa de vídeo, se 300 mil insetos andando
> numa área de 250 m travam o jogo, e conferir as contas do plano. Siga os
> passos do roteiro na ordem e me mostre os números de cada passo antes de
> seguir para o próximo. Não construa o modo Cupinzeiro. Fale comigo em
> português, sem termos técnicos.

## Regras do projeto

- Responda em **português**, sem termos técnicos, com atualizações curtas.
- **Um passo de cada vez**: mostre os números de cada passo ao Caio antes do
  próximo.
- **Git:**
  - Trabalhe na branch `teste-de-peso` (veja o prompt).
  - Um commit por passo, com mensagem clara em português, e envie
    (`git push -u origin teste-de-peso`).
  - **Não abra PR** e não mexa na `main` sem o Caio pedir.
- **Arquivos que não vão para o repositório:**
  - Não envie arquivos `.uid` soltos que o Godot cria sozinho.
  - Deixe o `project.godot` no formato que o Godot salva. Se o editor só mudar
    a ordem das linhas ou o formato dele, descarte com
    `git checkout -- project.godot`.
- **O jogo de hoje (o modo Clareira) não muda.** Tudo o que for do teste fica
  atrás de opções de linha de comando (depois do `--`, como as de hoje). Sem
  essas opções, o jogo tem de ficar igual: a mesma jogabilidade, a mesma
  economia (preços, pontos, marcos) e a mesma interface.
- **Nada pela internet.**
- **Godot 4.7.2**, o mesmo do `.github/workflows/versao.yml`. Ache o
  executável nesta máquina; se não achar, pergunte ao Caio onde está.

## O que já existe para medir

- `--stats` imprime, a cada segundo: quadros por segundo, triângulos,
  chamadas de desenho, formigas vivas e o tempo de processo e de física
  (`scripts/autoload/dev_tools.gd`).
- `--pose=x,z,rumo,inclinação` põe o tamanduá num lugar fixo (`scripts/main.gd`).
- `--start=play`, `--quit-after=SEG`, `--captures=SEG:arquivo.png`,
  `--autoplay`, `--timescale`, `--physics-scale` e `--botlog=arquivo.csv`,
  descritos no `README.md`.
- O medidor do jogo (**F3**) mostra também o tempo da placa de vídeo
  (`scripts/autoload/settings.gd`).

Se valer a pena, crie uma opção de medição que faça a volta sozinha: vá a cada
lugar com `--pose`, espere uns 3 s, anote uns 20 s (a média e o pior quadro
por segundo, o tempo do quadro, o da placa de vídeo, os triângulos e o tempo
de física), escreva num CSV e feche. Assim cada medida se repete igual.

## Passo 1. O jogo de hoje, para comparar

1. Em Configurações, anote o preset, a resolução, o VSync e o limite de
   quadros. Para medir: **VSync desligado e sem limite de quadros**, no preset
   **Média** e no que o Caio usa no dia a dia.
2. Meça três lugares da clareira:
   - a caverna, no começo;
   - o meio da clareira, perto do ninho do centro;
   - entre o ninho da rainha e a saída, onde o quadro já caiu antes (13/11/2026).
3. Meça também o **tempo para abrir**: do clique em Jogar até dar para andar.
4. Rode o bot duas vezes, do mesmo jeito
   (`--start=play --autoplay --timescale=4 --physics-scale --botlog=...`),
   e guarde os dois CSVs. As duas rodadas mostram quanto o bot varia sozinho,
   que é a régua para saber, depois, se o jogo mudou.

Guarde tudo em `docs/dados/` (por exemplo `peso-base-clareira.csv`,
`bot-base-clareira-1.csv` e `bot-base-clareira-2.csv`).

## Passo 2. As contas do plano (só ler o código)

Confira em `scripts/autoload/game_state.gd` e corrija o
`docs/modo-cupinzeiro.md` se algo estiver diferente:

- a árvore inteira custa **4 190 pontos**, somando os 79 cliques dos 43 nós;
  tirando os presentes (Farejar 25, Cavar fundo 1 60 e Cavar fundo 2 120) e a
  Escalada (300), o jogador paga **3 685**;
- os níveis com o cadeado de "Área 2" somam **19 cliques e 2 125 pontos**:
  Bocado 3 e 4, Destreza 3, Comprimento 2, Mira 3, Olheiro 3, Tremor 2 e 3,
  Rapidez 2, Corrida 3 e Fôlego 2;
- **10 insetos = 1 ponto**, e cada ninho limpo dá 20 pontos;
- a **Cavar fundo nível 1** vem de presente no primeiro ninho limpo ou aos
  3 500 insetos, o que chegar primeiro.

## Passo 3. Os tamanhos viram parâmetros (sem mudar o jogo de hoje)

O código supõe hoje o tamanho da área 1 (seção 8.1 do plano):

| Onde | O que é fixo |
|---|---|
| `scripts/world/terrain.gd` | `SIZE` 160 m, `RES` 256, `COLLISION_RES` 160, `MASK_RES` 512 |
| `scripts/ants/ant_ground.gd` | `SIZE` 64 m |
| `scripts/ants/ant_field.gd` | `HEIGHT_SIZE` 160 m, `HEIGHT_RES` 256 |
| `scripts/world/cliffs.gd` | `BASE_RADIUS` 26 m |
| `scripts/world/world.gd` | `NEST_LAYOUT`, `FOOD_LAYOUT`, `LINKS`, as câmaras do campo |
| `scripts/ants/colony.gd` | as partes de cada ninho (20% trilhas, 35% passeio, 45% câmaras) |
| `scripts/autoload/game_state.gd` | `GOAL` 10 000 |

Faça esses valores virarem parâmetros, **com os de hoje como padrão**. Isso
fica para sempre (a B1 do plano precisa disso), então faça direito, não como
gambiarra.

Confira que o jogo de hoje não mudou: o bot de novo, comparado com as duas
rodadas do passo 1 (a diferença tem de caber no que o bot já varia sozinho),
os mesmos três lugares medidos e capturas do menu, do mapa e da árvore.

## Passo 4. A área de teste e os 300 mil

Atrás de uma opção nova (por exemplo `--peso=300000`), monte uma área de
teste. Ela pode ser descartável; o que importa são os números.

- **Tamanho**: uns 250 m de ponta a ponta, com penhascos só em volta e uma
  caverna para começar.
- **Árvores**: umas 1 000 árvores de enfeite, feitas pelo gerador de hoje.
  Hoje cada árvore tem a sua malha. Se 1 000 malhas diferentes pesarem ou
  demorarem demais para montar, meça também com uns 20 modelos repetidos:
  essa diferença é um resultado.
- **Insetos**: o total da opção (300 mil para começar), com as mesmas peças e
  a mesma proporção de hoje: 60 mil nas trilhas, 105 mil passeando em volta
  das câmaras e 135 mil morando nelas. Uma sugestão: repetir o desenho de
  ninhos da área 1 em blocos (por exemplo 5 × 5 blocos de uns 50 m), sem os
  penhascos entre eles.
- **Três lugares para medir**:
  - o meio da parte mais cheia, com muitas trilhas e formigas na tela;
  - a beira da área, olhando tudo de longe;
  - ao lado de uma câmara aberta, com as moradoras fora, lambendo e
    assustando as formigas.
- **Medidas**: as mesmas do passo 1, nos mesmos dois presets, mais o tempo
  para abrir, a memória e as travadas (quadros que demoram muito mais que os
  outros).
- **Variações**:
  1. 300 mil, na proporção de hoje;
  2. se a 1 ficar abaixo de 60 quadros por segundo no Média: 300 mil com mais
     insetos dentro das câmaras (10% nas trilhas, 20% passeando, 70% nas
     câmaras);
  3. se a 1 ficar bem: 500 mil e 1 milhão, na proporção de hoje.

Guarde os CSVs em `docs/dados/` (por exemplo `peso-300mil.csv`) e uma
captura de cada lugar.

## Passo 5. O resultado

1. Escreva no `docs/modo-cupinzeiro.md` uma seção nova, "Resultado do teste
   de peso (data)", com:
   - uma tabela: lugar, variação, preset, quadros por segundo (média e pior),
     tempo da placa de vídeo, triângulos, tempo de física;
   - o tempo para abrir e a memória;
   - o que mais pesou: a placa de vídeo, o processador (física, as formigas
     simuladas uma a uma) ou o carregamento.
2. Recomende ao Caio: **300 mil, 500 mil ou 1 milhão**, e em qual proporção.
3. **Quem decide é o Caio.** Depois da resposta dele, anote a decisão no
   histórico do `docs/DESIGN.md` (seção 9), como as outras.

A meta do plano é de pelo menos **60 quadros por segundo no preset Média**
nos três lugares (seção 8.3 do plano). Para comparar: a área 1 roda hoje
entre uns 130 e 180 na máquina de teste (RTX 5070, 3440×1440).

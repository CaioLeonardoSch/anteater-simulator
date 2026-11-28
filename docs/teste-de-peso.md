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

O prompt carrega o contexto das sessões na nuvem de 27 e 28/11/2026, para a
sessão local não depender de ler tudo antes de começar. Os detalhes ficam
nas seções seguintes deste roteiro.

```text
Você vai trabalhar no Anteater Simulator, o jogo do tamanduá-bandeira em Godot 4.7.2 que está neste repositório, aqui no meu computador. Eu sou o Caio. Fale comigo em português, sem termos técnicos, com atualizações curtas.

1. ATUALIZE A MAIN PRIMEIRO (aqui ela está desatualizada)
- Rode git status. Se houver mudanças minhas sem commit, me pergunte antes de mexer em qualquer coisa.
- git checkout main e git pull origin main.
- O plano que vamos testar está no PR #37 (https://github.com/CaioLeonardoSch/anteater-simulator/pull/37), da branch claude/wizardly-archimedes-a3hi6k. Se o PR já entrou na main, ele veio com o pull: confira se existe docs/teste-de-peso.md. Se ainda não entrou, traga a branch com git fetch origin claude/wizardly-archimedes-a3hi6k.
- Crie a branch de trabalho teste-de-peso: a partir da main, se o PR já entrou; se não, a partir de origin/claude/wizardly-archimedes-a3hi6k, e junte a main nela se a main tiver commits que ela não tem.

2. O QUE FOI DECIDIDO NAS SESSÕES NA NUVEM (27 e 28/11/2026)
Planejamos um segundo modo de jogo, o Cupinzeiro, no estilo dos incrementais em 1ª pessoa lançados em novembro de 2026 (SHRED A BILLION, Punch The Walls, Find The Needle, Potato Please, We March as One e Dungeonbound). O que eu decidi:
- Em Jogar, o jogador escolhe Clareira (o jogo de hoje, a área 1, que continua exatamente como está) ou Cupinzeiro (o modo novo).
- O Cupinzeiro é um mapa à parte, com uma área só, gigante, de uns 250 m de ponta a ponta, no lugar das áreas 2 a 4. Tem um começo com a cara da área 1 (mas numa área nova e maior, sem reaproveitar a clareira), uma mata densa e escura (a maior parte) e o cupinzeiro gigante, que dá para subir por dentro: 10 andares, com salas cheias de cupins e a rainha-mãe no topo.
- Meta com fim: acaba ao comer a rainha-mãe, com a vista do topo, as estatísticas e a volta ao menu. De 4 a 6 horas.
- Sem automação: tudo pela língua. Mapa aberto desde o começo; o que segura são as habilidades.
- A economia é a de hoje, sem mudanças, até testar: 10 insetos = 1 ponto, os mesmos preços e os mesmos marcos. No Cupinzeiro só cai o cadeado de "Área 2", e entram três habilidades compradas na árvore: Empinar (no lugar da Escalada, na tecla Z), Sacudir e Rasgar.
- 300 mil insetos para começar, para ver se trava. Na tela, cada inseto é um só, como hoje; só o que está fora da tela ou longe vira número ou desenho simples.
- Na mata: tronco caído, árvore oca e ninho de papelão no galho. 12 colecionáveis, só de coleção. Nos testes com amigos, nada além do bot e das estatísticas que o jogo já mostra; nada pela internet.
O plano completo está em docs/modo-cupinzeiro.md, e as decisões no histórico do docs/DESIGN.md.

3. POR QUE ESTA SESSÃO É LOCAL
As sessões na nuvem rodam num servidor sem placa de vídeo, que não mede quadros por segundo. Este computador tem placa de vídeo. Seu trabalho é medir no jogo de verdade o que o plano só supõe; é a etapa B2 do plano, feita antes das outras. Não construa o modo Cupinzeiro: nada de menu novo, mata, ninhos novos, cupinzeiro ou habilidades novas.

4. OS PASSOS (os detalhes estão em docs/teste-de-peso.md)
Faça um de cada vez e me mostre os números de cada passo antes de seguir para o próximo.
Passo 1. O jogo de hoje, para comparar. Com VSync desligado e sem limite de quadros, no preset Média e no que eu uso no dia a dia, meça três lugares da clareira: a caverna; o meio da clareira, perto do ninho do centro; e entre o ninho da rainha e a saída, onde o quadro já caiu antes. Meça o tempo do clique em Jogar até dar para andar. Rode o bot duas vezes do mesmo jeito (--start=play --autoplay --timescale=4 --physics-scale --botlog=...) para ver quanto ele varia sozinho.
Passo 2. As contas do plano, só lendo scripts/autoload/game_state.gd: a árvore inteira soma 4 190 pontos em 79 cliques de 43 nós; sem os presentes (Farejar 25, Cavar fundo 1 60 e Cavar fundo 2 120) e sem a Escalada (300), o jogador paga 3 685, uns 37 mil insetos; o cadeado de "Área 2" tem 19 cliques e 2 125 pontos; cada ninho limpo dá 20 pontos; a Cavar fundo nível 1 vem de presente no primeiro ninho limpo ou aos 3 500 insetos. Se algo estiver diferente, corrija o docs/modo-cupinzeiro.md.
Passo 3. Os tamanhos fixos da área 1 viram parâmetros, com os valores de hoje como padrão: o terreno (160 m), o chão das formigas (64 m), a altura das formigas de campo (160 m), o raio da clareira (26 m), o desenho dos ninhos e trilhas, as partes de cada ninho (20% nas trilhas, 35% passeando, 45% nas câmaras) e o total de insetos (10 mil). A tabela com os arquivos está no roteiro. Isso fica para sempre, porque o modo Cupinzeiro vai precisar, então faça direito. Depois prove que o jogo de hoje não mudou: o bot de novo (a diferença tem de caber no que ele varia sozinho), os mesmos três lugares e capturas do menu, do mapa e da árvore.
Passo 4. A área de teste e os 300 mil, atrás de uma opção nova de linha de comando (por exemplo --peso=300000). Ela pode ser descartável; o que importa são os números. Uns 250 m, com penhascos só em volta e uma caverna; umas 1 000 árvores de enfeite feitas pelo gerador de hoje (se 1 000 malhas diferentes pesarem ou demorarem para montar, meça também com uns 20 modelos repetidos); 300 mil insetos com as peças e a proporção de hoje: 60 mil nas trilhas, 105 mil passeando e 135 mil morando nas câmaras (uma sugestão: repetir o desenho de ninhos da área 1 em 5 x 5 blocos de uns 50 m). Meça três lugares: o meio da parte mais cheia; a beira, olhando tudo de longe; e ao lado de uma câmara aberta, lambendo e assustando as formigas. Meça também o tempo para abrir, a memória e as travadas. Se ficar abaixo de 60 quadros por segundo no Média, teste 300 mil com 10% nas trilhas, 20% passeando e 70% nas câmaras. Se ficar bem, teste 500 mil e 1 milhão.
Passo 5. O resultado. Escreva no docs/modo-cupinzeiro.md uma seção nova, "Resultado do teste de peso (data)", com uma tabela (lugar, variação, preset, quadros por segundo médio e pior, tempo da placa de vídeo, triângulos, tempo de física), o tempo para abrir, a memória e o que mais pesou: a placa de vídeo, o processador ou o carregamento. Recomende 300 mil, 500 mil ou 1 milhão, e em qual proporção. Quem decide sou eu; depois da minha resposta, anote a decisão no histórico do docs/DESIGN.md.
A meta do plano é pelo menos 60 quadros por segundo no preset Média nos três lugares. Pelo histórico do DESIGN.md, a área 1 roda entre uns 130 e 180 numa RTX 5070, em 3440 x 1440.

5. O QUE JÁ EXISTE PARA MEDIR
- --stats imprime, a cada segundo, os quadros por segundo, os triângulos, as chamadas de desenho, as formigas vivas e o tempo de processo e de física.
- --pose=x,z,rumo,inclinação põe o tamanduá num lugar fixo.
- --start=play, --quit-after=SEG, --captures=SEG:arquivo.png, --autoplay, --timescale, --physics-scale e --botlog=arquivo.csv estão descritos no README.
- O medidor do jogo (F3) mostra também o tempo da placa de vídeo.
Se valer a pena, crie uma opção que faça a volta de medição sozinha: ir a cada lugar, esperar uns 3 s, anotar uns 20 s, gravar num CSV e fechar. Assim cada medida se repete igual.

6. REGRAS
- Godot 4.7.2, o mesmo do .github/workflows/versao.yml. Ache o executável aqui; se não achar, me pergunte onde está.
- Sem as opções de teste, o jogo tem de ficar exatamente como hoje: a mesma jogabilidade, a mesma economia (preços, pontos e marcos) e a mesma interface. Nada pela internet.
- Git: trabalhe na branch teste-de-peso, um commit por passo, com mensagem clara em português, e envie com git push -u origin teste-de-peso. Não abra PR e não mexa na main sem eu pedir.
- Não envie os arquivos .uid soltos que o Godot cria sozinho. Se o editor só mudar a ordem das linhas ou o formato do project.godot, descarte com git checkout -- project.godot.
- Os registros vão para docs/dados/ (por exemplo peso-base-clareira.csv, bot-base-clareira-1.csv, bot-base-clareira-2.csv e peso-300mil.csv), com uma captura de cada lugar.
- Se o plugin Game Trend Skills aparecer aqui (em /plugin, como @synced), pode usar se ajudar, mas ele não é necessário para este trabalho.

Comece pelo item 1: atualizar a main.
```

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

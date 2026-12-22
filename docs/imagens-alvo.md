# Imagens-alvo da mata e do cupinzeiro

Roteiro para uma **sessão local do Claude Code**, no PC do Caio, com o MCP do
**Blender**, fazer **uma imagem da mata de galeria e uma do cupinzeiro por
dentro** antes de construir as duas no jogo. A imagem aprovada vira a
referência: a sessão que montar o lugar no Godot compara a captura do jogo com
ela.

Escrito em 22/12/2026. A ideia veio do relato do dev do *The Backwave*, que
aprova cada cena no Blender e só depois pede para o jogo ficar igual.

**Nada do jogo muda aqui**: nem código, nem texturas, nem o plano. O que vale
sobre o modo é o [`modo-cupinzeiro.md`](modo-cupinzeiro.md) (seções 7.7, 7.8 e
7.9). O que aparece neste roteiro como **proposta** ainda não foi decidido pelo
Caio; a aprovação da imagem é que decide.

## Prompt para colar na sessão local

```text
Você vai fazer duas imagens de referência para o Anteater Simulator, o jogo do tamanduá-bandeira em Godot que está neste repositório. Eu sou o Caio. Fale comigo em português, sem termos técnicos, com atualizações curtas.

Atualize a main (se houver mudanças minhas sem commit, me pergunte antes) e leia docs/imagens-alvo.md inteiro. Se o arquivo não estiver na main, ele está na branch claude/eloquent-shannon-yux76f. Leia também as seções 7.7, 7.8 e 7.9 de docs/modo-cupinzeiro.md.

Use o MCP do Blender. Siga os passos do roteiro, uma cena de cada vez, começando pela mata. Pare e me mostre o resultado em cada ponto marcado com "PARE". Só faça o cupinzeiro depois que eu aprovar a mata.

Não mude o jogo: nada de código, texturas ou configurações. Trabalhe numa branch imagens-alvo, criada a partir da main, e não abra PR sem eu pedir.

Comece pelo passo 0.
```

## Regras das imagens

- **Uma imagem que o jogo consiga alcançar.** Se ela depender de algo que o
  jogo não faz rodando ao vivo, não serve de alvo (ver "O que o jogo consegue").
- **O mesmo estilo do jogo**: animação 3D estilizada, formas arredondadas e
  silhuetas fáceis de ler. Sem realismo fotográfico. O guia e a paleta estão em
  [`prompts-ia.md`](prompts-ia.md), seção 1.
- **Relaxante, nunca assustador.** Escuro aqui é sombra fresca e aconchego. Se
  parecer jogo de terror, está errado.
- **Os insetos são o assunto.** Precisam ser vistos de relance, mesmo no
  escuro.
- **Sem interface na imagem**, e com o focinho embaixo, como no jogo.

### Câmera (igual à do jogo)

| | Valor |
|---|---|
| Altura dos olhos | 72 cm do chão |
| Abertura | 78° **na vertical** (no Blender: *Sensor Fit* em *Vertical* e *Field of View* de 78°) |
| Tamanho | 1600 × 900 |
| Desfoque de fundo | nenhum |

É uma câmera baixa e bem aberta. As coisas de perto crescem e as de longe
encolhem muito: componha sempre olhando por ela.

### Tamanhos

| Coisa | Tamanho |
|---|---|
| Formiga operária | 15 cm de comprimento |
| Rainha dos formigueiros | 44 cm |
| Focinho em 1ª pessoa | 62 cm, a ponta aparece no centro, embaixo |
| Tronco caído do jogo de hoje | 3,6 m de comprimento |
| Árvores do jogo de hoje | 4,5 a 6,5 m de altura |
| Árvores da mata | 8 a 14 m (**proposta**) |
| Cupim operário | uns 12 cm, corpo claro e sem folha (**proposta**) |

### Luz de fora

É sempre o mesmo fim de tarde. Valores do jogo (`_apply_day` em
`scripts/world/world.gd`):

| | Valor no Godot | Em hexadecimal |
|---|---|---|
| Altura do sol | 17° acima do horizonte | |
| Cor do sol | `(1.0, 0.78, 0.56)` | `#FFC78F` |
| Céu perto do horizonte | `(1.0, 0.70, 0.45)` | `#FFB373` |
| Névoa | `(0.86, 0.66, 0.52)` | `#DBA885` |

Digite os valores hexadecimais no campo **Hex** do Blender, que faz a conversão
de cor sozinho. Não copie os números do Godot nos campos R, G e B: a escala é
outra, e a cor sai lavada.

### O que o jogo consegue

| Pode usar na imagem | Evite |
|---|---|
| Um sol só, com sombra | Várias luzes fortes com sombra |
| Raios de luz visíveis no ar, poucos e largos | Fumaça ou névoa com desenho detalhado |
| Pontos que brilham (vaga-lumes, larvas) com um halo suave | Cada ponto iluminando de verdade tudo em volta |
| Umas 2 ou 3 luzes suaves, sem sombra, para o clarão verde | Luz que só aparece certa depois de rebater muitas vezes |
| Escuro embaixo das copas, em manchas grandes | A sombra exata de cada folha no chão |
| Uns 20 modelos de árvore repetidos e girados | Cada árvore única |
| Pouca folhagem perto, massa de folhas ao longe | Mata cheia de plantas detalhadas até o fundo |

No Cycles, limite os rebatimentos de luz a 2. A imagem fica mais perto do que
o jogo mostra.

## Cena 1: a mata de galeria

**Em uma frase:** sair do campo dourado e entrar numa sombra verde e fresca,
onde poucos raios de sol mostram o caminho até os insetos.

**O que você vê:** o tamanduá acabou de entrar na mata e olha ao longo do
córrego.

| Plano | O que tem |
|---|---|
| Perto, embaixo | O focinho; o chão de folhas secas; algumas formigas a 1 ou 2 m, grandes e nítidas |
| Meio, à esquerda | Um **tronco caído** com serragem clara no pé e formigas entrando e saindo |
| Meio, à direita | A **árvore oca**: uma fila de formigas subindo o tronco e dois buracos com terra fresca na borda, um a uns 1,5 m e outro a uns 2,5 m |
| Alto, à direita | Um **ninho de papelão**: uma bola escura e enrugada num galho, recortada contra uma abertura clara |
| Meio, no centro | O **córrego**, estreito e raso, que leva o olho para o fundo |
| Fundo | Troncos cada vez mais claros e azulados; uma abertura pequena por onde se vê a ponta do cupinzeiro gigante contra o céu |

**Luz**
- As copas fecham por cima. A sombra é verde-azulada, fresca, e nunca preta:
  no canto mais escuro ainda se vê o desenho das coisas.
- De 3 a 5 raios de sol, baixos e inclinados, dourados. Um bate no tronco
  caído, outro na fila da árvore oca. **O raio aponta o que se come.**
- Poucos vaga-lumes, só nas partes escuras.

**Cores (proposta)**

| Uso | Cor |
|---|---|
| Sombra funda | `#1E2A24` |
| Folhas na sombra | `#3A5230` |
| Folhas com o sol atrás | `#9DB04A` |
| Chão de folhas secas | `#5E4A30` |
| Casca | `#5A4636` |
| Raio de sol | `#FFC78F` |
| Formigas | `#6B2412`, com um brilho claro nas costas |
| Vaga-lumes | `#D9FF59` |

**Erros a evitar:** mata tropical de cinema, com cipós e folhas gigantes (é
cerrado: troncos finos e tortos); tudo verde da mesma cor; formigas escuras em
cima de chão escuro, sem luz atrás.

## Cena 2: o cupinzeiro por dentro

**Em uma frase:** uma catedral de barro, morna e viva, com o sol entrando por
uma janela e luzinhas verdes no fundo.

**O que você vê:** uma sala de um andar baixo. O tamanduá está encostado na
parede do lado da chaminé, olhando para fora. É a sala comum, que serve de base
para as outras; os temas de cada andar vêm depois.

O plano diz como o andar é montado: a chaminé no meio, um anel de salas em
volta e a rampa rente à parede de fora. Então o sol entra pela **janela da
parede de fora, atravessa a rampa e passa pela porta da sala**.

| Plano | O que tem |
|---|---|
| Perto, embaixo | O focinho; o chão de barro pisado; cupins claros a 1 ou 2 m |
| Meio | O chão cheio de cupins, uns 300 na imagem, com caminhos vazios entre os grupos |
| Paredes | Buracos redondos de onde saem cupins, alguns subindo pela parede; sulcos e marcas de barro moldado |
| Fundo, no centro | A **porta** em arco irregular; por ela, a rampa subindo e a janela com um pedaço do céu e da mata lá embaixo |
| Lados e teto | O teto em cúpula, com colunas de barro; nos cantos, as **larvas**: pontinhos verdes em grupos |

**Medidas da sala (proposta):** uns 7 m de largura, 12 m de fundo e 4,5 m de
altura. Cabem 10 dessas no anel do andar 1 e sobra espessura para o piso (cada
andar tem uns 6 m). Do tamanho do tamanduá, ela parece um salão.

**Luz**
- Um facho de sol só, largo, da porta até o meio do chão, com poeira no ar. Os
  cupins que passam por ele acendem.
- O barro em volta devolve uma luz alaranjada fraca, que mostra o teto.
- O verde das larvas fica nos cantos e **não disputa** com o sol: de relance, a
  imagem é laranja com pontos verdes.

**Cores (proposta)**

| Uso | Cor |
|---|---|
| Barro no sol | `#B5603A` |
| Barro na meia-luz | `#7A4630` |
| Sombra funda | `#2E1B17` |
| Facho de sol | `#FFC78F` |
| Cupins | `#E9D3A6`, cabeça `#B9742F` |
| Larvas | `#7DFF6A` |

**Erros a evitar:** caverna de pedra (é barro moldado por bichos, sem quinas);
colmeia de abelha com hexágonos; ninho de alienígena, com gosma ou cara
úmida; verde demais.

## Os passos

**0. Acertar as cores com o jogo.**
1. Tire capturas novas do jogo, porque algumas de `docs/screenshots/` são de
   antes das texturas:

   ```bash
   godot --path . res://tools/fotos_texturas.tscn -- --start=play --fotos=C:/fotos/alvo --so=mata,mata_chao,cupinzeiro,formigas,focinho_sol
   ```

2. No Blender, monte um teste simples: um chão com `assets/textures/folhico/cor.png`,
   uma parede com `assets/textures/barro/cor.png` e o sol da tabela. Compare com
   as capturas e escolha a visualização de cor (*View Transform*) mais parecida.
   Comece por *Filmic*, que é a família que o jogo usa; o padrão do Blender
   (*AgX*) apaga as cores quentes. Anote a escolha no fim deste arquivo.

**1. A mata em massinha.** Formas simples, sem textura, com a câmera certa e
os tamanhos certos. **PARE**: o Caio aprova o enquadramento.

**2. Três luzes.** A mesma cena, três versões pequenas (800 × 450): a sombra
mais clara, a do roteiro e a mais escura. **PARE**: o Caio escolhe uma, ou
mistura.

**3. A imagem final da mata**, em 1600 × 900, com as texturas que já existem em
`assets/textures/` (`folhico`, `casca`) e as que faltarem feitas no Blender.
Antes de mostrar, faça os testes de leitura abaixo. **PARE**: o Caio aprova ou
pede ajustes. Mude uma coisa por vez e mostre antes e depois lado a lado.

**4. O cupinzeiro**, repetindo os passos 1 a 3 (texturas `barro` e `cava`).

**5. Registrar.** Só depois das duas aprovadas:
- preencha a tabela do fim deste arquivo;
- ponha uma linha para cada cena no histórico do [`DESIGN.md`](DESIGN.md), com
  as cores e medidas que ficaram;
- se a imagem aprovada mudou algo do plano (por exemplo, o tamanho da sala),
  corrija o [`modo-cupinzeiro.md`](modo-cupinzeiro.md).

### Testes de leitura (antes de mostrar a imagem final)

1. **Pequena**: reduza para 320 px de largura. Ainda dá para ver onde estão os
   insetos e para onde ir?
2. **Sem cor**: em preto e branco, os insetos se separam do chão?
3. **Sem luz especial**: tire os raios e os brilhos. A cena ainda se lê? No
   preset Baixa eles podem estar desligados.
4. **Ao lado do jogo**: ponha a imagem junto de uma captura de hoje. Parece o
   mesmo jogo?

## O que guardar

| Arquivo | Onde |
|---|---|
| As imagens finais | `docs/alvos/mata.png` e `docs/alvos/cupinzeiro.png` |
| As três luzes de cada cena | `docs/alvos/mata-luzes.jpg` e `docs/alvos/cupinzeiro-luzes.jpg`, lado a lado |
| Os scripts que montam as cenas | `tools/blender_alvo_mata.py` e `tools/blender_alvo_cupinzeiro.py`, como os outros `tools/blender_*.py` |
| Os arquivos `.blend` | **fora do repositório**, numa pasta do PC (são pesados; o script refaz a cena) |

Um commit por cena aprovada, com mensagem em português:
`git push -u origin imagens-alvo`. `docs/` e `tools/` já ficam fora da versão
que vai para os jogadores.

## Depois: como o jogo usa a imagem

Isto é para as etapas B3, B5 e B6 do plano, e não para esta sessão:

1. Monte o lugar no jogo e ponha a câmera na mesma posição da imagem.
2. Tire a captura e compare lado a lado: primeiro o claro e escuro, depois as
   cores, e só no fim os detalhes.
3. Pare quando o clima for o mesmo. **Não precisa ficar idêntico**, e o
   desempenho vence a imagem: pelo menos 60 quadros por segundo no Média.

## Andamento

| O quê | Situação |
|---|---|
| Visualização de cor escolhida no Blender | a fazer |
| Mata de galeria | a fazer |
| Cupinzeiro por dentro | a fazer |

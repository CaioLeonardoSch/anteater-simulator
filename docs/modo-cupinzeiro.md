# O modo Cupinzeiro: uma área gigante (plano de desenvolvimento)

Escrito em 27 e 28/11/2026, a partir do pedido do Caio e das respostas dele
nesses dois dias. **Nada disto está feito ainda.**

**São dois modos no mesmo jogo.** No menu, ao clicar em **Jogar**, você
escolhe:

- **Clareira**: o jogo de hoje (a área 1), como está. Nada muda nele.
- **Cupinzeiro**: o modo novo, num mapa à parte, com **uma área só, gigante**:
  um campo com cara de área 1, uma mata densa e escura e o cupinzeiro
  gigante, que dá para subir por dentro. Ele fica no lugar das áreas 2 a 4.

Sobre o modo Clareira, vale o [`DESIGN.md`](DESIGN.md); sobre o modo
Cupinzeiro, vale este arquivo. Números marcados como **estimativa** são
contas feitas aqui, sem medir.

---

## 1. Resumo: a recomendação primeiro

- **Primeiro, o teste de peso**: a área nova, de uns 250 m, ainda simples,
  com **300 mil insetos** andando como no jogo de hoje. Na mesma proporção da
  área 1, seriam umas 165 mil andando ao mesmo tempo, 30 vezes o de hoje. O
  número final (300 mil, 500 mil ou 1 milhão) sai desse teste. **Feito em
  28/11/2026** (seção 15); em 29/11 o Caio decidiu ficar em **300 mil**, na
  proporção 10/20/70.
- **A economia é a de hoje**, que ainda não foi testada: os mesmos preços, os
  mesmos marcos e 10 insetos = 1 ponto. No modo Cupinzeiro só cai o cadeado de
  "Área 2", e entram os três gestos que a mata pede (Empinar, Sacudir e
  Rasgar), comprados na árvore. Nada mais muda antes dos testes.
- **Na tela, cada inseto é um só**, como hoje. Só o que está fora da tela ou
  longe vira número ou desenho simples, como as moradoras das câmaras fechadas
  e as formigas de longe já são hoje.
- **Um aviso, para o teste confirmar**: somando todos os cliques, a árvore de
  hoje custa 4 190 pontos; tirando os presentes e a Escalada, o jogador paga
  3 685, uns 37 mil insetos. Com 300 mil, dá para comprar tudo com uns 12% a
  14% comidos (contando os três nós novos), e a força máxima chega cedo. Pelas minhas contas, 300 mil insetos
  duram umas **2 a 3 horas** com a economia de hoje, abaixo das 4 a 6 horas
  desejadas (estimativa). O Caio decidiu testar assim e decidir depois.
- **A ordem**: o menu com os dois modos, o teste de peso, uma fatia jogável
  de 30 minutos (campo, um ninho de cada tipo da mata e um andar do
  cupinzeiro), e só então a área inteira (seção 9).

---

## 2. O que o Caio decidiu

| Data | Assunto | Decidido |
|---|---|---|
| 27/11 | Onde fica | Um modo novo, escolhido em **Jogar**, ao lado do jogo de hoje |
| 27/11 | O mapa | Um começo com cara de área 1, uma mata densa e escura (a maior parte) e o cupinzeiro gigante |
| 27/11 | O fim | **Meta com fim**: acaba ao comer o último cupim do cupinzeiro (a rainha-mãe) |
| 27/11 | Automação | **Nenhuma**: tudo pela língua; as habilidades só deixam o tamanduá mais rápido e mais forte |
| 27/11 | "Tudo disponível" | **Mapa aberto desde o começo, trava por força**: os ninhos maiores e as salas pedem níveis mais altos |
| 27/11 | O ciclo | "Lamber insetos para ganhar pontos, comprar níveis que multiplicam quanto cada lambida e cada cavada rendem, e com isso abrir ninhos cada vez mais duros (árvores, troncos, salas do cupinzeiro) até comer o último cupim do cupinzeiro gigante." |
| 27/11 | Duração | **4 a 6 horas** até o fim |
| 27/11 | Andares do cupinzeiro | **Sobem a torre**; no topo, a sala da rainha-mãe, com a vista do cerrado |
| 27/11 | Ninhos no alto das árvores | **Empinar e derrubar**: o tamanduá fica em pé nas patas de trás para lamber até uns 2,5 m, e as garras rasgam troncos ou sacodem a árvore para as formigas caírem. Sem escalada |
| 27/11 | As áreas 2 a 4 | O modo Cupinzeiro as substitui: é um mapa novo, à parte |
| 27/11 | Tamanho | **Uns 250 m** de ponta a ponta |
| 27/11 | Insetos na tela | **Cada um é um só**; juntar em número só o que não está na tela e o que está longe |
| 28/11 | Os dois modos | O jogo de hoje se mantém; em **Jogar**, escolhe-se **Clareira** (o de hoje) ou **Cupinzeiro** (o novo) |
| 28/11 | Quantos insetos | **300 mil para começar**, para ver se não trava tudo |
| 29/11 | Quantos insetos, depois do teste de peso | **300 mil**, na proporção **10/20/70**: 10% nas trilhas, 20% passeando e 70% morando nas câmaras (seção 15) |
| 28/11 | Economia | **A de hoje, sem mudanças**, até testar. Os marcos ficam iguais; só cai o cadeado de "Área 2". Quando a árvore acabar, testar assim e decidir depois |
| 28/11 | Gestos novos | Empinar, Sacudir e Rasgar **comprados na árvore**, com preços no estilo dos de hoje; o Empinar entra no lugar da Escalada |
| 28/11 | O começo | **Uma área nova e maior**; a clareira da área 1 não é reaproveitada |
| 28/11 | Ninhos da mata | **Tronco caído, árvore oca e ninho de papelão no galho** (a correição fica de fora) |
| 28/11 | Colecionáveis | **12, só coleção** (sem bônus) |
| 28/11 | Depois do fim | **Termina ali**: a vista do topo, as estatísticas e a volta ao menu, como o fim da demo |
| 28/11 | Testes com amigos | **Nada a mais**: só o bot e as estatísticas que o jogo já mostra; nada pela internet |
| 27/11 | Referências | SHRED A BILLION, Punch The Walls, Find The Needle, Potato Please, We March as One e Dungeonbound |

---

## 3. Premissas (o que este plano supõe)

1. **Mesmo motor e mesmo estilo**: Godot 4.7 (Forward+), 3D estilizado, 1ª
   pessoa, interface Constelação, os mesmos controles e a mesma história (o
   tamanduá acorda numa caverna, vê o cupinzeiro gigante e a barriga ronca).
2. **O modo Clareira não pode quebrar**: ele fica no jogo para sempre, então
   tudo o que os dois modos dividem é testado nos dois.
3. **PC (Steam)**, Windows e Mac, teclado e mouse ou controle; o jogo custa
   até R$ 20; sem anúncios e sem compras dentro do jogo; **nada vai pela
   internet** (decisão de 11/11/2026).
4. O código continua sendo escrito em sessões do Claude Code, medido com o
   bot (`--autoplay`, `--botlog`) e com capturas. Modelos e texturas
   continuam feitos por código, com os modelos de IA opcionais.
5. **Medir quadros por segundo pede uma placa de vídeo**: o servidor das
   sessões não tem, então o teste de peso roda no PC do Caio.

---

## 4. Objetivo e o que os testes medem

**Hipótese:** comer em 1ª pessoa numa área gigante que se abre pela força,
com centenas de milhares de insetos andando, prende uma pessoa por 4 a 6
horas sem automação.

| Medida | Meta | Sinal de problema | De onde vem a meta |
|---|---|---|---|
| Peso (teste de peso) | pelo menos 60 quadros por segundo no preset Média, com os 300 mil | menos de 45, ou travadas | seção 8.3 |
| Primeira compra | antes de 1 min | depois de 2 min | [`pesquisa-habilidades.md`](pesquisa-habilidades.md), seção 3 |
| Tempo entre compras | 40–60 s na 1ª hora | 3 min sem nada para comprar nem para abrir | seção 11 da pesquisa (área 1) |
| Quando a árvore acaba | anotar o minuto e o que o jogador sentiu | (é o aviso da seção 7.6) | decisão do Caio: testar assim |
| Fatia jogável | 2 de 3 pessoas querem continuar depois de 30 min | 2 de 3 param antes de 20 min | o teste do [`PLANO.md`](PLANO.md) |
| Jogo inteiro | mediana de 4–6 h até o fim | menos de 3 h ou mais de 8 h | decisão do Caio |

Se a fatia jogável não prender, o ciclo é refeito antes de fazer o resto da
área.

---

## 5. O que fica de fora (de propósito)

As sessões que forem construir **não** devem fazer:

- **mudanças na economia** (preços, pontos por inseto, marcos, níveis novos)
  antes dos testes; os únicos nós novos são Empinar, Sacudir e Rasgar;
- automação de qualquer tipo (ajudantes, bichos que comem sozinhos,
  progresso com o jogo fechado);
- renascimento ou prestígio;
- mais de uma área, passagens fechadas por tronco, telas de carregamento;
- escalada de árvore (fica o Empinar);
- a correição;
- bônus nos colecionáveis;
- continuar jogando depois do fim;
- multijogador, anúncios, loja, moeda paga e qualquer coisa pela internet;
- dia e noite: continua o mesmo fim de tarde (dentro da mata e do cupinzeiro
  a luz muda; o céu não);
- mudanças no modo Clareira além do menu e dos parâmetros da seção 8.1.

---

## 6. O que os jogos de referência ensinam

Números de novembro de 2026; preços e análises mudam.

| Jogo | O que é | O que levar | O que não levar |
|---|---|---|---|
| **SHRED A BILLION** (ImSoTiredStudio, 24/11/2026, US$ 6,99, 97% de 1 484 análises) | Pegar notas com a mão, depois com um balde, depois com um aspirador que faz um redemoinho, e jogar no triturador. Mais de 100 melhorias e uma árvore de habilidades; números até trilhões; um cofre de 5 níveis para baixo, com buracos para cavar; no fim, uma chave dourada abre uma porta enorme (Steam, nov 2026; Game*Spark, nov 2026) | A meta grande e com fim; as ferramentas que trocam o gesto; os andares; o fim escondido | Os drones (até 16: é a automação dele) e o jogo em grupo |
| **Punch The Walls** (BoomGames, 06/11/2026, US$ 2,99, 89% de 727) | Socar paredes de concreto, que viram cubos; aspirar e triturar por dinheiro. Socos mais fortes, mais largos e mais rápidos, aspirador maior, explosivos; 8 tipos de rocha, cada um mais duro; ouro, relógios e coroas dentro das paredes; fugir é o fim (Steam e iXBT, nov 2026) | A dureza do material como trava (a "trava por força"); "de poucos por golpe a centenas de uma vez"; tesouros dentro das paredes. É o mais parecido com a escolha de não ter automação | O mapa sorteado a cada jogo |
| **Find The Needle** (Needless Games, 06/11/2026, 849 de 1 023 análises positivas, mediana de 11 h) | Achar uma agulha num palheiro de uns 6 milhões de fios, cavando à mão, e depois com esteiras e máquinas (Wasdland e iXBT, nov 2026; as fontes divergem sobre ser acesso antecipado) | A busca num volume enorme (o papel do Faro); a prova de que as pessoas ficam muitas horas num gesto simples | A fábrica |
| **Potato Please** (Golden Horn Studios, 03/11/2026, 91% de 4 260) | Descascar batata à mão, fino, para não desperdiçar; depois ferramentas e máquinas (games.gg, nov 2026) | O capricho no gesto manual: o prazer está em fazer bem feito | As máquinas |
| **We March as One** (dux, 13/11/2026, sem análises ainda) | Auto-batalha incremental em que cada soldado de um exército enorme é simulado (Deku Deals, nov 2026) | Ver uma massa enorme se mexendo, cada um sozinho (as salas cheias de cupins) | A batalha automática |
| **Dungeonbound** (louidev) | Pela ficha de uma loja, um incremental de masmorra em 1ª pessoa, com 5 ambientes diferentes. A página não abriu: **não verificado** | Se se confirmar: cada andar com cara própria | O combate |

O padrão dos quatro primeiros: **um gesto à mão, em 1ª pessoa, que passa de
1 por vez a centenas de uma vez; ferramentas que mudam o gesto; preço
baixo.** Os três primeiros também têm um espaço finito para esvaziar e um fim
escondido (a porta do cofre, a fuga, a agulha). O SHRED, o Find The Needle e
o Potato Please têm automação (drones, esteiras, máquinas); o modo
Cupinzeiro não tem, como o Punch The Walls.

---

## 7. O modo, com regras e números

### 7.1 A meta e o fim

- **300 mil insetos**, na proporção 10/20/70 (10% nas trilhas, 20% passeando
  e 70% morando nas câmaras), decidido depois do teste de peso (seção 15).
- **O fim** chega ao comer a rainha-mãe, no topo do cupinzeiro, que só fica
  exposta quando o cupinzeiro está todo limpo (como a rainha da área 1, que
  só sai depois da corte). O campo e a mata não precisam estar limpos.
- **Termina ali**: a câmera olha o cerrado lá de cima, no fim de tarde, e
  vêm as estatísticas e a volta ao menu, como no fim da demo.
- **A conta é a de hoje**: cada inseto comido conta 1, e 10 insetos valem 1
  ponto (uns 30 mil pontos ao todo). Conferir na B1 se "300 000" cabe no
  medalhão; se não couber, a forma curta ("300 mil").

### 7.2 As três zonas (estimativas, para 300 mil)

| Zona | Como é | Insetos | Tempo de uma pessoa | Gestos que estreiam |
|---|---|---|---|---|
| **1. Cerrado aberto** (o começo) | Uma área nova, com a cara da área 1: capim, formigueiros de saúva, trilhas, arbustos; o tamanduá acorda numa caverna e vê o cupinzeiro por cima da mata | ~15 mil | 0:00 – 0:25 | Lamber, Lambida Rápida, Bocado, Cavar, Olheiro, Farejar |
| **2. Mata de galeria** (a maior) | Mata fechada e escura ao longo de um córrego, com umas 1 000 árvores: a maioria sem nada, umas 25 cheias de insetos; troncos caídos | ~75 mil | 0:25 – 1:35 | Empinar, Sacudir, Rasgar |
| **3. Campo de murundus e o cupinzeiro gigante** | Campo com montinhos de cupim em volta do cupinzeiro; 10 andares por dentro | ~210 mil | 1:35 – 2:30 | Cavar fundo, Terremoto |

"Mata de galeria" e "campo de murundus" são paisagens de verdade do cerrado:
a mata fechada que acompanha os córregos e o campo pontilhado de montes de
terra. Dão um motivo para a mata ser densa e para haver cupinzeiros em volta
do gigante.

**Por que dá 2h30 e não 4 a 6 horas** (estimativa): com a economia de hoje,
a árvore inteira se compra com uns 40 mil insetos, e a língua chega ao
máximo dela (40 insetos por lambida, 4,4 lambidas por segundo) ainda na mata.
Daí em diante o tamanduá come o resto no mesmo ritmo. O teste mostra se é
isso mesmo; as saídas (mais insetos, se o peso deixar, ou outra economia)
ficam para depois dele (seção 13).

### 7.3 Na tela, cada inseto é um só

- **Na tela e perto, cada inseto anda sozinho**, como hoje: nas trilhas, em
  volta das câmaras, subindo os troncos, caindo da árvore sacudida, enchendo
  as salas do cupinzeiro.
- **Fora da tela ou longe, vira número ou desenho simples.** É o que o jogo
  já faz: as moradoras das câmaras fechadas só existem como um número até a
  câmara abrir; as formigas de campo de longe usam malhas de 30 e 12
  triângulos; e as que estão a mais de 95 m não são desenhadas. O trabalho
  novo é fazer isso valer para uma área 5 vezes mais larga e para os cupins.
- **Quantos andam ao mesmo tempo**: na área 1, dos 10 mil, 20% andam nas
  trilhas, 35% passeiam em volta das câmaras e 45% moram nelas. Com 300 mil
  na mesma proporção: 60 mil nas trilhas, 105 mil passeando e 135 mil nas
  câmaras. **É isso que o teste de peso mede.** Se pesar, a primeira saída é
  pôr mais insetos dentro das câmaras e menos andando.
- **Sala cheia**: uma sala do cupinzeiro mostra no máximo uns 2 a 3 mil
  cupins de cada vez (a medir). Os outros saem dos buracos das paredes
  conforme você come, como o túnel das câmaras de hoje (até 40 à vista; o
  resto sai conforme você come).
- **O ninho de papelão** que cai da árvore racha no chão e vira uma câmara
  aberta: os insetos saem dele aos poucos.

### 7.4 Os gestos

As habilidades de hoje, mais três. Cada uma muda o gesto, como as ferramentas
do Punch The Walls.

| Gesto | O que muda | Habilidade | Quando (estimativa) |
|---|---|---|---|
| Lamber | 1 inseto por clique | desde o começo | 0:00 |
| Lambida Rápida | segurar o botão | a de hoje | ~0:01 |
| Bocado | vários por lambida (até 40) | a de hoje, com os níveis que eram de "Área 2" | ~0:03 |
| Cavar | abre as câmaras pequenas | a de hoje | ~0:08 |
| Olheiro | a língua entra no buraco e puxa os escondidos (formigueiro, oco de árvore) | a de hoje | ~0:12 |
| **Empinar** | em pé nas patas de trás: lambe até 1,5 → 2,0 → 2,5 m | **nova**, no lugar da Escalada | ~0:30 |
| **Sacudir** | as garras batem no tronco: as formigas caem como chuva, e os ninhos de papelão despencam | **nova**, nas Garras | ~0:45 |
| **Rasgar** | abre os troncos caídos em pedaços (cada pedaço é uma câmara) | **nova**, nas Garras | ~0:55 |
| Cavar fundo | abre as câmaras grandes e as salas; o nível 2, a sala da rainha-mãe | a de hoje (presentes dos marcos) | ~0:15 e no fim |
| Terremoto | o pulo que puxa as tontas (o Tremor nível 3) | a de hoje, que era de "Área 2" | ~1:30 |

O tamanduá-bandeira de verdade empina nas patas de trás, apoiado na cauda, e
rasga cupinzeiros e madeira podre com as garras.

### 7.5 O que abre o quê (a trava por força)

A área inteira está aberta desde o começo. O que segura são as habilidades:

| O que fecha | Onde | Abre com |
|---|---|---|
| câmara pequena | formigueiros do campo, murundus | Cavar |
| câmara grande | formigueiros grandes; as salas do cupinzeiro | Cavar fundo nível 1 |
| a sala da rainha-mãe | o topo do cupinzeiro | Cavar fundo nível 2 |
| tronco caído | a mata | Rasgar |
| buracos altos da árvore oca | a mata | Empinar (1,5, 2 e 2,5 m) |
| ninho de papelão no galho | a mata | Sacudir |

Com os marcos de hoje, a **Cavar fundo nível 1 vem de presente** no primeiro
ninho limpo, ou aos 3 500 insetos, o que chegar primeiro: no modo
Cupinzeiro, isso acontece nos primeiros minutos. Então as salas do
cupinzeiro abrem cedo, e o que segura a subida é o tempo de comer cada andar
e o descanso das garras. Fica assim no teste (decisão de 28/11); se ficar
fácil demais, mais degraus de força são uma das saídas para depois.

### 7.6 A economia: a de hoje

- **Igual ao modo Clareira**: 10 insetos = 1 ponto; os mesmos preços; os
  mesmos 8 marcos (200, 1 000, 3 500, 6 000 e 8 000 insetos, a primeira
  câmara, o primeiro ninho limpo e quando só falta a rainha, que no modo
  Cupinzeiro é quando só falta a sala da rainha-mãe); os mesmos presentes
  (Farejar, Cavar fundo 1 e 2); o bônus de 20 pontos por ninho limpo;
  redistribuir de graça.
- **O que muda no modo Cupinzeiro**: cai o cadeado de "Área 2" (Bocado 3 e 4,
  Destreza 3, Comprimento 2, Mira 3, Olheiro 3, Tremor 2 e 3, Rapidez 2,
  Corrida 3 e Fôlego 2), e entram Empinar, Sacudir e Rasgar.
- **Os preços dos três nós novos** seguem o estilo dos de hoje (os níveis de
  "Área 2" custam de 40 a 300 por clique). A proposta vem na B0, para o Caio
  aprovar.
- **O aviso**: somando todos os cliques, a árvore de hoje custa 4 190 pontos.
  Os presentes (Farejar 25, Cavar fundo 1 60 e Cavar fundo 2 120) não se
  pagam, e a Escalada (300) sai do modo Cupinzeiro: o jogador paga 3 685
  pontos, uns 37 mil insetos, mais os três nós novos. Com 300 mil, a árvore
  acaba com uns 12% a 14% comidos. O teste anota quando isso acontece e se
  incomoda (seção 4).
- **Conferido no jogo em 28/11/2026** (`game_state.gd`, passo 2 do teste de
  peso): os 43 nós somam 79 cliques e 4 190 pontos; sem os presentes e a
  Escalada, 3 685. O cadeado de "Área 2" trava 19 cliques (2 125 pontos), de
  40 a 300 cada. 10 insetos por ponto e 20 pontos por ninho limpo. Tudo bate
  com esta seção; nada foi corrigido.

### 7.7 Os ninhos (estimativas, para 300 mil)

Espécies com base na vida real.

| Ninho | Zona | Quantos | Insetos em cada | Como se come | Peças de hoje que servem |
|---|---|---|---|---|---|
| Formigueiro de saúva | 1 | ~8 | 1 mil a 3 mil | trilhas, passeio e câmaras, como na área 1 | `nest.gd`, `colony.gd`, `ant_field.gd` |
| Tronco caído (formiga-carpinteira) | 2 | ~15 | 1 500 a 3 mil | Rasgar abre o tronco em pedaços; serragem no chão denuncia o ninho | câmaras, a terra ao cavar (`dirt_fx.gd`), as lascas do tronco da saída |
| Árvore oca (formiga de embaúba) | 2 | ~15 | 1 mil a 2 500 | uma fila sobe o tronco; Olheiro nos buracos (Empinar para os altos); Sacudir derruba as de fora | a subida no tronco (`ant_ground.gd`), o Olheiro |
| Ninho de papelão no galho (formiga ou cupim de árvore) | 2 | ~10 | 1 500 a 3 mil | Sacudir derruba; no chão ele racha e vira uma câmara aberta | a câmara aberta |
| Murundu (cupinzeiro pequeno) | 3 | ~6 | 2 mil a 4 mil | Cavar abre; os cupins saem das galerias | `nest.gd` |
| Sala do cupinzeiro gigante | 3 | ~55 | de uns 800 (andar 1) a uns 35 mil (a sala da rainha-mãe) | entrar e comer à vontade; os cupins enchem o chão e as paredes e saem dos buracos | a câmara aberta |
| Rainha-mãe | 3 | 1 | vale muito, como a rainha de hoje (a definir) | a última; é o fim | a rainha da área 1 |

### 7.8 O cupinzeiro gigante

- **Tamanho** (estimativa): uns 50 m de largura na base e 60 m de altura,
  com 10 andares de uns 6 m. Os olhos do tamanduá ficam a 72 cm do chão:
  cada andar parece enorme.
- **Por dentro**: uma chaminé no meio (como a que alguns cupins de verdade
  fazem, para ventilar), uma rampa em espiral rente à parede de fora e um
  anel de salas em volta da chaminé. O andar 1 tem umas 10 salas; o andar 10,
  só a da rainha-mãe; umas 55 salas ao todo. Cada andar guarda umas 1,17 vez
  os cupins do anterior: uns 8 mil no andar 1 e uns 35 mil no 10.
- **Janelas e varandas** na parede de fora, para ver a mata e o campo lá
  embaixo: ajudam a não se perder e a sentir a altura.
- **Descer rápido**: pular na chaminé e escorregar até o chão, sem dano, como
  em todo o jogo.
- **Luz**: a do fim de tarde entra pelas janelas. Mais para dentro, larvas de
  um besouro que brilha (parente dos vaga-lumes) acendem pontos verdes nas
  paredes. Isso existe no cerrado: no Parque Nacional das Emas, larvas do
  besouro *Pyrearinus termitilluminans* vivem em cupinzeiros e acendem luzes
  verdes para atrair presas (FAPESP, jan 2024). Por fora, o cupinzeiro também
  pode pontilhar de verde visto de longe.
- **Um tema por andar**, para não repetir: galerias de terra; depósito de
  capim (cupins guardam capim seco); berçário (ovos e ninfas); andar dos
  soldados; chaminés; andar das larvas que brilham; câmara dos alados
  (prontos para a revoada); varandas ao vento; antecâmara; a sala da
  rainha-mãe.
- **No topo**, a rainha-mãe. Na natureza a câmara real fica no meio do
  monte, e não no topo; aqui é licença do jogo, pela vista.
- **Por fora**, ele continua lendo como cupinzeiro de longe (as caneluras de
  chuva, a ponta fina e as torres menores do `giant_mound.gd` de hoje, que é
  só cenário e não serve para andar).

### 7.9 A mata densa e escura

- **Densidade** (estimativa): umas 1 000 árvores e uns 40 troncos caídos.
  Só umas 25 árvores e uns 15 troncos têm insetos; o resto é só cenário.
- **Como reconhecer uma árvore-ninho**: uma fila de formigas subindo o
  tronco, serragem no pé, buracos com terra fresca, bolas escuras de papelão
  nos galhos.
- **Escuridão**: as copas fecham por cima, e a luz baixa do fim de tarde entra
  em raios. O chão é de folhas secas (a textura `folhico` já existe), com
  vaga-lumes (já existem) e as larvas que brilham. O Faro ganha importância:
  a mata escura é onde ele mais ajuda.
- **Leitura**: as formigas precisam continuar visíveis no escuro (o contorno
  que a mira já usa, o Faro, os raios de luz). Testar nos presets Baixa e Média.

### 7.10 Controles e sensação

- **Comandos novos** (todos trocáveis em Configurações → Controles):
  Empinar = segurar `Z` (controle: `LB`; o `C` abre a Coleção desde
  23/11/2026). Sacudir e Rasgar usam o mesmo `E`
  do Cavar, mirando no tronco.
- **Mão cansada**: horas segurando o botão cansam. A Lambida Rápida ganha a
  opção "apertar uma vez", como Correr e Cavar já têm (é uma opção de
  controle, não muda a economia).
- **O que precisa ser gostoso** (a lista de capricho):
  - a sala cheia de cupins esvaziando enquanto a língua passa;
  - a chuva de formigas ao sacudir, com o barulhinho delas caindo nas folhas;
  - o tronco abrindo em lascas e o ninho de papelão despencando e rachando;
  - as salas do andar acendendo em verde no mapa quando ficam limpas;
  - a vista do topo, no fim.

### 7.11 Colecionáveis

12 colecionáveis, só para a coleção (sem bônus), achados como hoje: chegar
perto e olhar. Como a coleção é de cada jogo salvo (desde 23/11/2026), um
jogo do Cupinzeiro mostra os 12 dele na aba Coleção do Caderno (`C`). A
primeira vez que cada um é achado, em qualquer jogo, fica no `save.cfg`, como
as fantasiadas da área 1, e pode contar para uma conquista própria.

### 7.12 O menu

- **Jogar** abre a escolha entre **Clareira** e **Cupinzeiro**; depois, os 3
  jogos salvos daquele modo.
- **Continuar** abre o jogo salvo mais recente, de qualquer um dos dois.
- Cada modo tem os seus 3 jogos salvos; um não aparece no outro.

---

## 8. Sistemas, na ordem de construção

### 8.1 O modo novo sem quebrar o Clareira

- **O código novo fica em arquivos novos**: `scripts/world/cupinzeiro/` (o
  mundo, os ninhos novos, o cupinzeiro por dentro).
- **Os arquivos de hoje só ganham parâmetros**, com os valores de hoje como
  padrão, para o modo Clareira continuar igual.
- O `game_state.gd` já guarda um `mode` (sobra do modo contra o relógio, que
  saiu em 13/11/2026); ele volta a valer, com "clareira" e "cupinzeiro".

O que hoje supõe a área 1:

| Onde | O que é fixo hoje | O que muda no Cupinzeiro |
|---|---|---|
| `scripts/autoload/game_state.gd` | `GOAL` (10 000); o cadeado de "Área 2" (`AREA2`); o fim quando `ants_eaten` chega ao `GOAL`; o marco 8 (só falta a rainha) | O total do modo (300 mil); sem o cadeado; o fim na rainha-mãe; o marco 8 quando só falta a sala dela. Os preços e os outros marcos ficam iguais |
| `UPGRADES` e `BRANCHES` (no mesmo arquivo) | 43 nós; a Escalada só com o cadeado | Mais Sacudir e Rasgar nas Garras; o Empinar no lugar da Escalada (só no Cupinzeiro) |
| `scripts/main.gd` | Sempre monta o `World` da área 1 | Monta o mundo do modo escolhido |
| `scripts/world/terrain.gd` | `SIZE` 160 m, `RES` 256 (um ponto a cada 62 cm), `MASK_RES` 512 | Uns 300 m (a área de 250 m mais o platô), mesma densidade de pontos |
| `scripts/ants/ant_ground.gd` | `SIZE` 64 m (pedras, troncos e árvores onde as formigas sobem) | Uns 260 m |
| `scripts/ants/ant_field.gd` | `HEIGHT_SIZE` 160 m (o chão das formigas de campo na placa de vídeo) | Uns 300 m |
| `scripts/world/cliffs.gd` | `BASE_RADIUS` 26 m: um círculo em volta da clareira | O contorno da área gigante |
| `scripts/world/world.gd` | `NEST_LAYOUT`, `FOOD_LAYOUT`, `LINKS` da área 1 | A planta da área nova em dados (`data/cupinzeiro_mapa.json`) |
| `scripts/ants/colony.gd` | Reparte 10 mil insetos: 20% trilhas, 35% passeio, 45% câmaras | Reparte 300 mil, com a proporção como parâmetro (para o teste de peso) |
| `scripts/ants/ant_swarm.gd` | `CAPACITY` 4 096 formigas simuladas uma a uma | Continua; o resto fica no campo calculado pela placa de vídeo, ou como número |
| Jogos salvos (`game_state.gd`, `SAVE_VERSION` 9) | 3 jogos | Mais 3 só do Cupinzeiro (`user://cupinzeiro_N.json`), com versão própria; a coleção já vai em cada jogo salvo, e o `save.cfg` guarda a primeira vez que cada colecionável foi achado (para as conquistas) |

**Teste de que o Clareira não mudou:** o bot com a mesma semente antes e
depois (`--autoplay --botlog`), comparando os CSVs (no máximo 5% de diferença
no tempo de cada marco), e capturas do menu, do mapa e da árvore.

### 8.2 A ordem

1. **Os parâmetros e o `mode`** (8.1).
2. **O menu**: a escolha entre Clareira e Cupinzeiro (`scripts/ui/menus.gd`)
   e os jogos salvos de cada um.
3. **A área nova, simples**: terreno de uns 250 m com o platô, penhascos em
   volta, a caverna, árvores de enfeite e formigueiros espalhados.
4. **O teste de peso**: os 300 mil insetos na área simples (seção 9, B2).
5. **Os formigueiros do campo**: `nest.gd` com os números do modo.
6. **Insetos fora da tela e de longe**: fazer valer para a área inteira e
   para os cupins o que o jogo já faz (um número até precisar aparecer; as
   malhas simples de longe). Malhas próprias para os cupins, mais simples que
   as das formigas (sem folha, corpo claro). O teto de insetos à vista por
   sala, com o resto saindo dos buracos das paredes.
7. **A mata**: árvores feitas com 12 a 20 modelos repetidos (em vez de uma
   malha para cada árvore), versões simples de longe, sombra só perto, uma
   imagem da copa que escurece o chão, o capim e as formigas embaixo dela
   (mais barato que sombra de verdade de centenas de árvores) e os raios de luz.
8. **Árvores-ninho e troncos caídos**: um tipo novo de trilha em
   `ant_field.gd`, que sobe o tronco; Olheiro nos buracos; Empinar; Sacudir
   (as formigas caem uma a uma e correm pelo chão); Rasgar (o tronco em
   pedaços); o ninho de papelão que cai, racha e vira uma câmara aberta.
9. **O cupinzeiro por dentro**: andares, rampa, salas, chaminé, janelas,
   colisão, a luz das larvas, e só o andar onde você está (mais o de cima e
   o de baixo) desenhado por dentro.
10. **Objetivos e mapa**: a sequência guiada dos primeiros 30 minutos (como a
    da área 1) e um objetivo por zona e por andar
    (`scripts/ui/objectives.gd`); no mapa (`scripts/ui/map_view.gd`), uma
    vista por andar do cupinzeiro.
11. **Os 12 colecionáveis, conquistas e estatísticas.**
12. **O bot no Cupinzeiro**, para medir o tempo de cada zona.
13. **Desempenho e polimento.**

### 8.3 Desempenho

- **Meta**: pelo menos 60 quadros por segundo no preset Média nos três
  lugares mais pesados (o meio da mata; a beira do cupinzeiro, olhando a
  mata; uma sala cheia de cupins), medido com F3 e `--stats`. Para comparar:
  a área 1 roda hoje entre uns 130 e 180 na máquina de teste (RTX 5070,
  3440×1440), segundo o histórico do `DESIGN.md`.
- **Árvores**: no máximo uns 20 modelos diferentes; o resto repetido.
- **Insetos à vista**: no máximo as 4 096 formigas simuladas de hoje, mais as
  formigas de campo calculadas pela placa de vídeo e o teto de cada sala; o
  resto, como número.
- **Cupinzeiro**: o que está em outros andares não é desenhado por dentro.
- **Tempo para abrir o jogo**: o mundo é montado por código na hora de
  carregar, e a área nova é 5 vezes mais larga. Medir no teste de peso; se
  passar de uns 15 s na máquina de teste, guardar partes já prontas.

---

## 9. Etapas, com o que conferir

**B0, em 22/12/2026:** as plantas e os preços estão propostos em
[`plantas-cupinzeiro.md`](plantas-cupinzeiro.md), à espera da aprovação do
Caio. O teste de peso (B2) já foi feito: seção 15.

| Etapa | O que entra | Pronto quando (dá para conferir) | Tamanho |
|---|---|---|---|
| **B0. Plantas** | A planta da área (zonas, ninhos, árvores-ninho, troncos, murundus) e a do cupinzeiro (andares, salas, rampa), em dados; quantos insetos em cada ninho; os preços e os marcos dos três nós novos | O Caio aprova as duas plantas e os preços | P |
| **B1. Os dois modos** | Os parâmetros e o `mode` (8.1), o menu com Clareira e Cupinzeiro, os jogos salvos separados | Jogar → Cupinzeiro abre uma área vazia de uns 250 m, com penhascos e caverna; o Clareira fica igual (bot e capturas); os jogos salvos dos dois não se misturam | M |
| **B2. Teste de peso** | A área simples com umas 1 000 árvores de enfeite e os **300 mil insetos** do jeito do jogo de hoje (60 mil nas trilhas, 105 mil passeando, 135 mil nas câmaras) | O Caio roda no PC dele e anota, com o F3, os quadros por segundo nos três lugares da seção 8.3, e o tempo para abrir. Se pesar, a mesma medida com mais insetos nas câmaras. **Daqui sai o número final: 300 mil, 500 mil ou 1 milhão** | M |
| **B3. Fatia jogável** | Um campo com 3 formigueiros, 1 tronco caído, 1 árvore oca, 1 ninho de papelão, 1 andar do cupinzeiro com 3 salas cheias, e os três nós novos | 30 minutos jogáveis, do começo até limpar o 1º andar; o teste com 3 pessoas da seção 4 | G |
| **B4. Cerrado aberto** | A zona 1 inteira | O bot limpa a zona; o tempo fica anotado | M |
| **B5. Mata de galeria** | A zona 2 inteira: escuridão, árvores ocas, troncos caídos, ninhos de papelão | Pelo menos 60 quadros por segundo no Média no meio da mata; o bot chega ao cupinzeiro | G |
| **B6. O cupinzeiro** | Os 10 andares, salas, rampa, chaminé, larvas, a rainha-mãe e o fim (a vista, as estatísticas e a volta ao menu) | Dá para subir do chão ao topo e terminar; nenhuma sala sem saída; nenhum lugar onde a câmera atravessa a parede | G |
| **B7. O jogo inteiro** | Os 12 colecionáveis, conquistas, objetivos, o mapa por andar, e o bot do começo ao fim | O bot termina com 3 sementes diferentes; o tempo de cada zona e o minuto em que a árvore acaba ficam anotados, para a decisão da seção 13 | M |
| **B8. Polimento e versão de teste** | Textos, sons, desempenho e a versão para os amigos (a automação do GitHub que já existe) | 3 pessoas jogam pelo menos 2 h, e anotamos onde pararam de sorrir | M |

P = alguns dias de sessões; M = 1 a 2 semanas; G = 3 semanas ou mais
(estimativa, pelo ritmo do repositório em novembro).

---

## 10. Como conferir cada etapa

- **A sessão** baixa o Godot 4.7.2 (do mesmo jeito que o
  `.github/workflows/versao.yml`) e roda o bot e as capturas. As opções para
  começar direto no Cupinzeiro (`--start=cupinzeiro`) e para escolher quantos
  insetos ele tem (`--insetos=300000`) são criadas na B1, junto com as de hoje
  (`--autoplay`, `--timescale`, `--botlog`, `--captures`, `--quit`, `--stats`).
- **O teste de peso** precisa de placa de vídeo: roda numa sessão local do
  Claude Code, no PC do Caio. O roteiro e o prompt para colar nela estão em
  [`teste-de-peso.md`](teste-de-peso.md).
- **As imagens-alvo** da mata (B5) e do cupinzeiro por dentro (B6), para o Caio
  aprovar antes de construir, também são feitas numa sessão local, com o
  Blender. O roteiro está em [`imagens-alvo.md`](imagens-alvo.md).
- **O Clareira**: a mesma linha do bot de hoje, comparada com os
  `docs/dados/bot-marcos-*.csv`.
- **Os registros** do bot vão para `docs/dados/bot-cupinzeiro-*.csv`, como
  os da área 1: cada compra (habilidade, preço, minuto), cada ninho e cada
  sala limpos, cada andar aberto, o fim, e uma linha a cada 30 s com insetos,
  pontos, zona e andar.

---

## 11. Restrições técnicas

- Godot **4.7.2**, Forward+, GDScript; nenhum complemento novo.
- Tudo feito por código, como hoje (malhas, sons e texturas); modelos de IA
  continuam opcionais.
- Os jogos salvos do Clareira (versão 9) continuam abrindo.
- Se a planta for para arquivos `.json` (`data/`), o `data/*.json` entra no
  `include_filter` do `export_presets.cfg` (hoje ele só tem o
  `assets/models/ajustes.cfg`), para o jogo exportado ler.
- Nada pela internet.
- O desempenho da seção 8.3.

---

## 12. O que não se aplica aqui

O modelo de brief do plugin Game Trend Skills pede pontos de anúncio e
eventos enviados para um serviço de análise. Não valem para este jogo: ele é
vendido na Steam por até R$ 20, sem anúncios, e desde 11/11/2026 não manda
nada pela internet. No lugar deles ficam o registro do bot (seção 10) e as
estatísticas que o jogo já mostra.

---

## 13. O que fica para depois dos testes

| Assunto | O que decide | Quando |
|---|---|---|
| O que fazer quando a árvore acaba (uns 40 mil insetos) | A fatia jogável e o bot do jogo inteiro | B3 e B7 |
| Se as 4 a 6 horas pedem mais insetos ou outra economia | O bot do jogo inteiro | B7 |
| Se o cupinzeiro abre cedo demais (a Cavar fundo 1 chega nos primeiros minutos) | A fatia jogável | B3 |
| Os preços e os marcos dos três nós novos | A proposta da B0, aprovada pelo Caio | B0 |

Ideias que ficaram de fora, para depois dos testes, se fizerem falta: um
gesto de varrer o chão da sala com a língua, uma "fungada" que puxa um cone de
insetos e o combo dar pontos.

---

## 14. Riscos (do maior para o menor)

1. **O peso dos 300 mil.** São umas 165 mil formigas andando ao mesmo tempo,
   30 vezes o de hoje. Saída: o teste de peso antes de qualquer conteúdo;
   mais insetos dentro das câmaras se pesar.
2. **Conteúdo demais.** 4 a 6 horas são de 12 a 18 vezes a área 1, numa
   área 5 vezes mais larga. Saída: as plantas em dados, peças repetidas com
   variação (como as câmaras) e a fatia jogável antes do resto.
3. **Quebrar o Clareira.** Os dois modos dividem o código para sempre.
   Saída: código novo em arquivos novos, parâmetros com os valores de hoje
   como padrão, e o bot e as capturas antes de cada junção.
4. **Pouca coisa para comprar e o jogo curto** (seções 7.2 e 7.6). Saída:
   anotar nos testes; a decisão é do Caio, depois deles.
5. **O cupinzeiro abrir cedo** (seção 7.5). Saída: ver na fatia jogável.
6. **Mão cansada.** Saída: a Lambida Rápida com "apertar uma vez".
7. **Mata escura demais** para ver as formigas. Saída: o contorno, o Faro, os
   raios de luz; testar nos presets Baixa e Média.
8. **O peso da mata e o tempo para abrir o jogo** (1 000 árvores, uma área 5
   vezes mais larga, tudo montado por código ao carregar). Saída: modelos
   repetidos, versões de longe, sombra só perto, a imagem da copa no lugar de
   sombras de verdade, e partes já prontas se o carregamento passar de 15 s.
9. **Dentro do cupinzeiro**: em 1ª pessoa, em lugar fechado, a câmera pode
   atravessar a parede, e dá para se perder. Saída: salas largas, janelas, o
   mapa por andar e o losango do objetivo.

---

## 15. Resultado do teste de peso (28/11/2026)

Medido como pede o [`teste-de-peso.md`](teste-de-peso.md), numa RTX 5070. O Godot
daqui é o 4.7.1: o 4.7.2 do `versao.yml` não está nesta máquina. Os
registros e as capturas estão em `docs/dados/` (`peso-*.csv`, `bot-*.csv` e
`peso-300mil-*.jpg`).

Nas rodadas daqui a janela do jogo abre pequena (800×600), então ele desenha
no tamanho certo com o `--render-size`: 3440×1440 no Média e 2560×1440 no
dia a dia.

**Em resumo:** os 300 mil não passam (de 4 a 40 quadros por segundo no
Média; a meta é 60). O que pesa é o processador: as formigas simuladas uma
a uma conferem todos os obstáculos do mapa, e as 1 000 árvores são
obstáculos. Abrir leva 48 s. A recomendação (seção 15.5) é ficar em 300 mil,
na proporção 10/20/70, e fazer quatro consertos antes da B1.

**Depois dos quatro consertos (05/12/2026, seção 15.7):** de 47 a 69 quadros
por segundo no Média, sem câmera lenta, e o mapa abre em uns 15 s. O meio e
a câmara ainda ficam abaixo de 60, então não medi os 500 mil.

**Conserto 5 (06/12/2026, seção 15.8):** uns 4 ms a menos de processador
por quadro no meio e na câmara, conferido sem abrir o jogo. Pela conta, o
meio deve ficar perto de 57; sem a volta com janela, não está medido.

### 15.1 Como foi medido

- **A área de teste** (`--peso=N`, só para medir; não grava nada):
  - uns 250 m de ponta a ponta, penhascos só em volta e a caverna;
  - o desenho de formigueiros da área 1 repetido em blocos de 50 m: 21
    blocos, 132 formigueiros, 84 arbustos, 207 trilhas e 659 câmaras. O bloco
    do meio é igual à área 1;
  - 1 000 árvores de enfeite espalhadas pela área, cada uma com o seu
    modelo;
  - 300 mil insetos, com as peças e a proporção da área 1.
- **Os lugares** (capturas em `peso-300mil-*.jpg`):
  - **caverna**: a boca da caverna, onde o jogo começa;
  - **meio**: o meio do bloco do meio, o mais cheio, cercado de blocos;
  - **beira**: perto do paredão, virado para o meio (as árvores tapam boa
    parte da vista);
  - **câmara**: do lado de uma câmara aberta, lambendo e espantando as
    formigas.
- **Os presets**: Média em 3440×1440; e o jeito do dia a dia (Personalizada,
  com MSAA 2x e SMAA) em 2560×1440.
- **A régua**: a volta de medição (3 s parado e 20 s anotando, sempre
  igual). Ela agora usa o relógio de verdade. Antes usava o do jogo, que
  atrasa quando a física não dá conta (o jogo fica em câmera lenta): no meio
  do 300 mil dava 7,5 quadros por segundo em vez de 4,3. Na clareira os dois
  relógios andam juntos na média, mas o do jogo alisa os quadros lentos: com
  a régua nova, o pior 1% da clareira sai mais baixo que no passo 1 (165, 74
  e 106 na caverna, no meio e na saída, em vez de uns 200, 130 e 140), com o
  mesmo código.
- **Uma conta do plano que não bate**: o plano supõe 35% passeando. Na área 1
  só passeiam as formigas das câmaras do campo, e nem todo formigueiro tem
  uma. A divisão de verdade é **20% nas trilhas, 29% passeando e 49% nas
  câmaras** (o resto são as rainhas). Em 300 mil: 59 mil nas trilhas, 89 mil
  passeando e 148 mil nas câmaras. São umas 149 mil andando ao mesmo tempo,
  não 165 mil.

### 15.2 Os números

| Lugar | Variação | Preset | Quadros por segundo | Pior (1%) | Placa de vídeo (ms) | Triângulos | Física (ms) |
|---|---|---|---:|---:|---:|---:|---:|
| caverna | clareira de hoje | Média | 152,5 | 99,7 | 3,9 | 1,8 mi | 1,9 |
| meio | clareira de hoje | Média | 114,8 | 54,7 | 4,9 | 2,5 mi | 7,0 |
| saída | clareira de hoje | Média | 142,5 | 82,7 | 5,4 | 2,2 mi | 4,0 |
| câmara | clareira de hoje | Média | 125,0 | 68,0 | 4,8 | 2,9 mi | 5,9 |
| caverna | 300 mil | Média | 37,8 | 4,3 | 7,7 | 9,1 mi | 10,4 |
| meio | 300 mil | Média | 4,3 | 4,0 | 9,0 | 6,9 mi | 28,5 |
| beira | 300 mil | Média | 38,2 | 22,5 | 8,8 | 7,9 mi | 11,2 |
| câmara | 300 mil | Média | 4,4 | 4,1 | 8,8 | 7,1 mi | 28,0 |
| caverna | 300 mil | dia a dia | 36,7 | 4,3 | 10,6 | 10,3 mi | 10,6 |
| meio | 300 mil | dia a dia | 4,4 | 4,0 | 10,1 | 7,4 mi | 28,1 |
| beira | 300 mil | dia a dia | 38,2 | 22,8 | 10,8 | 8,7 mi | 11,1 |
| câmara | 300 mil | dia a dia | 4,4 | 3,9 | 10,1 | 7,7 mi | 28,1 |
| caverna | 300 mil, 20 modelos | Média | 47,7 | 5,0 | 7,6 | 8,8 mi | 10,4 |
| meio | 300 mil, 20 modelos | Média | 4,2 | 3,9 | 9,0 | 6,8 mi | 30,3 |
| beira | 300 mil, 20 modelos | Média | 42,3 | 22,9 | 7,0 | 7,7 mi | 11,9 |
| câmara | 300 mil, 20 modelos | Média | 4,2 | 3,8 | 9,3 | 7,0 mi | 29,9 |
| caverna | 300 mil, sem árvores | Média | 96,0 | 54,6 | 4,6 | 4,2 mi | 5,0 |
| meio | 300 mil, sem árvores | Média | 53,2 | 24,5 | 5,0 | 4,3 mi | 8,5 |
| beira | 300 mil, sem árvores | Média | 95,3 | 43,8 | 5,6 | 4,4 mi | 5,9 |
| câmara | 300 mil, sem árvores | Média | 54,8 | 24,1 | 5,3 | 4,5 mi | 8,6 |
| caverna | 300 mil, 10/20/70 | Média | 38,1 | 4,5 | 7,4 | 8,8 mi | 10,4 |
| meio | 300 mil, 10/20/70 | Média | 4,5 | 4,1 | 8,3 | 6,2 mi | 27,8 |
| beira | 300 mil, 10/20/70 | Média | 40,1 | 26,8 | 8,4 | 7,4 mi | 10,8 |
| câmara | 300 mil, 10/20/70 | Média | 4,4 | 4,2 | 8,3 | 6,4 mi | 27,8 |
| caverna | 300 mil, 10/20/70 | dia a dia | 37,6 | 4,2 | 10,3 | 10,0 mi | 10,3 |
| meio | 300 mil, 10/20/70 | dia a dia | 4,5 | 4,2 | 9,8 | 6,7 mi | 27,5 |
| beira | 300 mil, 10/20/70 | dia a dia | 40,5 | 26,5 | 10,5 | 8,3 mi | 10,4 |
| câmara | 300 mil, 10/20/70 | dia a dia | 4,5 | 4,2 | 9,8 | 7,1 mi | 27,6 |

- **Quadros por segundo**: a média dos 20 s. **Pior (1%)**: o ritmo do 1% de
  quadros mais lentos. **Triângulos**: por quadro (mi = milhões).
- **Física**: o passo de física mais lento de cada segundo (média). Acima de
  16,7 ms o jogo não acompanha: faz 8 passos por quadro e anda em câmera
  lenta. No meio e na câmara dos 300 mil, o relógio do jogo andou a uns 58%
  do de verdade; na caverna, a 94%; na beira, sem árvores e na clareira, a
  100%.
- **Dia a dia** dá quase o mesmo que o Média: a placa de vídeo não é o
  problema.
- **A clareira de hoje** foi medida do mesmo jeito, com as câmaras do
  formigueiro Sudeste abertas (para ter a câmara). Sem câmaras abertas, como
  no passo 1, ela dá de 168 a 222.

### 15.3 Abrir o jogo e memória

| | Clareira de hoje | 300 mil | 300 mil, 20 modelos | 300 mil, sem árvores |
|---|---:|---:|---:|---:|
| Para abrir (até o mundo pronto) | 6,3 s | 48,0 s | 41,3 s | 39,3 s |
| De Jogar até andar | 0,37 s | 0,82 s | 0,84 s | 0,60 s |
| Pior quadro nos 3 s depois de Jogar | 10 ms | 306 ms | 327 ms | 87 ms |
| Memória, jogando (Média) | 160 MB | 586 MB | 560 MB | 548 MB |
| Memória de vídeo, jogando (Média) | 823 MB | 1 386 MB | 1 228 MB | 1 225 MB |

- **Onde vão os 48 s** (`--tempos`): os montes dos 132 formigueiros, 25,5 s
  (uns 0,19 s cada, como na clareira); arbustos, árvores e pedras, 9,4 s (2,9
  s com 20 modelos); o terreno, 4,3 s; as formigas, 3,5 s; a planta dos
  formigueiros, trilhas e câmaras, 1,7 s; o capim, 0,6 s; o resto, uns 3 s
  (quase o mesmo que na clareira).
- **Passa dos 15 s da seção 8.3**, então vale o que ela já previa: guardar
  partes prontas, a começar pelos montes. (Feito: seção 15.7.)
- **No dia a dia** (2560×1440), a memória é uns 50 MB maior e a de vídeo, uns
  80 MB. **Na proporção 10/20/70**, a memória cai para 550 MB.
- A clareira desta tabela é a do passo 1, sem câmaras abertas. Com as câmaras
  do teste abertas, de Jogar até andar leva 0,55 s, e o pior quadro, 42 ms.

### 15.4 O que mais pesou

**O processador, nas formigas simuladas uma a uma.** Não é a placa de vídeo:
ela fica em 7 a 11 ms por quadro, o que daria mais de 90 quadros por segundo.
Também não é o carregamento, que só pesa ao abrir (seção 15.3).

Medi parte por parte, com uma medição temporária que já foi desfeita (média
de cada lugar, no Média):

| Parte | Clareira de hoje | 300 mil, caverna | 300 mil, meio | 300 mil, câmara |
|---|---:|---:|---:|---:|
| Formigas simuladas uma a uma, por passo de física | 0,8 a 2,5 ms | 8,5 ms | 23,4 ms | 25,6 ms |
| Ordenar as formigas de campo perto, por quadro | 0,1 ms | 0,8 ms | 6,1 ms | 9,1 ms |
| Preparar o desenho das simuladas, por quadro | 3,0 a 3,5 ms | 0,2 ms | 3,8 ms | 4,4 ms |
| Placa de vídeo, por quadro | 3,9 a 5,4 ms | 7,7 ms | 9,0 ms | 8,8 ms |

1. **Os obstáculos.** As formigas simuladas que andam soltas (fugindo do
   tamanduá ou passeando em volta de uma câmara aberta) **conferem, a cada
   passo, todos os obstáculos do mapa**. Na clareira são umas dezenas; na
   área de teste, mais de 1 100 (as 1 000 árvores, os arbustos e as lagoas).
   No meio e na câmara, só essa parte leva de 23 a 26 ms por passo. Como
   passa de 16,7 ms, o jogo faz 8 passos por quadro e anda a uns 58% da
   velocidade, em câmera lenta. **Sem as árvores, o meio vai de 4,3 para 53
   quadros por segundo e a caverna, de 38 para 96.**
2. **Ordenar as formigas de campo perto do tamanduá** (para desenhar das mais
   perto para as mais longe): de 6 a 9 ms por quadro no meio, que tem muitas
   trilhas e câmaras do campo em volta. Na clareira, 0,1 ms. É uma das razões
   de o meio e a câmara ficarem em 53 a 55 mesmo sem árvores.
3. **As tanajuras.** São 2 por trilha, 412 no mapa todo (26 na clareira), e
   todas são simuladas uma a uma o tempo todo, mesmo longe. Não medi o custo
   delas à parte; ele está dentro dos 8,5 ms da caverna.
4. **O desenho das árvores.** Com 1 000 modelos diferentes, são umas 2 700
   chamadas de desenho a mais. Com 20 modelos, a caverna sobe de 37,8 para
   47,7 quadros por segundo, e o jogo abre 7 s mais rápido.
5. **As travadas na caverna.** São 17 quadros pelo menos 3 vezes mais lentos
   que o normal (o pior, 281 ms), nos primeiros segundos depois de Jogar:
   muitas formigas se soltam de uma vez, e cada uma confere os mais de 1 100
   obstáculos (o mesmo problema do item 1). Sem as árvores, a medição não
   tem nenhuma, e o pior quadro depois de Jogar cai de 306 para 87 ms. No meio
   e na câmara a tabela mostra 0 porque ali todos os quadros já são lentos.
6. **O carregamento** (seção 15.3): 48 s, mais da metade só nos montes.

### 15.5 Recomendação (quem decide é o Caio)

**Decisão do Caio (29/11/2026): 300 mil, na proporção 10/20/70.**

**Recomendo 300 mil, na proporção 10/20/70** (10% nas trilhas, 20% passeando
e 70% nas câmaras), **mas só depois de quatro consertos**. Não medi 500 mil
nem 1 milhão: o plano só os testava se os 300 mil passassem.

- **Por que 300 mil, e não mais.** Hoje nem os 300 mil chegam perto dos 60
  (de 4 a 40 quadros por segundo). Mais insetos também abrem mais devagar e
  gastam mais memória. Depois dos consertos, se sobrar folga, dá para medir
  500 mil com o mesmo `--peso`.
- **Por que 10/20/70.** Com o jogo como está, dá o mesmo que a proporção de
  hoje (até 2 quadros por segundo de diferença), porque o que pesa são os
  obstáculos. Mas são quase metade das formigas andando ao mesmo tempo (81
  mil, não 149 mil): isso deve aliviar o item 2 da seção 15.4 depois do
  conserto 1, já gasta 36 MB a menos de memória e combina com as salas
  cheias do cupinzeiro. O campo continua com 16 vezes as formigas da
  clareira, e sem cavar ainda há o dobro do que a árvore de habilidades pede
  (uns 40 mil).
- **Os quatro consertos.** Nenhum deve mudar o jogo de hoje; cada um passa
  pelo bot e pelas capturas da clareira, antes e depois. **Feitos** (seção
  15.7).
  1. **Obstáculos por vizinhança**: cada formiga só confere os obstáculos
     perto dela, não os 1 100 do mapa. Pela linha "sem árvores", deve levar o
     meio de 4 para uns 50 e a caverna para uns 90 (estimativa).
  2. **Ordenar menos formigas de campo**: só as mais perto, ou não em todo
     quadro. Depois do conserto 1, deve ser a maior parte que sobra no
     meio (de 6 a 9 ms por quadro).
  3. **As tanajuras de longe deixam de ser simuladas uma a uma**, como as
     formigas de campo.
  4. **Abrir em menos de 15 s**: guardar prontos os montes e o terreno (30
     dos 48 s) e usar uns 20 modelos de árvore, como a seção 8.3 já pede.
- **Depois, medir de novo** com a mesma volta (o `--peso` e a `--volta` ficam
  no repositório para isso). Se passar dos 60 nos três lugares com folga,
  medir 500 mil antes da B1.
- **Na interface**, a fileira de losangos dos formigueiros não cabe com 132
  formigueiros (seção 15.6): o modo novo precisa de outro desenho para ela.
- **No jogo de hoje, sem pressa**: preparar o desenho das formigas simuladas
  custa uns 3 ms por quadro, e a árvore de habilidades gasta 0,4 ms por
  quadro mesmo fechada. Dá para ganhar ali, mas a clareira já roda acima de
  110 quadros por segundo. (Feito: seção 15.8.)

### 15.6 O que ainda supõe a área 1

O passo 3 tirou das constantes o tamanho do terreno, dos chãos, da clareira
e do capim, os formigueiros, os arbustos, as trilhas, as câmaras do campo, o
total de insetos e a parte de cada peça (`scripts/world/area_config.gd`).
Para a B1 ainda ficam presos à área 1:

- o mapa do mundo e o "explorado" (`world_map.gd`, `map_view.gd`,
  `exploration.gd`: raio da área 1 e um quadro de 72 m);
- os lugares fixos de pedras, troncos, cogumelos, lagoa e das formigas
  fantasiadas (de 4 a 27 m do centro);
- até onde as formigas são desenhadas (80 e 95 m; as das câmaras, 48 m);
- a fileira de losangos dos formigueiros no canto da tela: com 132
  formigueiros ela passa da tela.

### 15.7 Depois dos quatro consertos (05/12/2026)

Os quatro consertos da seção 15.5 estão na branch `consertos-de-desempenho`.
**Sem as opções de teste, o jogo não mudou:** o bot da clareira terminou do
mesmo jeito (fim aos 6 738 s de jogo, contra 6 741 s antes, com os mesmos 8
formigueiros, 50 habilidades e 47 compras; `bot-consertos-clareira.csv`), e
as capturas do menu, do mapa, da árvore e do jogo ficaram dentro da variação
natural. Cada conserto também foi conferido por dentro: os obstáculos, as
camadas, as normais, as alturas, os montes e as câmaras saem iguais aos de
antes.

- **O que cada um fez:**
  1. **Obstáculos por vizinhança**: uma grade de 4 m; cada formiga solta só
     confere os obstáculos da sua célula.
  2. **Ordenar menos**: a conta inteira só para as formigas de campo que
     podem estar perto, e cada grupo com a sua folga.
  3. **Tanajuras de longe**: a mais de 85 m do tamanduá e da câmera, andam
     1 vez a cada 8 passos (na clareira nenhuma fica tão longe).
  4. **Abrir mais rápido**: as normais só do pedaço novo, as alturas do
     terreno por vizinhança, o buraco de cada câmara montado só quando ela
     abre, 20 modelos de árvore (agora o padrão do `--peso`; `--modelos=0`
     volta a uma por árvore) e, só no teste de peso, os montes guardados
     prontos num arquivo.

**Os números** (300 mil, 10/20/70, a mesma volta; `peso-300mil-consertos.csv`):

| Lugar | Preset | Quadros por segundo | Pior (1%) | Física (ms) |
|---|---|---:|---:|---:|
| caverna | Média | 38,1 → **60,3** | 4,5 → 42,5 | 10,4 → 3,9 |
| meio | Média | 4,5 → **46,5** | 4,1 → 33,0 | 27,8 → 7,0 |
| beira | Média | 40,1 → **69,0** | 26,8 → 45,7 | 10,8 → 4,5 |
| câmara | Média | 4,4 → **54,1** | 4,2 → 40,1 | 27,8 → 6,4 |
| caverna | dia a dia | 37,6 → **69,4** | 4,2 → 46,6 | 10,3 → 3,5 |
| meio | dia a dia | 4,5 → **56,4** | 4,2 → 39,3 | 27,5 → 6,0 |
| beira | dia a dia | 40,5 → **76,5** | 26,5 → 56,5 | 10,4 → 4,2 |
| câmara | dia a dia | 4,5 → **55,1** | 4,2 → 38,2 | 27,6 → 6,3 |

- **Sem câmera lenta**: o relógio do jogo anda a 100% do de verdade nos
  quatro lugares (antes, de 58 a 94%), e nenhum quadro travou.
- **Memória, jogando (Média)**: 511 MB (antes 549) e 1 145 MB de vídeo
  (antes 1 375).
- Cada linha é de uma volta só. No meio, o dia a dia (2560×1440) saiu mais
  rápido que o Média (3440×1440), 56 contra 47; não sei se é a resolução
  menor ou variação.

**Abrir o jogo** (300 mil, 10/20/70):

| | Antes | Depois |
|---|---:|---:|
| Para abrir (até o mundo pronto) | 47,6 s | 14,5 s |
| De Jogar até andar | 0,81 s | 0,69 s |
| Pior quadro nos 3 s depois de Jogar | 306 ms | 70 ms |

- **Onde vão os 14,5 s**: as formigas, 3,9 s; arbustos, árvores e pedras,
  3,2 s; a planta, 1,9 s; os montes, 1,3 s (eram 25,5 s); o terreno, 0,6 s
  (eram 4,3 s); o capim, 0,6 s; o resto, uns 3 s.
- **Os montes guardados prontos** ficam em `.godot/teste_de_peso`, fora do
  git (uns 160 MB). A primeira abertura de cada mapa faz as contas e grava o
  arquivo, e leva uns 22 s; as outras só leem. Qualquer mudança nos scripts,
  no chão ou nos formigueiros pede um arquivo novo, e a pasta pode ser
  apagada à vontade. O jogo de hoje não usa esse arquivo.
- **Por que não fazer as contas em vários núcleos ao mesmo tempo**: testei.
  No Godot desta máquina, o código do jogo ficou de 3 a 10 vezes mais lento
  em 12 linhas do que em uma, porque cada chamada passa por uma trava única;
  só as contas puras ficam mais rápidas. Não testei no jogo exportado.
- **A clareira** abre em uns 4,9 s (antes, 6,2 s, medidos no mesmo dia).

**A clareira, código de antes × depois** (no mesmo dia, alternando, no
Média; `peso-consertos-clareira.csv`):

| Lugar | Voltas | Antes | Depois | Pior (1%), antes → depois |
|---|---:|---:|---:|---:|
| caverna (sozinha) | 4 cada | 146,5 | 146,4 | 94,9 → 106,9 |
| meio | 2 cada | 104,7 | 105,7 | 51,4 → 65,9 |
| saída | 2 cada | 129,8 | 124,1 | 73,4 → 76,4 |
| câmara | 2 cada | 118,8 | 114,0 | 62,0 → 69,8 |

- Fica tudo dentro da variação de uma volta para outra (até 17 quadros por
  segundo com o mesmo código). Na volta inteira, a caverna deu 123 depois e
  137 antes; repetida sozinha 4 vezes, deu igual.
- Os dois códigos dão menos que em 28/11 (seção 15.2): a máquina mudou
  nesse meio-tempo (atualização do Windows ou do driver da placa).

**500 mil: não medi.** A regra era medir só se os 300 mil passassem dos 60
nos três lugares com folga. O meio (47 no Média e 56 no dia a dia) e a
câmara (54 e 55) ainda não passam, e a caverna fica no limite (60 e 69).

**O que ainda pesa, no meio e na câmara** (medido parte por parte depois dos
consertos 1 a 3, com uma medição temporária que já foi desfeita):

- **preparar o desenho das formigas simuladas**: de 4,4 a 5,0 ms por quadro;
- **as formigas simuladas, por passo de física**: 3,7 ms (eram de 23 a 26);
  dentro disso, as moradoras das câmaras perto levam uns 2 ms;
- **ordenar as formigas de campo**: 0,5 ms por quadro (eram de 6 a 9);
- **a placa de vídeo**: de 6,4 a 7,8 ms por quadro, longe de pesar.

**Proposta (quem decide é o Caio): um conserto 5** antes da B1, no mesmo
jeito dos outros (sem mudar o jogo de hoje): preparar o desenho das
simuladas com menos trabalho a cada quadro e aliviar as moradoras das
câmaras perto. Pela conta, deve levar o meio e a câmara para perto de 60
(estimativa); depois, medir de novo e, se passar com folga, os 500 mil.
(Feito em parte: seção 15.8.)

### 15.8 Conserto 5 (06/12/2026)

Está na mesma branch. A pedido do Caio, foi conferido quase todo sem abrir
o jogo: o bot e a medição parte por parte rodaram sem janela, e só as
capturas abriram o jogo. A volta com janela (quadros por segundo de verdade)
foi parada antes de medir, então **não há números novos de quadros por
segundo com o jogo desenhando**.

- **O que fez:**
  1. **A inclinação de cada formiga fica guardada.** As formigas simuladas
     perto do tamanduá acompanham a inclinação do chão, e ela era medida de
     novo a cada quadro (4 pontos do chão por formiga). Agora só é medida de
     novo quando a formiga anda mais de 2 cm, troca de câmara ou o chão muda
     (uma câmara abre).
  2. **O buraco das câmaras só entra na conta perto delas.** A altura do
     monte somava o buraco de toda câmara aberta, mesmo longe, onde ele
     sempre dá 0.
  3. **A árvore de habilidades fechada não se redesenha** (os 0,4 ms por
     quadro da seção 15.5).
  4. **Os grupos de formigas de campo longe e já escondidos** não são
     mexidos de novo a cada quadro.
- **O que não fez: aliviar as moradoras das câmaras perto, na física** (1,5
  ms por passo no meio). Não achei um jeito que não mude como elas andam:
  simulá-las menos vezes, como as de longe, mudaria o jogo de hoje. Fica
  para decidir na B1.
- **Igual ao jogo de hoje?**
  - Itens 2, 3 e 4: sim. No 2, conferi 699 600 pontos dos montes com todas
    as câmaras abertas, e as alturas saem idênticas.
  - Item 1: **quase**. A inclinação desenhada difere em média 0,2° da de
    antes. Nas beiradas bem marcadas, onde a inclinação já pula de uma vez,
    o pulo acontece até 2 cm depois. Só muda o desenho, não o jogo, e não
    dá para ver.
  - **O bot da clareira** terminou como sempre: 8 formigueiros, 50
    habilidades, 47 compras e 8 marcos, aos 7 181 s de jogo
    (`bot-conserto5-clareira.csv`; com os consertos 1 a 4, 6 738 s). Na
    primeira tentativa, o tamanduá ficou preso num canto por 4 100 s de jogo
    e o bot não terminou (`bot-conserto5-travou.csv`). Isso já aconteceu com
    o código de antes (`bot-base-clareira-2.csv`), e o conserto 5 não mexe
    em como o tamanduá anda.
  - **As capturas** do menu, do mapa, da árvore e do jogo ficaram dentro da
    variação de sempre (a da árvore, idêntica).

**Os números, sem janela** (300 mil, 10/20/70, a mesma volta; sem desenhar,
então só o processador conta, e o teto é 145 quadros por segundo):

| Lugar | Quadros por segundo | Preparar o desenho das simuladas (ms por quadro) |
|---|---:|---:|
| caverna | 144,9 → 144,9 | 0,2 → 0,2 |
| meio | 99,2 → **144,9** | 4,7 → 1,1 |
| beira | 143,0 → 144,9 | 0,3 → 0,2 |
| câmara | 94,0 → **144,9** | 4,4 → 1,1 |

- Somando a árvore de habilidades (0,5 ms) e os grupos de campo (0,2 ms),
  cada quadro do meio e da câmara gasta uns 4 ms a menos de processador.
- **Pela conta** (estimativa, não medida), com o jogo desenhando o meio iria
  de 47 para uns 57 no Média, e a câmara de 54 para uns 65. Só a volta com
  janela confirma. **O meio deve continuar abaixo de 60**, então os 500 mil
  continuam sem medir.
- O que sobra no meio e na câmara: a física das formigas simuladas, 3,3 ms
  por passo (as moradoras das câmaras perto, 1,5 ms), e a placa de vídeo, de
  6,4 a 7,8 ms por quadro.

---

## 16. Fontes

- SHRED A BILLION: [página na Steam](https://store.steampowered.com/app/5472080/SHRED_A_BILLION/) (nov 2026); [Game*Spark](https://en.gamespark.jp/article/2026/11/26/2716.html) (nov 2026)
- Punch The Walls: [página na Steam](https://store.steampowered.com/app/5455340/) (nov 2026); [iXBT](https://ixbt.games/en/news/2026/11/15/v-steam-vysel-simuliator-pobega-iz-tiurmy-v-kotorom-geroi-golymi-rukami-probivaet-sebe-put-k-svobode.amp.html) (nov 2026)
- Find The Needle: [Wasdland](https://www.wasdland.com/game/find-the-needle-5160800/) (nov 2026); [iXBT](https://ixbt.games/en/news/2026/11/06/v-steam-vysel-simuliator-poiska-igolki-v-stoge-sena-on-obosel-original-po-vislistam.amp.html) (nov 2026)
- Potato Please: [games.gg](https://games.gg/potato-please/) (nov 2026)
- We March as One: [Deku Deals](https://www.dekudeals.com/items/we-march-as-one) (nov 2026)
- Dungeonbound: [GG.deals](https://gg.deals/game/dungeonbound/) (a página não abriu; só o resumo de uma busca, nov 2026)
- Larvas que brilham nos cupinzeiros: [Agência FAPESP](https://agencia.fapesp.br/diversity-of-bioluminescent-beetles-in-brazilian-savanna-has-declined-sharply-in-30-years/50536) (jan 2024); [Pyrearinus, Wikipedia](https://en.wikipedia.org/wiki/Pyrearinus)

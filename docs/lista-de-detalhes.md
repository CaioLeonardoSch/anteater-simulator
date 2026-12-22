# Lista de detalhes: a ordem das coisas

Inspeção de 22/12/2026: quatro leituras do código (sensação de jogar, formigas,
mundo e luz, interface e som) e fotos do jogo rodando. Só foi feito o que está
marcado com **Feito**.

**Como trabalhar:** um item por vez, um commit por item, foto ou medição antes
e depois, e o Caio joga e aprova antes do próximo.

- **Tamanho:** P = pequeno, M = médio, G = grande.
- **Prova:** *código* = o defeito está confirmado no código; *ver* = o defeito
  existe, mas o ajuste certo só dá para escolher vendo, ouvindo ou jogando;
  *medir* = o ganho é estimativa.

## Etapa 1: defeitos

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 1 | **Feito** (22/12; falta conferir no Windows). **Jogo salvo sem proteção.** O arquivo é esvaziado antes de gravar; se a luz cair nessa hora, a partida some e aparece como "vazio" | Gravar num arquivo temporário, guardar uma cópia e usar a cópia se o principal falhar; avisar se não gravou. O mesmo em `save.cfg` | `game_state.gd:1317` | M | código |
| 2 | **Feito** (22/12). **O mapa fechado escuta o controle.** `Y` põe e tira marcador, e os analógicos movem o mapa escondido | Só ouvir quando o mapa está mesmo na tela | `map_view.gd:217` | P | código |
| 3 | **Feito** (22/12). **O pulo e a saída do Tremor são mudos.** Pedem `step.wav`, que não existe (só `step_1` a `step_4`) | Usar as variações; avisar no editor quando faltar um som | `anteater.gd:924`, `1036` | P | código |
| 4 | **Feito** (22/12). **Clique perdido no começo.** O clique vale 0,3 s, mas a língua leva 0,71 s | Guardar um clique até a língua ficar livre | `anteater.gd:260` | P | código |
| 5 | **Feito** (22/12). **Som de comemoração cortado.** 14 tocadores em rodízio, sem olhar se o som acabou; vários "plim" iguais juntos | Usar um livre primeiro, reservar alguns para os sons longos, não empilhar o mesmo som, limitador no volume geral | `sfx.gd:71` | P | código |
| 6 | **Feito** (22/12; falta sentir no computador). **A tampa da câmara mal treme ao cavar**: erro na conta (o passo é quase uma volta inteira) | Tremor por tempo, crescendo; som junto com a batida das patas | `nest.gd:621` | P | código |
| 7 | **Feito** (22/12). **Menus com controle travam:** `B` não volta, e o foco some depois de apagar um jogo | `B` volta em toda tela; devolver o foco; cancelar a troca de tecla ao sair | `main.gd:399`, `menus.gd:270` | P | código |

## Etapa 2: fluidez (o que mais muda a sensação)

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 8 | **Feito** (22/12). **A câmera anda e gira só 60 vezes por segundo.** Num monitor de 120 ou 144 Hz o mundo vai aos pulinhos, mesmo com FPS alto | Girar a cada quadro e suavizar a posição entre os passos da física | `anteater.gd:263-338` | M | código |
| 9 | **Feito** (22/12; falta sentir no computador). **As formigas que fogem tremem** (60 vezes por segundo), ao lado das de trilha, que são lisas | O mesmo com as simuladas, depois do 8 | `ant_swarm.gd:1404` | M | código |
| 10 | **Feito** (22/12; falta sentir no computador). **A língua chega e espera** uns 80 ms parada antes de grudar | Ida mais curta (testar 0,14 e 0,18 s), sem mudar as lambidas por segundo; ponta desenhada a cada quadro | `anteater.gd:522-563` | M | ver |
| 11 | **Feito** (22/12; falta sentir no computador). **O pulo falha** se apertado pouco antes do chão, e cai sem peso | Guardar o aperto 0,12 s, tolerar 0,1 s fora do chão; pouso com som e leve afundada | `anteater.gd:309-325` | P | ver |
| 12 | **Feito** (22/12; falta sentir no computador). **O tremor da câmera muda com o FPS** e não obedece à opção de balanço | Tremor suave de ritmo fixo, ligado à opção | `anteater.gd:379` | P | código |

## Etapa 3: as formigas de perto

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 13 | **Feito** (22/12; falta ver na tela). **Pisca ao ser mirada ou espantada:** muda de tom (até 24%), de pose, e perde o brilho do faro | Levar o tom, a pose, o brilho e o lado da trilha junto | `ant_swarm.gd:516` | P | código |
| 14 | **Feito** (22/12; falta ver na tela). **Moradoras enterradas na borda** das câmaras abertas do campo (borda de 10 cm, formiga de 5 cm) | Somar a borda à altura delas | `ant_swarm.gd:211` | M | código |
| 15 | **Feito** (22/12; falta ver na tela). **Formiga na árvore despenca** até 1,4 m num passo, ou se solta da casca ao ser mirada | Queda de 0,25 s; manter a inclinação do tronco | `ant_swarm.gd:703` | M | código |
| 16 | **Feito** (22/12; falta ver em movimento; escorregão na trilha 73% → 11%, fugindo 72% → 36%). **Patas patinando:** o pé escorrega uns 2/3 do caminho | Perna mais aberta e passo no ritmo da velocidade real | `ant_anim.gdshaderinc`, `ant_swarm.gd` | P | ver |
| 17 | **Feito** (22/12; falta ver em movimento; passos dentro de obstáculo 4.149 → 11 em 90 s de fuga em massa, que ficou uns 0,6 ms mais cara). **Voltando para casa atravessam árvore e arbusto** | Contornar, sem prender as que têm a trilha dentro do arbusto | `ant_swarm.gd:735-790` | M | código |

## Etapa 4: desempenho do processador

Medido em 22/12, sem janela, todas as câmaras abertas, num servidor mais lento
que o PC do Caio: física das formigas, uns 7 ms por passo.

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 18 | **Feito:** a inclinação era medida igual a 2 e a 30 m (12,2 para 4,9 ms no meio) | Falta ver com a janela aberta | `ant_swarm.gd` | P | medido |
| 19 | **Feito** (22/12; 70% delas deixam de ser preparadas, 5,1 a 5,6 → 1,7 a 3,0 ms). **Formigas atrás da câmera são preparadas** como se aparecessem | Pular as de trás, com folga e sem perder sombras | `ant_swarm.gd:1404` | M | medir |
| 20 | **Feito** (22/12; passo da física 10,1 → 7,0 ms com as câmaras abertas, posições idênticas). **A altura do chão passa por umas 7 funções** por formiga, a cada passo | Encurtar o caminho; as posições têm de sair idênticas | `ant_swarm.gd:190-218` | M | medir |
| 21 | **Feito** (22/12). **Cada mordida percorre a tabela de habilidades** milhares de vezes | Um dicionário, montado uma vez | `game_state.gd:594` | P | medir |
| 22 | **Feito** (22/12; 1.157 KB → até 197 KB por quadro). **Uns 1,2 MB de formigas vão à placa por quadro**, mesmo com poucas à vista | Listas que crescem conforme precisa | `ant_swarm.gd:1494` | P | medir |

## Etapa 5: beleza do mundo

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 23 | **Feito** (22/12). **Folhas vistas por trás recebem a luz ao contrário** (cerca de metade), e a copa fica manchada | Desfazer a inversão no shader; reajustar a luz que atravessa. Testado numa cópia: as copas ganham volume | `foliage.gdshader` | P | ver |
| 24 | **Feito** (22/12; falta ver a sombra em movimento e o peso na placa). **O capim parece espetado:** pé largo, cortado reto, sem sombra | Afinar e afundar o pé; depois, sombra só de perto na Alta e na Ultra | `props.gd:405`, `grass.gd:128` | P + M | ver |
| 25 | **Feito** (22/12; falta ver o vento em movimento). **A rajada anda contra o vento**, no capim e na lagoa | Trocar o sentido; clarear de leve a ponta onde a rajada passa | `grass.gdshader:45`, `agua.gdshader:46` | P | ver |
| 26 | **Feito** (22/12). **Flores caídas dos ipês fora do chão:** a altura é medida antes de girar a árvore | Medir depois do giro; não criar as do alto do paredão | `props.gd:160` | P | código |
| 27 | **Feito** no céu e na névoa (22/12; falta ver no monitor). O filtro no relevo não mudou nada nas fotos: não aplicado. **Céu e névoa podem mostrar faixas**, e o relevo do chão borra de perto | Ligar o `use_debanding`; filtro melhor no relevo | `world.gd:1046`, `terrain.gdshader:20` | P | ver |
| 28 | **Feito** (22/12; falta ver andando). **O capim troca de modelo em blocos de 16 m**, às vezes a 2,7 m de você | Blocos menores perto, com margem na troca | `grass.gd:8` | P | ver |

## Etapa 6: PCs fracos

Falta uma medição num PC fraco: sem ela, os valores são chute.

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 29 | **Feito** (22/12; ganho não medido, falta a placa). Mais leve só na Baixa: na Média deixava uma trama no chão, e na Ultra mais não se notava. **A suavização da sombra é igual da Baixa à Ultra** | Um nível por preset | `world.gd:1032` | P | medir |
| 30 | **Feito** (22/12). **Na Baixa a sombra acaba a 35 m**, numa clareira de uns 50 m | Ir até 55 m, pago pelo 29 | `world.gd:1040` | P | ver |
| 31 | **Testado, não aplicado** (22/12). Na força certa quase não se vê, e forte vira mancha lisa. O escuro vem mais da cor do chão e da sombra do paredão. **Onde o capim termina o chão fica escuro** (anel em volta do jogador) | O chão puxa para a cor do capim com a distância | `terrain.gdshader:101` | M | ver |
| 32 | **Feito** (22/12; falta medir num PC com vídeo integrado). **Vídeo integrado abre na Média**, quase igual à Alta | Abrir na Baixa; separar mais os presets | `settings.gd:31` | M | medir |

## Etapa 7: prazer de comer e som

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 33 | **Feito** (22/12; falta sentir no computador). **Errar não tem resposta**, e no acerto nada aparece no ponto do toque | Toque baixinho e grãos de terra no chão; respingo pequeno no acerto | `anteater.gd:655` | M | ver |
| 34 | **Feito** (22/12; falta o Caio ouvir). **Comer 8 ou 40 soa igual** | Tom subindo de leve na sequência; estalinhos na lambida grande. Sem multiplicador | `anteater.gd:797` | M | ver |
| 35 | **Feito** (22/12; falta sentir no computador). **Cavar não solta terra**, só no estouro final | Torrões a cada batida das patas | `dirt_fx.gd` | M | ver |
| 36 | **Feito** (22/12; falta o Caio ouvir). **Música e ambiente repetem a cada 22 s** (umas 52 vezes em 20 min) | Pássaros soltos, trechos de violão alternados com pausas | `sfx.gd:80`, `tools/gen_audio.py` | M | ver |

## Etapa 8: controle e Steam Deck

| # | O que acontece hoje | O que fazer | Onde | Tam. | Prova |
|---|---|---|---|---|---|
| 37 | **Feito** (22/12; falta testar com um controle de verdade). **As dicas mostram teclas de teclado** para quem usa controle | Detectar o último aparelho usado e mostrar o botão certo | `settings.gd:312` | M | código |
| 38 | **Feito** (22/12; falta sentir com um controle de verdade). **Mira dura no controle**, sem vibração | Curva no analógico; vibração curta, com opção de desligar | `anteater.gd:286` | M | ver |
| 39 | **Feito** (22/12; falta o Caio ver). **Letras de 9 a 10 pixels** em 1280×720 | Tamanho mínimo maior; opção de tamanho do HUD | `hud.gd`, `objectives.gd` | M | ver |

## Decisões do Caio

1. **Terminar a demo apaga o jogo salvo** (`main.gd:623`): quem não achou as 6
   fantasiadas perde a coleção daquele jogo. **Decidido em 22/12: não apagar. Feito.**
2. **Formiga calma ganha nova chance de fugir ao ser mirada**
   (`ant_swarm.gd:602`). Corrigir deixa a Mira um pouco mais fácil. **Decidido
   em 22/12: corrigir. Feito.**

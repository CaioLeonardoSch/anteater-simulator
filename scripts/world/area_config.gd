extends RefCounted
## O tamanho e o desenho de uma área. Hoje só existe a área 1 (a clareira), e
## os valores padrão são os dela: sem trocar nada, o jogo é o de sempre. Um modo
## novo monta a sua área trocando estes valores antes de World.build() (veja
## docs/teste-de-peso.md, passo 3).

## Terreno (terrain.gd): lado do quadrado (m, centrado na origem) e quantos
## pedaços por lado têm a malha, a colisão e a máscara pintada (trilhas etc.).
var terrain_size := 160.0
var terrain_res := 256
var collision_res := 160
var mask_res := 512
## Até onde o chão fica baixo antes de começar a subir para os paredões (m).
var play_radius := 22.0
## Chão das formigas que passeiam (ant_ground.gd): lado (m) e texels por lado.
var ground_size := 64.0
var ground_res := 512
## Altura do chão para as formigas de campo (ant_field.gd): lado (m) e texels
## por lado.
var field_height_size := 160.0
var field_height_res := 256
## Raio da clareira, até o pé dos paredões (cliffs.gd).
var clearing_radius := 26.0
## Até onde vai o capim (m do centro, grass.gd): a clareira e a passagem para a
## área 2.
var grass_extent := 44.0

## Formigueiros (world.gd): nome, posição (x, z) e tamanho. 5 pequenos
## ("small", câmaras que Cavar já abre) perto da caverna, 2 médios ("medium",
## câmaras grandes, que pedem Fundura 1) e o grande ("big", com a rainha, que
## pede Fundura 2) do lado da saída para a área 2.
var nest_layout: Array = [
	{"name": "Formigueiro Leste", "pos": Vector2(14, 3), "kind": "small"},
	{"name": "Formigueiro Nordeste", "pos": Vector2(9, -11), "kind": "small"},
	{"name": "Formigueiro Sudeste", "pos": Vector2(6, 14), "kind": "small"},
	{"name": "Formigueiro Norte", "pos": Vector2(-3, -18), "kind": "small"},
	{"name": "Formigueiro do Centro", "pos": Vector2(2, 1), "kind": "small"},
	{"name": "Formigueiro Noroeste", "pos": Vector2(-9, -8), "kind": "medium"},
	{"name": "Formigueiro Sul", "pos": Vector2(-6, 17), "kind": "medium"},
	{"name": "Formigueiro da Rainha", "pos": Vector2(-15, 2), "kind": "big"},
]
## Arbustos onde as saúvas cortam folhas.
var food_layout: Array = [
	Vector2(10, -3), Vector2(-1, 9), Vector2(-15, -5), Vector2(2, -12), Vector2(-10, 10)]
## Trilhas: [formigueiro, arbusto].
var links: Array = [[0, 0], [1, 0], [1, 3], [2, 1], [3, 3], [4, 0], [4, 1],
	[5, 2], [5, 3], [6, 1], [6, 4], [7, 2], [7, 4]]
## Trilha de referência para espalhar as câmaras do campo (formigueiro Leste ->
## arbusto 0).
var start_link: Array = [0, 0]
## Câmaras sozinhas no meio do campo, longe das trilhas (as formigas saem delas
## para passear): quantas, no máximo quantas por formigueiro, a distância
## mínima entre elas (m), o anel onde podem ficar (m do centro) e quantas
## tentativas para achar os lugares.
var satellite_count := 12
var satellites_per_nest := 2
var satellite_spacing := 6.0
var satellite_min_radius := 5.0
var satellite_max_radius := 22.0
var satellite_tries := 400

## Insetos ao todo (cada rainha vale 200) e como cada formigueiro reparte os
## seus: nas trilhas, passeando em volta das câmaras do campo e (o resto, 45%)
## morando nas câmaras.
var total_insects := 10000
var trail_share := 0.2
var roam_share := 0.35

## Ipês-marco em lugar fixo (vegetation.gd, build_landmarks), só para a cor que o
## sorteio do mapa não conseguiu pôr: "kind" ("ipe" = amarelo, "ipe_roxo"), "pos"
## (x, z) e "seed" (forma e giro). Na área 1, um de cada lado para quem sai da
## caverna: o roxo na beira da lagoa e o amarelo ao sul.
var landmark_trees: Array = [
	{"kind": "ipe", "pos": Vector2(0.7, 17.0), "seed": 23},
	{"kind": "ipe_roxo", "pos": Vector2(-16.5, -15.8), "seed": 39},
]

## Árvores de enfeite espalhadas pela clareira (vegetation.gd; a área 1 não
## tem) e, se > 0, quantos modelos diferentes (as outras repetem esses).
var decor_trees := 0
var decor_models := 0

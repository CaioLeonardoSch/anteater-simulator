extends RefCounted
## A área do teste de peso (docs/teste-de-peso.md, passo 4). Só existe com
## --peso=N; é descartável, o que importa são os números.
##
## Uns 250 m de ponta a ponta, com penhascos só em volta e a caverna, e o
## desenho de formigueiros da área 1 repetido em blocos de 50 m (5 x 5; o que
## cai fora da clareira fica de fora). O bloco do meio vem primeiro e fica
## igual à área 1, nos mesmos lugares.

const AreaConfig := preload("res://scripts/world/area_config.gd")

## Raio da clareira (m), até o pé dos paredões.
const RADIUS := 125.0
## Lado de cada bloco (m) e blocos por lado.
const BLOCK := 50.0
const GRID := 5
## Formigueiros e arbustos ficam pelo menos isto (m) longe do pé dos paredões.
const EDGE_GAP := 12.0
## Lado do terreno (a clareira mais o platô) e do chão das formigas que
## passeiam (m); a densidade de pontos é a de hoje.
const TERRAIN_SIZE := 320.0
const GROUND_SIZE := 256.0


## `trail_share` e `roam_share`: a parte de cada formigueiro nas trilhas e
## passeando (o resto mora nas câmaras). `trees`: árvores de enfeite; `models`
## > 0 = só essa quantidade de modelos, repetidos.
static func make(total: int, trail_share: float, roam_share: float, trees: int, models: int) -> AreaConfig:
	var area := AreaConfig.new()
	var one := AreaConfig.new()
	area.landmark_trees = []
	area.clearing_radius = RADIUS
	area.play_radius = RADIUS - (one.clearing_radius - one.play_radius)
	area.grass_extent = RADIUS + (one.grass_extent - one.clearing_radius)
	area.terrain_size = TERRAIN_SIZE
	area.terrain_res = _same_density(one.terrain_res, one.terrain_size, TERRAIN_SIZE)
	area.collision_res = _same_density(one.collision_res, one.terrain_size, TERRAIN_SIZE)
	area.mask_res = _same_density(one.mask_res, one.terrain_size, TERRAIN_SIZE)
	area.field_height_size = TERRAIN_SIZE
	area.field_height_res = _same_density(one.field_height_res, one.field_height_size, TERRAIN_SIZE)
	area.ground_size = GROUND_SIZE
	area.ground_res = _same_density(one.ground_res, one.ground_size, GROUND_SIZE)
	# Os blocos, do meio para fora.
	var offsets: Array[Vector2] = []
	var half := (GRID - 1) * 0.5
	for bz in GRID:
		for bx in GRID:
			offsets.append(Vector2((bx - half) * BLOCK, (bz - half) * BLOCK))
	offsets.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if absf(a.length() - b.length()) > 0.01:
			return a.length() < b.length()
		return a.angle() < b.angle())
	var limit := RADIUS - EDGE_GAP
	var nests: Array = []
	var foods: Array = []
	var links: Array = []
	var blocks := 0
	for bi in offsets.size():
		var off := offsets[bi]
		var nest_of := {}
		for i in one.nest_layout.size():
			var n: Dictionary = one.nest_layout[i]
			var p: Vector2 = n.pos + off
			if p.length() > limit:
				continue
			nest_of[i] = nests.size()
			var label: String = n.name if bi == 0 else "%s %d" % [n.name, bi + 1]
			nests.append({"name": label, "pos": p, "kind": n.kind})
		var food_of := {}
		for j in one.food_layout.size():
			var f: Vector2 = one.food_layout[j] + off
			if f.length() > limit:
				continue
			food_of[j] = foods.size()
			foods.append(f)
		for l in one.links:
			if nest_of.has(l[0]) and food_of.has(l[1]):
				links.append([nest_of[l[0]], food_of[l[1]]])
		if not nest_of.is_empty():
			blocks += 1
	area.nest_layout = nests
	area.food_layout = foods
	area.links = links
	area.start_link = one.start_link
	# Câmaras do campo: na mesma conta da área 1 (12 para 8 formigueiros), pela
	# clareira inteira.
	area.satellite_count = int(round(one.satellite_count * nests.size() / float(one.nest_layout.size())))
	area.satellite_max_radius = RADIUS - (one.clearing_radius - one.satellite_max_radius)
	area.satellite_tries = one.satellite_tries * blocks
	area.total_insects = total
	area.trail_share = trail_share
	area.roam_share = roam_share
	area.decor_trees = trees
	area.decor_models = models
	print("[peso] %d blocos, %d formigueiros, %d arbustos, %d trilhas, %d câmaras do campo; %d insetos (%.0f%% trilhas, %.0f%% passeando); %d árvores de enfeite%s" % [
		blocks, nests.size(), foods.size(), links.size(), area.satellite_count, total,
		trail_share * 100.0, roam_share * 100.0, trees,
		(" (%d modelos)" % models) if models > 0 else " (cada uma a sua)"])
	return area


static func _same_density(res: int, size: float, new_size: float) -> int:
	return int(round(res * new_size / size))

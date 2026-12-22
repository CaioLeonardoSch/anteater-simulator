extends Node3D
## Campo de capim e flores: instâncias em blocos (MultiMesh).
## Duas camadas: capim denso perto do jogador (some suavemente a ~25 m) e
## capim espaçado até o horizonte. Assim o campo é cheio sem pesar na placa de vídeo.

const Props := preload("res://scripts/world/props.gd")

const CHUNK := 16.0
## O capim de perto é repartido em blocos menores: a troca de modelo segue o
## jogador mais de perto, e sobra menos capim invisível no fim da vista.
const NEAR_BLOCK := 8.0
## Blocos com o centro além disto (m) usam a touceira leve. O capim de perto
## some aos ~26 m; o de longe vai até o fim da vista (64 m no Ultra). Assim
## nenhuma touceira leve chega a menos de 10 m da câmera.
const LITE_NEAR := 18.0
const LITE_FAR := 26.0
## Margem da troca (m): o bloco vira leve um pouco depois do ponto e volta um
## pouco antes, para não ficar trocando com o jogador parado na divisa.
const LITE_MARGIN := 1.5
## Sombra do capim (sombras na Alta e na Ultra): só das touceiras de perto, todas
## com a mesma malha leve (um desenho por bloco; na sombra não se nota). Ela
## encolhe entre estas distâncias (m), sem corte à vista.
const SHADOW_FADE := Vector2(7.0, 11.0)
## Folga no fim da vista (fração do bloco): o bloco fica até o capim da ponta
## dele sumir no fade.
const PAD := 0.75

var _shadows: Array[MultiMeshInstance3D] = []


func build(terrain, mats, rng: RandomNumberGenerator, density_mult: float, view_dist: float) -> void:
	# Cada touceira tem a versão cheia (perto) e a leve (longe), iguais no formato.
	var variants: Array[ArrayMesh] = []
	var lite: Array[ArrayMesh] = []
	for v in [[12, false], [15, false], [10, true]]:
		var state := rng.state
		variants.append(Props.build_grass_clump(rng, v[0], v[1]))
		rng.state = state
		lite.append(Props.build_grass_clump(rng, v[0], v[1], true))
	var flower_meshes: Array[ArrayMesh] = [Props.build_flower_mesh(0), Props.build_flower_mesh(1)]
	var patch := FastNoiseLite.new()
	patch.seed = rng.randi()
	patch.frequency = 0.045
	var flower_colors: Array[Color] = [
		Color(0.98, 0.78, 0.18), Color(0.98, 0.95, 0.88), Color(0.72, 0.52, 0.86),
		Color(0.97, 0.52, 0.22), Color(0.98, 0.70, 0.82)]
	var far_mat: ShaderMaterial = mats.grass
	far_mat.set_shader_parameter("fade_end", view_dist)
	far_mat.set_shader_parameter("fade_start", view_dist * 0.72)
	var near_dist := minf(26.0, view_dist * 0.6)
	var near_mat := far_mat.duplicate() as ShaderMaterial
	near_mat.set_shader_parameter("fade_end", near_dist)
	near_mat.set_shader_parameter("fade_start", near_dist * 0.7)
	var shadow_mat := far_mat.duplicate() as ShaderMaterial
	shadow_mat.set_shader_parameter("fade_start", SHADOW_FADE.x)
	shadow_mat.set_shader_parameter("fade_end", SHADOW_FADE.y)
	var flower_mat: ShaderMaterial = mats.flower
	flower_mat.set_shader_parameter("fade_end", near_dist * 1.2)
	flower_mat.set_shader_parameter("fade_start", near_dist * 0.8)
	# "lite": a partir de que distância (do centro do bloco) usa a touceira leve.
	var layers := [
		{"density": 1.1, "mat": far_mat, "range": view_dist, "scale": 1.12, "lite": LITE_FAR, "block": CHUNK},
		{"density": 3.0 * density_mult, "mat": near_mat, "range": near_dist, "scale": 1.0, "lite": LITE_NEAR, "block": NEAR_BLOCK},
	]
	var flowers_per_chunk := int(CHUNK * CHUNK * 0.16 * density_mult)
	# Até onde vai o capim (m do centro): vem da área (na área 1, a clareira e a
	# passagem para a área 2).
	var extent: float = terrain.area.grass_extent
	var n := int(ceil(extent * 2.0 / CHUNK))
	for cz in n:
		for cx in n:
			var x0 := -extent + cx * CHUNK
			var z0 := -extent + cz * CHUNK
			var center := Vector2(x0 + CHUNK * 0.5, z0 + CHUNK * 0.5)
			if center.length() > extent + CHUNK * 0.5:
				continue
			for layer in layers:
				# Três listas (uma por variante) para cada bloco dentro deste pedaço.
				var block: float = layer.block
				var side := int(CHUNK / block)
				var lists: Array = []
				for _b in side * side * 3:
					lists.append([])
				var count := int(CHUNK * CHUNK * float(layer.density))
				for _k in count:
					var x := x0 + rng.randf() * CHUNK
					var z := z0 + rng.randf() * CHUNK
					if Vector2(x, z).length() > extent:
						continue
					var trail: float = terrain.mask_value(x, z, 0)
					var clear: float = terrain.mask_value(x, z, 1)
					var obstacle: float = terrain.mask_value(x, z, 2)
					if trail > 0.3 or clear > 0.25 or obstacle > 0.35:
						continue
					var pn := patch.get_noise_2d(x, z) * 0.5 + 0.5
					var h := lerpf(0.22, 0.6, pn) * rng.randf_range(0.8, 1.15) * float(layer.scale)
					if trail > 0.0:
						h *= lerpf(1.0, 0.45, trail / 0.3)
					var y: float = terrain.get_height(x, z) - 0.02
					var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(
						Vector3(h * rng.randf_range(0.85, 1.2), h, h * rng.randf_range(0.85, 1.2)))
					var v := 2 if rng.randf() < 0.14 else (rng.randi() % 2)
					var b := mini(int((z - z0) / block), side - 1) * side + mini(int((x - x0) / block), side - 1)
					lists[b * 3 + v].append(Transform3D(basis, Vector3(x, y, z)))
				for k in lists.size():
					if lists[k].is_empty():
						continue
					var v := k % 3
					var split: float = layer.lite
					var end := float(layer.range) + block * PAD
					if split >= end:
						_add_multimesh(variants[v], lists[k], layer.mat, 0.0, end)
					else:
						_add_multimesh(variants[v], lists[k], layer.mat, 0.0, split)
						_add_multimesh(lite[v], lists[k], layer.mat, split, end)
				if block < CHUNK:
					for b in side * side:
						var all: Array = lists[b * 3] + lists[b * 3 + 1] + lists[b * 3 + 2]
						if all.is_empty():
							continue
						var s := _add_multimesh(lite[0], all, shadow_mat, 0.0, SHADOW_FADE.y + block * PAD)
						s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
						_shadows.append(s)
			# [touceirinhas de cinco pétalas, margaridas]
			var flowers: Array = [[], []]
			var colors: Array = [[], []]
			for _k in flowers_per_chunk:
				var x := x0 + rng.randf() * CHUNK
				var z := z0 + rng.randf() * CHUNK
				if Vector2(x, z).length() > extent - 4.0:
					continue
				if terrain.mask_value(x, z, 0) > 0.15 or terrain.mask_value(x, z, 1) > 0.2 or terrain.mask_value(x, z, 2) > 0.3:
					continue
				var s := rng.randf_range(0.9, 1.6)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
				# O tipo vem da posição (não gasta o sorteio do mapa): 3 em 10 são margaridas.
				var kind := 1 if fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0) < 0.3 else 0
				flowers[kind].append(Transform3D(basis, Vector3(x, terrain.get_height(x, z) - 0.01, z)))
				colors[kind].append(flower_colors[rng.randi() % flower_colors.size()])
			for kind in 2:
				if not flowers[kind].is_empty():
					_add_multimesh(flower_meshes[kind], flowers[kind], flower_mat, 0.0, near_dist * 1.2 + CHUNK * PAD, colors[kind])
	_update_shadows()
	Settings.changed.connect(_update_shadows)


func _update_shadows() -> void:
	for s in _shadows:
		s.visible = Settings.shadow_quality >= 2


## Mostra o bloco quando o centro dele está entre `from_dist` e `view_dist`. As
## duas versões de um bloco têm a mesma caixa: a distância é medida do meio dela,
## e a troca sai no mesmo quadro (sem buraco nem capim em dobro).
func _add_multimesh(mesh: Mesh, xforms: Array, mat: Material, from_dist: float, view_dist: float,
		custom: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	var box := AABB(xforms[0].origin, Vector3.ZERO)
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		box = box.expand(xforms[i].origin)
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, custom[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = view_dist
	mmi.visibility_range_begin = from_dist
	mmi.visibility_range_begin_margin = LITE_MARGIN if from_dist > 0.0 else 0.0
	mmi.visibility_range_end_margin = LITE_MARGIN
	# (a folga cobre a altura do capim, os pendões e o balanço)
	mmi.custom_aabb = box.grow(1.3)
	add_child(mmi)
	return mmi

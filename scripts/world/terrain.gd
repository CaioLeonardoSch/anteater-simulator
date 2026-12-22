extends Node3D
## Terreno procedural do cerrado: relevo suave, malha visual, colisão e
## uma "máscara" (textura) que marca trilhas, clareiras e obstáculos.

## O tamanho vem da área (AreaConfig, em setup): lado do quadrado (m, centrado
## na origem), pedaços por lado da malha, da colisão e da máscara, e até onde o
## chão fica baixo antes de subir para os paredões.
var area
var size: float
var res: int
var collision_res: int
var mask_res: int
var play_radius: float

var heights := PackedFloat32Array()
var cell: float
var noise_big := FastNoiseLite.new()
var noise_small := FastNoiseLite.new()
var noise_ring := FastNoiseLite.new()
## Áreas planas: Vector3(x, z, raio).
var flat_spots: Array[Vector3] = []
var _flat_targets: Array[float] = []
## Áreas planas numa altura escolhida: Vector4(x, z, raio, altura) (caverna, passagem).
var flat_zones: Array[Vector4] = []
## Depressões (lagoas): Vector4(x, z, raio, profundidade).
var dips: Array[Vector4] = []
## Para achar depressa as áreas planas e as depressões perto de um ponto: uma
## grade de NEAR_CELL m em que cada célula guarda, em ordem, as que podem
## alcançá-la. A conta de cada ponto é a mesma, na mesma ordem; só deixa de
## olhar as longe (com 132 formigueiros, olhar todas levava uns 4 s).
const NEAR_CELL := 8.0
var _near_n := 0
var _near_spots: Array[PackedInt32Array] = []
var _near_zones: Array[PackedInt32Array] = []
var _near_dips: Array[PackedInt32Array] = []

var mask_data := PackedByteArray()
var mask_texture: ImageTexture
var mesh_instance: MeshInstance3D


func setup(seed_value: int, spots: Array[Vector3], area_config) -> void:
	area = area_config
	size = area.terrain_size
	res = area.terrain_res
	collision_res = area.collision_res
	mask_res = area.mask_res
	play_radius = area.play_radius
	cell = size / res
	noise_big.seed = seed_value
	noise_big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_big.frequency = 0.012
	noise_big.fractal_octaves = 3
	noise_small.seed = seed_value + 17
	noise_small.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise_small.frequency = 0.07
	noise_small.fractal_octaves = 2
	noise_ring.seed = seed_value + 99
	noise_ring.frequency = 0.02
	flat_spots = spots
	_near_n = 0
	_flat_targets.clear()
	for s in flat_spots:
		_flat_targets.append(_base_height(s.x, s.y))
	mask_data.resize(mask_res * mask_res * 4)
	mask_data.fill(0)


func _base_height(x: float, z: float) -> float:
	var h := noise_big.get_noise_2d(x, z) * 2.4 + noise_small.get_noise_2d(x, z) * 0.3
	var r := sqrt(x * x + z * z)
	var rise := smoothstep(play_radius - 4.0, play_radius + 26.0, r)
	h += rise * (6.0 + 4.0 * noise_ring.get_noise_2d(x, z))
	return h


func height_fn(x: float, z: float) -> float:
	if _near_n == 0:
		_index_near()
	var ci := _near_cell(z) * _near_n + _near_cell(x)
	var h := _base_height(x, z)
	for i in _near_spots[ci]:
		var s := flat_spots[i]
		var d := Vector2(x - s.x, z - s.y).length()
		if d < s.z:
			var w := 1.0 - smoothstep(s.z * 0.55, s.z, d)
			h = lerpf(h, _flat_targets[i], w)
	for j in _near_zones[ci]:
		var f := flat_zones[j]
		var d := Vector2(x - f.x, z - f.y).length()
		if d < f.z:
			h = lerpf(h, f.w, 1.0 - smoothstep(f.z * 0.55, f.z, d))
	# Lobos da mesma lagoa se sobrepõem: vale o mais fundo (não somam).
	var dip := 0.0
	for j in _near_dips[ci]:
		var dp := dips[j]
		var d := Vector2(x - dp.x, z - dp.y).length()
		if d < dp.z:
			var k := 1.0 - (d / dp.z) * (d / dp.z)
			dip = maxf(dip, dp.w * k * k)
	return h - dip


## Monta a grade de NEAR_CELL m (veja _near_n); é refeita quando entra uma
## área plana ou uma depressão.
func _index_near() -> void:
	_near_n = maxi(int(ceil(size / NEAR_CELL)), 1)
	_near_spots = _near_lists(flat_spots)
	_near_zones = _near_lists(flat_zones)
	_near_dips = _near_lists(dips)


## Para cada célula, em ordem, as áreas (x, z, raio) que podem chegar até ela,
## com meio metro de sobra (os pontos de fora da grade usam a célula da beira).
func _near_lists(items: Array) -> Array[PackedInt32Array]:
	var cells: Array[PackedInt32Array] = []
	for _c in _near_n * _near_n:
		cells.append(PackedInt32Array())
	for k in items.size():
		var it = items[k]
		var r: float = it.z + 0.5
		var x0 := _near_cell(it.x - r)
		var x1 := _near_cell(it.x + r)
		for cz in range(_near_cell(it.y - r), _near_cell(it.y + r) + 1):
			for cx in range(x0, x1 + 1):
				var l := cells[cz * _near_n + cx]
				l.append(k)
				cells[cz * _near_n + cx] = l
	return cells


func _near_cell(v: float) -> int:
	return clampi(int(floor((v + size * 0.5) / NEAR_CELL)), 0, _near_n - 1)


## Altura do relevo antes de qualquer ajuste (para escolher a altura de uma área plana).
func natural_height(x: float, z: float) -> float:
	return _base_height(x, z)


## Deixa o chão plano nessa altura (precisa ser chamado antes de build()).
func add_flat_zone(x: float, z: float, radius: float, target_y: float) -> void:
	flat_zones.append(Vector4(x, z, radius, target_y))
	_near_n = 0


## Afunda o chão numa bacia redonda (lagoa). Antes de build().
func add_dip(x: float, z: float, radius: float, depth: float) -> void:
	dips.append(Vector4(x, z, radius, depth))
	_near_n = 0


func build(material: Material) -> void:
	# A máscara (trilhas etc.) cobre o terreno todo.
	if material is ShaderMaterial:
		material.set_shader_parameter("map_size", Vector2(size, size))
	var n := res + 1
	heights.resize(n * n)
	for j in n:
		var z := -size * 0.5 + j * cell
		for i in n:
			heights[j * n + i] = height_fn(-size * 0.5 + i * cell, z)
	_build_mesh(material)
	_build_collision()


## Altura interpolada (bilinear) em qualquer ponto do mapa.
## (ant_swarm.gd, _surface, repete esta conta: mudou aqui, mude lá.)
func get_height(x: float, z: float) -> float:
	var n := res + 1
	var fx := clampf((x + size * 0.5) / cell, 0.0, res - 0.001)
	var fz := clampf((z + size * 0.5) / cell, 0.0, res - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var i0 := iz * n + ix
	var h00 := heights[i0]
	var h10 := heights[i0 + 1]
	var h01 := heights[i0 + n]
	var h11 := heights[i0 + n + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func get_normal(x: float, z: float) -> Vector3:
	var e := cell
	var hl := get_height(x - e, z)
	var hr := get_height(x + e, z)
	var hd := get_height(x, z - e)
	var hu := get_height(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()


func _build_mesh(material: Material) -> void:
	var n := res + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	for j in n:
		for i in n:
			var idx := j * n + i
			var x := -size * 0.5 + i * cell
			var z := -size * 0.5 + j * cell
			verts[idx] = Vector3(x, heights[idx], z)
			var hl := heights[j * n + maxi(i - 1, 0)]
			var hr := heights[j * n + mini(i + 1, res)]
			var hd := heights[maxi(j - 1, 0) * n + i]
			var hu := heights[mini(j + 1, res) * n + i]
			norms[idx] = Vector3(hl - hr, 2.0 * cell, hd - hu).normalized()
			uvs[idx] = Vector2(x, z) * 0.25
	var idxs := PackedInt32Array()
	idxs.resize(res * res * 6)
	var k := 0
	for j in res:
		for i in res:
			var a := j * n + i
			var b := a + 1
			var c := a + n + 1
			var d := a + n
			idxs[k] = a
			idxs[k + 1] = b
			idxs[k + 2] = c
			idxs[k + 3] = a
			idxs[k + 4] = c
			idxs[k + 5] = d
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idxs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "TerrainMesh"
	mesh_instance.mesh = mesh
	# A sombra do chão sai de uma cópia 4 vezes mais grossa (abaixo).
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_instance)
	_build_shadow_mesh()


## Sombra do chão: o terreno numa grade 4x mais grossa (1/16 dos triângulos),
## um pouco afundada para não sombrear o chão de verdade por engano. O chão
## quase não faz sombra em si mesmo (as encostas são suaves), mas a sombra é
## desenhada até 4 vezes por quadro, então a malha cheia custava caro.
func _build_shadow_mesh() -> void:
	const STEP := 4
	const SINK := 0.15
	var n := res + 1
	var m := res / STEP + 1
	var verts := PackedVector3Array()
	verts.resize(m * m)
	for j in m:
		for i in m:
			var h := heights[(j * STEP) * n + i * STEP]
			verts[j * m + i] = Vector3(-size * 0.5 + i * STEP * cell, h - SINK, -size * 0.5 + j * STEP * cell)
	var idxs := PackedInt32Array()
	for j in m - 1:
		for i in m - 1:
			var a := j * m + i
			idxs.append_array([a, a + 1, a + m + 1, a, a + m + 1, a + m])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = idxs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "TerrainShadow"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(mi)


func _build_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "TerrainBody"
	var shape := HeightMapShape3D.new()
	var n := collision_res + 1
	shape.map_width = n
	shape.map_depth = n
	var data := PackedFloat32Array()
	data.resize(n * n)
	var step := size / collision_res
	for j in n:
		for i in n:
			data[j * n + i] = get_height(-size * 0.5 + i * step, -size * 0.5 + j * step)
	shape.map_data = data
	var col := CollisionShape3D.new()
	col.shape = shape
	col.scale = Vector3(step, 1.0, step)
	body.add_child(col)
	add_child(body)


# ------------------------------------------------------------------ Máscara

func _mask_px(x: float, z: float) -> Vector2:
	return Vector2((x / size + 0.5) * mask_res, (z / size + 0.5) * mask_res)


## Pinta um círculo suave num canal da máscara (0 = trilha, 1 = clareira, 2 = obstáculo).
func mask_paint(x: float, z: float, radius: float, channel: int, strength: float = 1.0) -> void:
	var c := _mask_px(x, z)
	var rp := radius / size * mask_res
	var x0 := maxi(int(c.x - rp - 1), 0)
	var x1 := mini(int(c.x + rp + 1), mask_res - 1)
	var y0 := maxi(int(c.y - rp - 1), 0)
	var y1 := mini(int(c.y + rp + 1), mask_res - 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var d := Vector2(px + 0.5, py + 0.5).distance_to(c) / maxf(rp, 0.001)
			if d >= 1.0:
				continue
			var v := int(clampf((1.0 - d * d) * strength * 1.6, 0.0, 1.0) * 255.0)
			var idx := (py * mask_res + px) * 4 + channel
			if v > mask_data[idx]:
				mask_data[idx] = v


func mask_value(x: float, z: float, channel: int) -> float:
	var c := _mask_px(x, z)
	var px := clampi(int(c.x), 0, mask_res - 1)
	var py := clampi(int(c.y), 0, mask_res - 1)
	return mask_data[(py * mask_res + px) * 4 + channel] / 255.0


func finalize_mask() -> ImageTexture:
	var img := Image.create_from_data(mask_res, mask_res, false, Image.FORMAT_RGBA8, mask_data)
	mask_texture = ImageTexture.create_from_image(img)
	return mask_texture

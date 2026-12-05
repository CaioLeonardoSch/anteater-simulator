extends RefCounted
## Construtor de malhas procedurais (formas suaves, nada de low poly).
## Acumula vértices em arrays compactos e gera um ArrayMesh com cores
## e canais CUSTOM0/CUSTOM1 opcionais (usados para animar formigas no shader).


var verts := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var custom0 := PackedFloat32Array()
var custom1 := PackedFloat32Array()
var indices := PackedInt32Array()

var use_custom0 := false
var use_custom1 := false
var use_uv2 := false

var color := Color.WHITE
var c0 := Color(0, 0, 0, 0)
var c1 := Color(0, 0, 0, 0)
var uv2 := Vector2.ZERO
## Transformação aplicada a tudo o que for adicionado (posição e normal).
var xform := Transform3D.IDENTITY


func vertex_count() -> int:
	return verts.size()


## Tudo o que este construtor guarda, para gravar num arquivo e voltar depois
## com set_state (teste de peso: veja PesoMounds). Sai a mesma malha.
func get_state() -> Array:
	return [verts, normals, colors, uvs, uv2s, custom0, custom1, indices,
		use_custom0, use_custom1, use_uv2, color, c0, c1, uv2, xform]


func set_state(s: Array) -> void:
	verts = s[0]
	normals = s[1]
	colors = s[2]
	uvs = s[3]
	uv2s = s[4]
	custom0 = s[5]
	custom1 = s[6]
	indices = s[7]
	use_custom0 = s[8]
	use_custom1 = s[9]
	use_uv2 = s[10]
	color = s[11]
	c0 = s[12]
	c1 = s[13]
	uv2 = s[14]
	xform = s[15]


func add_vertex(p: Vector3, n: Vector3, uv: Vector2 = Vector2.ZERO) -> int:
	verts.append(xform * p)
	normals.append((xform.basis * n).normalized())
	uvs.append(uv)
	colors.append(color)
	if use_uv2:
		uv2s.append(uv2)
	if use_custom0:
		custom0.append(c0.r)
		custom0.append(c0.g)
		custom0.append(c0.b)
		custom0.append(c0.a)
	if use_custom1:
		custom1.append(c1.r)
		custom1.append(c1.g)
		custom1.append(c1.b)
		custom1.append(c1.a)
	return verts.size() - 1


## Triângulo com vértices em sentido anti-horário vistos de fora.
## (O Godot usa sentido horário para a face da frente, então invertemos aqui.)
func add_tri(a: int, b: int, c: int) -> void:
	indices.append(a)
	indices.append(c)
	indices.append(b)


func add_quad(a: int, b: int, c: int, d: int) -> void:
	add_tri(a, b, c)
	add_tri(a, c, d)


## Recalcula normais pela média das faces (para malhas deformadas por ruído),
## dos vértices a partir de `from_vertex`, com os triângulos que começam neles.
## `from_index`: o tamanho de `indices` quando o vértice `from_vertex` foi
## criado. Os triângulos de antes só usam vértices anteriores (ficariam de
## fora de qualquer jeito), então não precisam ser varridos: sem isso, cada
## pedaço novo (um torrão, um olheiro) varria a malha inteira de novo.
func recompute_normals(from_vertex: int = 0, from_index: int = 0) -> void:
	var acc := PackedVector3Array()
	acc.resize(maxi(verts.size() - from_vertex, 0))
	for i in range(from_index, indices.size(), 3):
		var ia := indices[i]
		if ia < from_vertex:
			continue
		var ib := indices[i + 1]
		var ic := indices[i + 2]
		var n := (verts[ic] - verts[ia]).cross(verts[ib] - verts[ia])
		acc[ia - from_vertex] += n
		# Os de antes de `from_vertex` não mudam (a conta deles se perdia).
		if ib >= from_vertex:
			acc[ib - from_vertex] += n
		if ic >= from_vertex:
			acc[ic - from_vertex] += n
	for i in acc.size():
		if acc[i].length_squared() > 0.0:
			normals[from_vertex + i] = acc[i].normalized()


func commit(mesh: ArrayMesh = null, material: Material = null) -> ArrayMesh:
	if mesh == null:
		mesh = ArrayMesh.new()
	if verts.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	if use_uv2:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
	var flags := 0
	if use_custom0:
		arrays[Mesh.ARRAY_CUSTOM0] = custom0
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	if use_custom1:
		arrays[Mesh.ARRAY_CUSTOM1] = custom1
		flags |= Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	if material:
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh


func clear() -> void:
	verts.clear()
	normals.clear()
	colors.clear()
	uvs.clear()
	uv2s.clear()
	custom0.clear()
	custom1.clear()
	indices.clear()


# ------------------------------------------------------------------ Formas

## Elipsoide suave. `basis` orienta os raios; `taper` afina um dos polos (-1..1).
func add_ellipsoid(center: Vector3, radii: Vector3, rings: int = 14, segments: int = 20,
		basis: Basis = Basis.IDENTITY, taper: float = 0.0) -> void:
	var start := verts.size()
	for i in rings + 1:
		var v := float(i) / rings
		var theta := v * PI
		var y := cos(theta)
		var r := sin(theta)
		var t := 1.0 + taper * y
		for j in segments + 1:
			var u := float(j) / segments
			var phi := u * TAU
			var local := Vector3(r * cos(phi) * t, y, r * sin(phi) * t)
			var p := local * radii
			var n := Vector3(local.x / radii.x, local.y / radii.y, local.z / radii.z)
			add_vertex(center + basis * p, (basis * n).normalized(), Vector2(u, v))
	var row := segments + 1
	for i in rings:
		for j in segments:
			var a := start + i * row + j
			var b := a + 1
			var c := a + row + 1
			var d := a + row
			# Anti-horário visto de fora.
			add_quad(a, b, c, d)


## Tubo suave ao longo de uma curva (troncos, pernas, antenas, cauda).
func add_tube(points: PackedVector3Array, radii: PackedFloat32Array, sides: int = 10,
		cap_start: bool = true, cap_end: bool = true, v_scale: float = 1.0) -> void:
	var count := points.size()
	if count < 2:
		return
	var tangents := PackedVector3Array()
	tangents.resize(count)
	for i in count:
		var t: Vector3
		if i == 0:
			t = points[1] - points[0]
		elif i == count - 1:
			t = points[i] - points[i - 1]
		else:
			t = points[i + 1] - points[i - 1]
		tangents[i] = t.normalized()
	# Transporte paralelo para evitar torções.
	var normal := tangents[0].cross(Vector3.UP)
	if normal.length_squared() < 0.0001:
		normal = tangents[0].cross(Vector3.RIGHT)
	normal = normal.normalized()
	var start := verts.size()
	var length_acc := 0.0
	for i in count:
		if i > 0:
			var axis := tangents[i - 1].cross(tangents[i])
			if axis.length_squared() > 0.000001:
				var ang := tangents[i - 1].angle_to(tangents[i])
				normal = normal.rotated(axis.normalized(), ang)
			length_acc += points[i].distance_to(points[i - 1])
		var binormal := tangents[i].cross(normal).normalized()
		var nrm := binormal.cross(tangents[i]).normalized()
		for s in sides + 1:
			var a := TAU * float(s) / sides
			var dir := nrm * cos(a) + binormal * sin(a)
			add_vertex(points[i] + dir * radii[i], dir, Vector2(float(s) / sides, length_acc * v_scale))
	var row := sides + 1
	for i in count - 1:
		for s in sides:
			var a := start + i * row + s
			var b := a + 1
			var c := a + row + 1
			var d := a + row
			add_quad(a, b, c, d)
	if cap_start:
		_add_cap(points[0], -tangents[0], start, sides, radii[0], true)
	if cap_end:
		_add_cap(points[count - 1], tangents[count - 1], start + (count - 1) * row, sides, radii[count - 1], false)


func _add_cap(center: Vector3, dir: Vector3, ring_start: int, sides: int, radius: float, flip: bool) -> void:
	# Tampa arredondada (meia esfera achatada) para pontas suaves.
	var tip := add_vertex(center + dir * radius * 0.6, dir, Vector2(0.5, 0.5))
	for s in sides:
		var a := ring_start + s
		var b := ring_start + s + 1
		if flip:
			add_tri(tip, b, a)
		else:
			add_tri(tip, a, b)


## Esfera geodésica (icosfera) deformada por ruído: rochas, copas, cupinzeiros.
func add_blob(center: Vector3, radii: Vector3, noise: FastNoiseLite, amount: float,
		subdiv: int = 3, noise_scale: float = 1.0, basis: Basis = Basis.IDENTITY,
		flatten_bottom: float = -10.0) -> void:
	var ico := _icosphere(subdiv)
	var pts: PackedVector3Array = ico[0]
	var tris: PackedInt32Array = ico[1]
	var start := verts.size()
	var first := indices.size()
	for p in pts:
		var d := 1.0
		if noise:
			var q := p * noise_scale + center * 0.37
			d += amount * noise.get_noise_3d(q.x * 10.0, q.y * 10.0, q.z * 10.0)
		var lp := p * d * radii
		if lp.y < flatten_bottom:
			lp.y = flatten_bottom + (lp.y - flatten_bottom) * 0.15
		var uv := Vector2(atan2(p.z, p.x) / TAU + 0.5, acos(clampf(p.y, -1.0, 1.0)) / PI)
		add_vertex(center + basis * lp, basis * p, uv)
	for i in range(0, tris.size(), 3):
		add_tri(start + tris[i], start + tris[i + 1], start + tris[i + 2])
	recompute_normals(start, first)


## Pedra lascada e gasta: uma esfera cortada por planos (faces mais retas) e
## depois alisada `round_passes` vezes, para as quinas ficarem roliças, como
## pedra que rolou do paredão e pegou chuva; `wedge` levanta um dos lados
## (para topo e pé não ficarem paralelos, com cara de pão). `planes` são Vector4(normal,
## distância) no espaço da esfera de raio 1, antes de esticar por `radii`. As
## quinas mais fechadas que `crease_deg` ficam marcadas na luz; o resto fica
## liso. O pé (do ponto mais baixo até a altura `base_y`) sai mais escuro pela
## cor de vértice.
func add_cut_stone(center: Vector3, radii: Vector3, planes: Array[Vector4], noise: FastNoiseLite,
		amount: float, noise_scale: float = 1.0, basis: Basis = Basis.IDENTITY,
		crease_deg: float = 38.0, base_y: float = 0.0, base_dark: float = 0.7,
		round_passes: int = 0, wedge: Vector2 = Vector2.ZERO) -> void:
	var ico := _icosphere(3)
	var src: PackedVector3Array = ico[0]
	var tris: PackedInt32Array = ico[1]
	var cut := PackedVector3Array()
	cut.resize(src.size())
	for i in src.size():
		var p := src[i]
		for pl in planes:
			var n := Vector3(pl.x, pl.y, pl.z)
			var over := p.dot(n) - pl.w
			if over > 0.0:
				p -= n * over
		cut[i] = p
	if round_passes > 0:
		var near: Array[PackedInt32Array] = []
		near.resize(src.size())
		for t in range(0, tris.size(), 3):
			for k in 3:
				near[tris[t + k]].append(tris[t + (k + 1) % 3])
				near[tris[t + k]].append(tris[t + (k + 2) % 3])
		for _pass in round_passes:
			var next := cut.duplicate()
			for i in cut.size():
				var avg := Vector3.ZERO
				for j in near[i]:
					avg += cut[j]
				next[i] = cut[i].lerp(avg / near[i].size(), 0.6)
			cut = next
	var pts := PackedVector3Array()
	pts.resize(src.size())
	for i in src.size():
		var p := cut[i]
		# Cunha: um lado sobe mais que o outro (o pé, em y = -0,5, fica onde está).
		p.y += (p.y + 0.5) * (p.x * wedge.x + p.z * wedge.y)
		if noise:
			var q := src[i] * noise_scale + center * 0.37
			p *= 1.0 + amount * noise.get_noise_3d(q.x * 10.0, q.y * 10.0, q.z * 10.0)
		pts[i] = center + basis * (p * radii)
	# Normal de cada face e as faces de cada ponto.
	var fn := PackedVector3Array()
	fn.resize(tris.size() / 3)
	var around: Array[PackedInt32Array] = []
	around.resize(pts.size())
	for f in fn.size():
		var a := pts[tris[f * 3]]
		var b := pts[tris[f * 3 + 1]]
		var c := pts[tris[f * 3 + 2]]
		fn[f] = (b - a).cross(c - a)
		for k in 3:
			around[tris[f * 3 + k]].append(f)
	var crease := cos(deg_to_rad(crease_deg))
	var lo := INF
	for p in pts:
		lo = minf(lo, p.y)
	var saved := color
	for f in fn.size():
		var mine := fn[f].normalized()
		var ids := PackedInt32Array()
		for k in 3:
			var vi := tris[f * 3 + k]
			var n := Vector3.ZERO
			for g in around[vi]:
				if fn[g].normalized().dot(mine) >= crease:
					n += fn[g]
			var p := pts[vi]
			var t := clampf((p.y - lo) / maxf(base_y - lo, 0.001), 0.0, 1.0)
			color = saved * lerpf(base_dark, 1.0, t)
			ids.append(add_vertex(p, n.normalized() if n != Vector3.ZERO else mine))
		add_tri(ids[0], ids[1], ids[2])
	color = saved


static var _ico_cache: Dictionary = {}

static func _icosphere(subdiv: int) -> Array:
	if _ico_cache.has(subdiv):
		return _ico_cache[subdiv]
	var t := (1.0 + sqrt(5.0)) / 2.0
	var pts := PackedVector3Array([
		Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)])
	for i in pts.size():
		pts[i] = pts[i].normalized()
	var tris := PackedInt32Array([
		0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11,
		1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9,
		4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for _s in subdiv:
		var cache := {}
		var new_tris := PackedInt32Array()
		for i in range(0, tris.size(), 3):
			var a := tris[i]
			var b := tris[i + 1]
			var c := tris[i + 2]
			var ab := _midpoint(pts, cache, a, b)
			var bc := _midpoint(pts, cache, b, c)
			var ca := _midpoint(pts, cache, c, a)
			new_tris.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		tris = new_tris
	# A tabela clássica já está em sentido anti-horário visto de fora.
	var result := [pts, tris]
	_ico_cache[subdiv] = result
	return result


static func _midpoint(pts: PackedVector3Array, cache: Dictionary, a: int, b: int) -> int:
	var key := mini(a, b) * 100000 + maxi(a, b)
	if cache.has(key):
		return cache[key]
	pts.append(((pts[a] + pts[b]) * 0.5).normalized())
	var idx := pts.size() - 1
	cache[key] = idx
	return idx


## Fita curva (folhas de capim, pétalas, asas): lista de pontos centrais e larguras.
func add_ribbon(points: PackedVector3Array, widths: PackedFloat32Array, side: Vector3,
		normal: Vector3, heights: PackedFloat32Array = PackedFloat32Array()) -> void:
	var start := verts.size()
	var count := points.size()
	for i in count:
		var v := float(i) / maxf(count - 1, 1)
		if heights.size() == count:
			v = heights[i]
		var w := widths[i] * 0.5
		if w <= 0.00001:
			add_vertex(points[i], normal, Vector2(0.5, v))
		else:
			add_vertex(points[i] - side * w, normal, Vector2(0.0, v))
			add_vertex(points[i] + side * w, normal, Vector2(1.0, v))
	# Monta triângulos considerando pontas de largura zero.
	var idx := start
	for i in count - 1:
		var w0 := widths[i] > 0.00001
		var w1 := widths[i + 1] > 0.00001
		if w0 and w1:
			add_quad(idx, idx + 1, idx + 3, idx + 2)
			idx += 2
		elif w0 and not w1:
			add_tri(idx, idx + 1, idx + 2)
			idx += 2
		elif not w0 and w1:
			add_tri(idx, idx + 2, idx + 1)
			idx += 1
		else:
			idx += 1


## Copia a malha com versões mais simples para longe (LOD automático do Godot:
## a placa de vídeo troca sozinha conforme o tamanho na tela, também nas sombras).
## Malhas pequenas ficam como estão.
static func with_lods(mesh: ArrayMesh, min_tris: int = 300) -> ArrayMesh:
	var tris := 0
	for s in mesh.get_surface_count():
		tris += mesh.surface_get_array_index_len(s) / 3
	if tris < min_tris or mesh.get_blend_shape_count() > 0:
		return mesh
	var im := ImporterMesh.new()
	for s in mesh.get_surface_count():
		im.add_surface(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s), [], {},
			mesh.surface_get_material(s), mesh.surface_get_name(s), mesh.surface_get_format(s))
	im.generate_lods(25.0, 60.0, [])
	var out := im.get_mesh()
	return out if out else mesh

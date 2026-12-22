extends RefCounted
## Constrói o que o tamanduá vê de si mesmo em primeira pessoa: o focinho
## comprido e peludo (no centro, embaixo) e as patas dianteiras com garras
## enormes (aparecem ao cavar). Medidas reais, no espaço da câmera (olhando -Z).

const MeshBuilder := preload("res://scripts/procedural/mesh_builder.gd")
const FUR_SHADER := preload("res://shaders/fur.gdshader")

## Ponta do focinho (boca), no espaço da câmera.
const MOUTH := Vector3(0.0, -0.158, -0.578)
const SNOUT_DIR := Vector3(0.0, 0.02, -1.0)

static var _strands: NoiseTexture2D


static func strand_texture() -> NoiseTexture2D:
	if _strands == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
		n.frequency = 0.06
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
		_strands = NoiseTexture2D.new()
		_strands.width = 256
		_strands.height = 256
		_strands.seamless = true
		_strands.normalize = true
		_strands.noise = n
	return _strands


static func fur_material(length: float, density: float, thickness: float = 0.65) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FUR_SHADER
	m.set_shader_parameter("fur_length", length)
	m.set_shader_parameter("density", density)
	m.set_shader_parameter("thickness", thickness)
	m.set_shader_parameter("strand_tex", strand_texture())
	return m


## Copia a geometria da camada base em várias cascas para o shader de pelo.
static func _shells(base: MeshBuilder, shells: int) -> MeshBuilder:
	var out := MeshBuilder.new()
	out.use_uv2 = true
	var n := base.verts.size()
	for k in shells + 1:
		var h := float(k) / shells
		var off := out.verts.size()
		for i in n:
			out.verts.append(base.verts[i])
			out.normals.append(base.normals[i])
			out.colors.append(base.colors[i])
			out.uvs.append(base.uvs[i])
			out.uv2s.append(Vector2(h, 0.0))
		for idx in base.indices:
			out.indices.append(idx + off)
	return out


static func _catmull(pts: Array[Vector3], per_seg: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in pts.size() - 1:
		var p0 := pts[maxi(i - 1, 0)]
		var p1 := pts[i]
		var p2 := pts[i + 1]
		var p3 := pts[mini(i + 2, pts.size() - 1)]
		for k in per_seg:
			var t := float(k) / per_seg
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
				+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(pts[pts.size() - 1])
	return out


static func build_snout(shells: int = 18) -> ArrayMesh:
	var ctrl: Array[Vector3] = [
		Vector3(0, -0.24, 0.0), Vector3(0, -0.222, -0.17), Vector3(0, -0.2, -0.33),
		Vector3(0, -0.181, -0.45), Vector3(0, -0.167, -0.53), MOUTH + Vector3(0, 0.0, 0.014)]
	var path := _catmull(ctrl, 6)
	var radii := PackedFloat32Array()
	for i in path.size():
		var t := float(i) / (path.size() - 1)
		radii.append(lerpf(0.062, 0.024, pow(t, 0.9)))
	var b := MeshBuilder.new()
	var sides := 28
	var start := b.verts.size()
	b.add_tube(path, radii, sides, true, false, 2.0)
	# Cor: cinza mesclado, escurecendo até quase preto perto da ponta, e mais
	# escuro embaixo. Uns fios mais claros em manchas compridas (o pelo do
	# tamanduá não é liso). Os últimos centímetros são pele, sem pelo.
	var patches := FastNoiseLite.new()
	patches.seed = 7
	patches.frequency = 9.0
	for i in range(start, b.verts.size()):
		var v := b.verts[i]
		var t := clampf((-v.z + 0.04) / 0.6, 0.0, 1.0)
		var top := clampf(b.normals[i].y * 0.5 + 0.5, 0.0, 1.0)
		var c := Color(0.6, 0.54, 0.45).lerp(Color(0.32, 0.28, 0.24), smoothstep(0.3, 0.75, t))
		c = c.lerp(Color(0.12, 0.1, 0.09), smoothstep(0.72, 0.92, t))
		c = c.lerp(c.darkened(0.4), smoothstep(0.55, 0.0, top))
		var a := atan2(b.normals[i].x, b.normals[i].y)
		# Mechas compridas, umas claras e outras escuras, deitadas para trás.
		var streak := patches.get_noise_2d(a * 0.12, v.z * 0.12)
		c = c.lightened(maxf(streak, 0.0) * 0.3 * (1.0 - t)).darkened(maxf(-streak, 0.0) * 0.25)
		# As cores acima são as que a gente vê (sRGB); o shader trabalha em linear.
		c = c.srgb_to_linear()
		c.a = 0.0 if -v.z > MOUTH.z * -1.0 - 0.04 else 1.0
		b.colors[i] = c
	# Ponta arredondada com a boca (pele escura e lisa).
	var tip_ring := b.verts.size() - (sides + 1)
	var tip_center := path[path.size() - 1]
	var fwd := (path[path.size() - 1] - path[path.size() - 2]).normalized()
	b.color = Color(0.13, 0.10, 0.10)
	var rings := 4
	var last_ring := []
	for s in sides + 1:
		last_ring.append(tip_ring + s)
	for r in range(1, rings + 1):
		var f := float(r) / rings
		var ring_idx := []
		for s in sides + 1:
			var base_v := b.verts[tip_ring + s]
			var radial := base_v - tip_center
			var p := tip_center + radial * cos(f * PI * 0.5) + fwd * radii[radii.size() - 1] * sin(f * PI * 0.5) * 0.7
			var n := (radial.normalized() * cos(f * PI * 0.5) + fwd * sin(f * PI * 0.5)).normalized()
			# Pele preta, com as duas narinas (fendas mais escuras dos lados).
			var skin := Color(0.2, 0.17, 0.16).lerp(Color(0.1, 0.085, 0.08), smoothstep(0.3, 1.0, f))
			var nostril := absf(n.x) * smoothstep(0.35, 0.8, f) * (1.0 - smoothstep(0.85, 1.0, f))
			skin = skin.lerp(Color(0.0, 0.0, 0.0), smoothstep(0.3, 0.55, nostril))
			skin = skin.srgb_to_linear()
			skin.a = 0.0
			b.color = skin
			ring_idx.append(b.add_vertex(p, n, Vector2(float(s) / sides, 1.0 + f * 0.1)))
		for s in sides:
			b.add_quad(last_ring[s], last_ring[s + 1], ring_idx[s + 1], ring_idx[s])
		last_ring = ring_idx
	var fur := _shells(b, shells)
	var m := fur_material(0.014, 30.0, 0.62)
	# Fios grossos e compridos, deitados para trás (para o rosto), com a raiz
	# escura e a ponta clara (pelo mesclado do tamanduá).
	m.set_shader_parameter("stretch", 6.0)
	m.set_shader_parameter("comb", Vector3(0.0, 0.2, 2.2))
	m.set_shader_parameter("grizzle", 0.8)
	m.set_shader_parameter("root_color", Color(0.1, 0.085, 0.075))
	m.set_shader_parameter("tip_tint", Color(1.35, 1.3, 1.22))
	m.set_shader_parameter("droop", 0.1)
	return fur.commit(null, m)


## Pata dianteira com as garras (lado -1 esquerda, +1 direita), no espaço do ombro.
static func build_arm(side: float, shells: int = 10) -> ArrayMesh:
	var ctrl: Array[Vector3] = [
		Vector3(0, 0, 0), Vector3(side * -0.02, 0.06, -0.16), Vector3(side * -0.04, 0.1, -0.32),
		Vector3(side * -0.05, 0.11, -0.42)]
	var path := _catmull(ctrl, 5)
	var last := path.size() - 1
	var paw := path[last]
	var ahead := (path[last] - path[last - 1]).normalized()
	# Antebraço que afina até o pulso; a pata engrossa e termina redonda.
	var radii := PackedFloat32Array()
	for i in path.size():
		var t := float(i) / last
		radii.append(lerpf(0.06, 0.036, smoothstep(0.0, 0.75, t)) + 0.008 * smoothstep(0.75, 1.0, t))
	var round_from := path.size()
	var paw_r := radii[last]
	for k in range(1, 7):
		var a := k / 6.0 * PI * 0.5
		path.append(paw + ahead * paw_r * 0.8 * sin(a))
		radii.append(paw_r * maxf(cos(a), 0.02))
	var b := MeshBuilder.new()
	var sides := 20
	b.add_tube(path, radii, sides, true, false, 2.0)
	# Pelo claro com a faixa preta no pulso, como no tamanduá-bandeira. (Cores
	# como a gente vê; o shader trabalha em linear.)
	for i in b.verts.size():
		var t := clampf(-b.verts[i].z / 0.42, 0.0, 1.0)
		var band := smoothstep(0.52, 0.6, t) * (1.0 - smoothstep(0.8, 0.88, t))
		var c := Color(0.66, 0.59, 0.49).lerp(Color(0.5, 0.44, 0.36), smoothstep(0.85, 1.0, t))
		c = c.lerp(Color(0.1, 0.085, 0.08), band)
		c = c.lerp(c.darkened(0.45), smoothstep(0.6, 0.0, b.normals[i].y * 0.5 + 0.5))
		b.colors[i] = c.srgb_to_linear()
		var ring := i / (sides + 1) - round_from + 1
		if ring > 0 and ring <= 6:
			var a := ring / 6.0 * PI * 0.5
			b.normals[i] = (b.normals[i] * cos(a) + ahead * sin(a)).normalized()
	var fur := fur_material(0.013, 30.0, 0.62)
	fur.set_shader_parameter("stretch", 5.0)
	fur.set_shader_parameter("comb", Vector3(0.0, 0.0, -1.2))
	fur.set_shader_parameter("grizzle", 0.6)
	var mesh := _shells(b, shells).commit(null, fur)
	# Garras: três curvas grandes, a do meio enorme.
	var claws := MeshBuilder.new()
	claws.color = Color(0.12, 0.1, 0.09)
	for k in 3:
		var off := Vector3((k - 1) * 0.027 * side, 0.012, 0.0)
		var big := 1.7 if k == 1 else 1.2
		var pts := PackedVector3Array()
		var rr := PackedFloat32Array()
		for j in 6:
			var t := j / 5.0
			pts.append(paw + off + Vector3(0, -0.02 - t * t * 0.1 * big, -0.025 - t * 0.09 * big))
			rr.append(lerpf(0.016 * big, 0.002, t))
		claws.add_tube(pts, rr, 8, true, true)
	var claw_mat := StandardMaterial3D.new()
	claw_mat.vertex_color_use_as_albedo = true
	claw_mat.roughness = 0.25
	claw_mat.metallic_specular = 0.7
	claws.commit(mesh, claw_mat)
	return mesh


## Cilindro unitário para a língua (anel em xy, comprimento em z de 0 a 1).
static func build_tongue_mesh(segments: int = 40, sides: int = 10) -> ArrayMesh:
	var b := MeshBuilder.new()
	for i in segments + 1:
		var t := float(i) / segments
		for s in sides + 1:
			var a := TAU * s / sides
			b.add_vertex(Vector3(cos(a), sin(a), t), Vector3(cos(a), sin(a), 0), Vector2(float(s) / sides, t))
	var row := sides + 1
	for i in segments:
		for s in sides:
			var a := i * row + s
			b.add_quad(a, a + 1, a + row + 1, a + row)
	# Ponta fechada.
	var tip := b.add_vertex(Vector3(0, 0, 1.0), Vector3(0, 0, 1), Vector2(0.5, 1.0))
	for s in sides:
		b.add_tri(segments * row + s, segments * row + s + 1, tip)
	var mesh := b.commit()
	return mesh

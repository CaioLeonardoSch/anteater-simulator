extends Node3D
## Pedacinhos que saltam onde o tamanduá toca: grãos onde a língua bate no chão,
## gotinhas onde ela pega, torrões e lascas a cada batida das garras. Só visual.
##
## Cada efeito tem uns emissores prontos que se revezam: a língua chega a bater
## 8 vezes por segundo, e criar um a cada toque pesaria.

const DirtFx := preload("res://scripts/world/dirt_fx.gd")

enum { GRAINS, DROPS, CLODS, CHIPS, PUFF }

const RING := 5
const SALIVA := [Color(0.95, 0.80, 0.78), Color(1.0, 0.93, 0.90)]

var _emitters: Array[Array] = []
var _next := [0, 0, 0, 0, 0]


func _ready() -> void:
	top_level = true
	_emitters = [
		_make(DirtFx._clod_mesh(), 12, 0.5, DirtFx.SOIL.slice(1), Vector2(0.8, 1.7), 50.0, 0.0, Vector2(0.18, 0.42), 0.025),
		_make(_drop_mesh(), 9, 0.4, SALIVA, Vector2(0.8, 1.6), 60.0, 0.0, Vector2(0.8, 1.6), 0.015),
		_make(DirtFx._clod_mesh(), 20, 0.75, DirtFx.SOIL.slice(1), Vector2(1.6, 3.0), 28.0, 0.45, Vector2(0.25, 0.9), 0.07),
		_make(DirtFx._shard_mesh(), 9, 0.7, DirtFx.WOOD, Vector2(1.2, 2.4), 40.0, 0.7, Vector2(0.25, 0.6), 0.06),
		_make_puffs(),
	]


## Solta o efeito `what` em `at`; os torrões e as lascas voam para quem está
## virado para `yaw`.
func pop(what: int, at: Vector3, yaw: float = 0.0) -> void:
	var p: GPUParticles3D = _emitters[what][_next[what]]
	_next[what] = (_next[what] + 1) % RING
	p.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	p.restart()


## `back` = quanto o jato se inclina para trás (0 = para cima).
func _make(mesh: Mesh, amount: int, life: float, colors: Array, speed: Vector2, spread: float,
		back: float, scales: Vector2, radius: float) -> Array:
	var pm := DirtFx._process(colors, 0.9)
	pm.direction = Vector3(0.0, 1.0, back).normalized()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.spread = spread
	pm.initial_velocity_min = speed.x
	pm.initial_velocity_max = speed.y
	pm.gravity = Vector3(0, -9.0, 0)
	pm.scale_min = scales.x
	pm.scale_max = scales.y
	return _ring(mesh, amount, life, pm)


## Um sopro de poeira a cada garra na terra.
func _make_puffs() -> Array:
	var pm := DirtFx._puff_process()
	pm.spread = 50.0
	pm.initial_velocity_min = 0.2
	pm.initial_velocity_max = 0.5
	pm.scale_min = 0.18
	pm.scale_max = 0.32
	return _ring(DirtFx._puff_mesh(), 4, 0.8, pm)


func _ring(mesh: Mesh, amount: int, life: float, pm: ParticleProcessMaterial) -> Array:
	var ring := []
	for i in RING:
		var p := DirtFx._particles(mesh, amount, life)
		p.emitting = false
		p.explosiveness = 1.0
		p.visibility_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 3, 4))
		p.process_material = pm
		add_child(p)
		ring.append(p)
	return ring


func _drop_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.006
	m.height = 0.012
	m.radial_segments = 8
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.15
	m.material = mat
	return m

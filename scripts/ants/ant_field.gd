extends Node3D
## Formigas de campo: as que andam pelas trilhas (do formigueiro ao arbusto e
## de volta) e as que passeiam em volta das câmaras do campo (saem do buraco,
## dão uma volta e entram de novo). São milhares, então a placa de vídeo
## calcula onde cada uma está (shaders/ant_field.gdshaderinc); aqui ficam os
## números de cada uma e a mesma conta, para quando o jogo precisa saber
## (lamber, fugir, farejar, tremor).
##
## As formigas ficam em grupos ("chunks"): um por trilha e um por câmara do
## campo. Cada grupo tem 5 camadas de desenho (de perto a longe), e cada camada
## só desenha as formigas na sua faixa de distância. As 3 camadas de longe
## (malhas simples) recebem o grupo inteiro; as 2 de perto (malhas detalhadas)
## recebem só as formigas que estão perto da faixa delas, separadas aqui
## algumas vezes por segundo (assim a placa de vídeo não monta a malha
## detalhada de centenas de formigas que estão longe).
## Quando uma formiga precisa de atenção (fugir, ficar tonta, ir para a língua),
## o enxame (ant_swarm.gd) a assume: aqui ela some até voltar para o lugar.

const AntMeshBuilder := preload("res://scripts/ants/ant_mesh_builder.gd")
const TrailNetwork := preload("res://scripts/world/trail_network.gd")
const AntGround := preload("res://scripts/ants/ant_ground.gd")
const FIELD_SHADER := preload("res://shaders/ant_field.gdshader")
const FIELD_SCENT_SHADER := preload("res://shaders/ant_field_scent.gdshader")

const TRAIL := 0
const ROAM := 1
## Faixas de distância de cada camada (malha detalhada perto, mínima longe).
## A formiga (15 cm) tem uns 40 pixels a 2,5 m, 25 a 6 m e 12 a 13 m (tela
## de 1080 linhas): a malha detalhada só vale bem de perto.
const LOD_BANDS := [Vector2(0.0, 2.5), Vector2(2.5, 6.0), Vector2(6.0, 13.0), Vector2(13.0, 40.0),
	Vector2(40.0, 100000.0)]
## Sombra das formigas das duas primeiras faixas (até 6 m): a da 1ª com a
## malha bem simples e a da 2ª com a mínima (aí a sombra é um risquinho).
const SHADOW_LODS := [2, 3]
const DRAW_DIST := 95.0
## Números por formiga no buffer da MultiMesh (12 da transformação, 4 da cor, 4 extras).
const STRIDE := 20
## Mapa de alturas do chão para as formigas que passeiam: texels por lado e lado
## (m); vêm da área (AreaConfig.field_height_res e field_height_size), em build.
var height_res: int
var height_size: float
const WORKER_SIZE := 0.15
const TRAIL_SPEED := 0.7
## Igual à da trilha.
const ROAM_SPEED := TRAIL_SPEED
## Quanto a formiga anda (tamanhos de corpo) por radiano do passo; igual no
## shader. Combina com leg_reach (ant_anim.gdshaderinc): o pé de apoio não patina.
const GAIT_STEP := 0.14
## Chance de uma formiga aparecer de chapéu de Natal (0,00625%).
const HAT_CHANCE := 0.0000625
## Some no buraco (trilha: perto do olheiro; passeio: perto da câmara).
const TRAIL_HIDE_S := 0.2
## Na ponta do arbusto a trilha continua mais TRAIL_TAIL m para dentro, embaixo
## das folhas; passando TRAIL_TAIL_HIDE da ponta a formiga some (e vira lá dentro,
## sem ninguém ver).
const TRAIL_TAIL := 0.45
const TRAIL_TAIL_HIDE := 0.2
const ROAM_HIDE_RHO := 0.15
## Câmara com buraco de verdade: a formiga só some depois de afundar nele.
const ROAM_HIDE_HOLE := 0.02
## Igual a HOLE_SINK e HOLE_SPREAD do shader (e da tampa, em nest.gd).
const HOLE_SINK := 0.2
const HOLE_SPREAD := 3.2
## Separação das camadas de perto: folga (m) em volta de cada faixa, e de
## quanto em quanto tempo (s) ou quanto a câmera anda (m) até separar de novo.
## A folga cobre o que a formiga e a câmera andam entre uma separação e outra.
const SORT_MARGIN := 1.5
const SORT_EVERY := 0.25
const SORT_MOVE := 1.0
## Quantas camadas (as de perto) são separadas.
const NEAR_LODS := 3
## Passeio: o máximo que o contorno (arbustos, até MAX_BLOCK) ou a subida nas
## árvores (perto do tronco, que pode ser torto) tira a formiga do caminho dela (m).
const ROAM_WARP_MAX := AntGround.MAX_BLOCK + AntGround.AROUND + 1.0
## Diferença máxima de altura entre a câmera e as formigas (a faixa é medida
## em 3D, a separação no chão).
const SORT_DY := 2.5


## Pedras e troncos por onde as que passeiam sobem; arbustos que elas contornam.
var ground: AntGround
## A última formiga pedida a ant_state: o "para fora" do tronco em que ela sobe
## (veja AntGround.climb_side; zero = não está num tronco) e para onde ela anda.
var climb_up := Vector3.ZERO
var climb_fwd := Vector3.FORWARD

class Chunk extends RefCounted:
	var kind := 0
	## Trilha: índice da trilha. Passeio: código da câmara (ninho * 16 + câmara).
	var index := 0
	var count := 0
	var alive := 0
	var buf := PackedFloat32Array()
	var mms: Array[MultiMesh] = []
	var mmis: Array[MultiMeshInstance3D] = []
	var center := Vector3.ZERO
	var radius := 1.0
	var dirty := false
	var trail
	var home := Vector2.ZERO
	var reach := 0.0
	## Para achar depressa as formigas da trilha perto de um ponto.
	var near := PackedByteArray()
	## Trilha: até onde uma formiga visível fica do ponto da trilha do s dela (m).
	var pad := 0.0
	## Camadas de perto: quando e de onde foram separadas (-1 = vazias).
	var sorted_at := -INF
	var sorted_cam := Vector3.INF
	var near_on := false
	## Fração (de 0,5 a 1) de SORT_EVERY e SORT_MOVE depois da qual este grupo
	## separa de novo. Cada grupo tem a sua, para não separarem todos no mesmo
	## quadro; separar antes não muda a imagem (só sobra folga).
	var sort_k := 1.0
	## Sombra das formigas de perto (camadas 0 e 1), feita com malhas simples
	## (a sombra é pequena; a malha detalhada só aparece na imagem).
	var shadow_mms: Array[MultiMesh] = []
	var shadow_mmis: Array[MultiMeshInstance3D] = []
	## Longe demais para desenhar, com as camadas de longe já escondidas.
	var far_off := false


var world
var chunks: Array[Chunk] = []
## Relógio das formigas (para quando o jogo pausa).
var time := 0.0
var cam := Vector3.ZERO
var trail_chunk := {}
var roam_chunk := {}
var _mats: Array[ShaderMaterial] = []
var _scent_mats: Array[ShaderMaterial] = []
var _meshes: Array[Mesh] = []
## LOD_BANDS com a opção "Detalhe das formigas" (Settings.ant_lod_scale).
var _bands: Array[Vector2] = []
var _scent_on := false
var _glow := Color(1.0, 0.75, 0.3)
## Faixa (no chão, ao quadrado) de cada camada de perto, já com a folga.
var _sort_lo2 := PackedFloat32Array()
var _sort_hi2 := PackedFloat32Array()
## O chão grosso que a placa de vídeo lê (para o acerto fino do AntGround).
var _height_img: Image
## Montes cujo acerto fino falta refazer (no próximo quadro, todos de uma vez).
var _refit := {}


## Monta tudo. `trail_counts[k]` = formigas na trilha k; `roams` = lista de
## {code, home: Vector2, reach: float, count: int}.
func build(w, trail_counts: Array, roams: Array, rng: RandomNumberGenerator) -> void:
	world = w
	height_size = w.area.field_height_size
	height_res = w.area.field_height_res
	for lod in LOD_BANDS.size():
		_meshes.append(AntMeshBuilder.build("worker", lod))
	_update_bands()
	Settings.changed.connect(_update_bands)
	var trail_tex := _trail_texture()
	var height_tex := _height_texture()
	ground = AntGround.new()
	ground.build(world)
	ground.fit(world, _height_img, height_size)
	for kind in 2:
		var m := ShaderMaterial.new()
		m.shader = FIELD_SHADER
		var s := ShaderMaterial.new()
		s.shader = FIELD_SCENT_SHADER
		for mat in [m, s]:
			mat.set_shader_parameter("field_kind", kind)
			mat.set_shader_parameter("trail_tex", trail_tex)
			mat.set_shader_parameter("height_tex", height_tex)
			mat.set_shader_parameter("height_size", height_size)
			mat.set_shader_parameter("props_tex", ground.texture)
			mat.set_shader_parameter("props_size", ground.size)
			mat.set_shader_parameter("trunk_tex", ground.trunk_texture)
			mat.set_shader_parameter("trunk_data", ground.trunk_data)
			mat.set_shader_parameter("trail_step", TrailNetwork.STEP)
		_mats.append(m)
		_scent_mats.append(s)
	var trails: Array = world.trails.trails
	for ti in trails.size():
		var n: int = trail_counts[ti] if ti < trail_counts.size() else 0
		if n <= 0:
			continue
		trail_chunk[ti] = chunks.size()
		_add_trail_chunk(ti, trails[ti], n, rng)
	for r in roams:
		if int(r.count) <= 0:
			continue
		roam_chunk[int(r.code)] = chunks.size()
		_add_roam_chunk(int(r.code), r.home, float(r.reach), int(r.count), rng)
		set_roam_shape(int(r.code), r.get("shape", Vector4.ZERO))


## O chão mudou (um monte virou buraco): refaz as alturas que a placa de
## vídeo usa (as trilhas já foram recalculadas).
func refresh_ground() -> void:
	var trail_tex := _trail_texture()
	var height_tex := _height_texture()
	ground.fit(world, _height_img, height_size)
	_refit.clear()
	for mat in _mats + _scent_mats:
		mat.set_shader_parameter("trail_tex", trail_tex)
		mat.set_shader_parameter("height_tex", height_tex)


## O monte `nest` (ou uma tampa dele) mudou: refaz a altura fina em volta dele
## no próximo quadro (abrir várias câmaras de uma vez, ao carregar o jogo, faz
## a conta uma vez só).
func refit_nest(nest) -> void:
	_refit[nest] = true


func _trail_texture() -> ImageTexture:
	var trails: Array = world.trails.trails
	var width := 2
	for t in trails:
		width = maxi(width, t.points.size())
	var img := Image.create(width, maxi(trails.size(), 1), false, Image.FORMAT_RGBAF)
	for ti in trails.size():
		var t = trails[ti]
		for i in width:
			var k := mini(i, t.points.size() - 1)
			img.set_pixel(i, ti, Color(t.points[k].x, t.points[k].y, t.heights[k], 0.0))
	return ImageTexture.create_from_image(img)


func _height_texture() -> ImageTexture:
	var img := Image.create(height_res, height_res, false, Image.FORMAT_RH)
	for y in height_res:
		for x in height_res:
			var wx := ((x + 0.5) / height_res - 0.5) * height_size
			var wz := ((y + 0.5) / height_res - 0.5) * height_size
			img.set_pixel(x, y, Color(world.ground_height(wx, wz), 0.0, 0.0))
	_height_img = img
	return ImageTexture.create_from_image(img)


func _new_chunk(kind: int, index: int, n: int) -> Chunk:
	var ch := Chunk.new()
	ch.kind = kind
	ch.index = index
	ch.count = n
	ch.alive = n
	ch.buf.resize(n * STRIDE)
	return ch


## Chance do chapéu (teste: --hats põe chapéu em uma a cada 20).
static func hat_chance() -> float:
	return 0.05 if DevTools.args.has("hats") else HAT_CHANCE


static func _flags(rng: RandomNumberGenerator, leaf_chance: float) -> float:
	var leaf := 1.0 if rng.randf() < leaf_chance else 0.0
	var hat := 2.0 if rng.randf() < hat_chance() else 0.0
	return leaf + hat


func _add_trail_chunk(ti: int, t, n: int, rng: RandomNumberGenerator) -> void:
	var ch := _new_chunk(TRAIL, ti, n)
	ch.trail = t
	var length: float = t.length
	var walk := length + TRAIL_TAIL
	for i in n:
		var o := i * STRIDE
		var speed := TRAIL_SPEED * rng.randf_range(0.85, 1.15)
		var tint := rng.randf_range(0.88, 1.12)
		ch.buf[o] = ti
		ch.buf[o + 1] = walk
		ch.buf[o + 2] = rng.randf()
		ch.buf[o + 3] = speed / (2.0 * walk)
		ch.buf[o + 4] = rng.randf_range(-t.spread, t.spread)
		ch.buf[o + 5] = WORKER_SIZE * rng.randf_range(0.92, 1.08)
		ch.buf[o + 6] = float(rng.randi() % 1024)
		ch.buf[o + 7] = _flags(rng, t.leaves)
		ch.buf[o + 8] = 1.0
		ch.buf[o + 9] = 0.0
		ch.buf[o + 10] = speed
		ch.buf[o + 11] = TRAIL_TAIL
		ch.buf[o + 12] = tint
		ch.buf[o + 13] = tint
		ch.buf[o + 14] = tint
		ch.buf[o + 15] = 1.0
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for i in t.points.size():
		var p := Vector3(t.points[i].x, t.heights[i], t.points[i].y)
		lo = lo.min(p)
		hi = hi.max(p)
	ch.near.resize(t.points.size())
	# Do ponto da trilha do s dela, a formiga sai no máximo: o passo entre os
	# pontos, o lado com o balanço, a ponta dentro do arbusto e uma sobra.
	var side := 0.0
	for i in n:
		side = maxf(side, absf(ch.buf[i * STRIDE + 4]))
	ch.pad = TrailNetwork.STEP + side + 0.03 + TRAIL_TAIL_HIDE + 0.05
	_finish_chunk(ch, AABB(lo, hi - lo).grow(0.6))


func _add_roam_chunk(code: int, home: Vector2, reach: float, n: int, rng: RandomNumberGenerator) -> void:
	var ch := _new_chunk(ROAM, code, n)
	ch.home = home
	ch.reach = reach
	for i in n:
		var o := i * STRIDE
		var r := reach * rng.randf_range(0.5, 1.0)
		var sweep := rng.randf_range(0.9, 2.2) * (1.0 if rng.randf() < 0.5 else -1.0)
		var path := r * (2.0 + 0.64 * absf(sweep))
		var period := path / (ROAM_SPEED * rng.randf_range(0.8, 1.2))
		var tint := rng.randf_range(0.88, 1.12)
		ch.buf[o] = home.x
		ch.buf[o + 1] = home.y
		ch.buf[o + 2] = r
		ch.buf[o + 3] = 1.0 / period
		ch.buf[o + 4] = rng.randf()
		ch.buf[o + 5] = WORKER_SIZE * rng.randf_range(0.92, 1.08)
		ch.buf[o + 6] = float(rng.randi() % 1024)
		ch.buf[o + 7] = _flags(rng, 0.35)
		ch.buf[o + 8] = 1.0
		ch.buf[o + 9] = 0.0
		ch.buf[o + 10] = rng.randf() * TAU
		ch.buf[o + 11] = sweep
		ch.buf[o + 12] = tint
		ch.buf[o + 13] = tint
		ch.buf[o + 14] = tint
		ch.buf[o + 15] = 1.0
	var y: float = world.ground_height(home.x, home.y)
	var ext := Vector3(reach + 0.6, maxf(3.0, reach * 0.5), reach + 0.6)
	_finish_chunk(ch, AABB(Vector3(home.x, y, home.y) - ext, ext * 2.0))


## Faixas de distância das malhas: nas qualidades menores, as detalhadas vão
## menos longe (as três primeiras trocas; o fim da quarta não muda).
func _update_bands() -> void:
	var k := Settings.ant_lod_scale()
	var bands: Array[Vector2] = []
	for lod in LOD_BANDS.size():
		var band: Vector2 = LOD_BANDS[lod]
		bands.append(Vector2(band.x * (k if lod <= NEAR_LODS else 1.0), band.y * (k if lod < NEAR_LODS else 1.0)))
	if bands == _bands:
		return
	_bands = bands
	# A distância de verdade (3D) fica entre a do chão (h) e raiz(h² + dy²).
	_sort_lo2.clear()
	_sort_hi2.clear()
	for lod in NEAR_LODS:
		var lo := maxf(bands[lod].x - SORT_MARGIN, 0.0)
		_sort_lo2.append(maxf(lo * lo - SORT_DY * SORT_DY, 0.0))
		_sort_hi2.append(pow(bands[lod].y + SORT_MARGIN, 2.0))
	for ch in chunks:
		for lod in LOD_BANDS.size():
			ch.mmis[lod].set_instance_shader_parameter("lod_band", bands[lod])
		for j in SHADOW_LODS.size():
			ch.shadow_mmis[j].set_instance_shader_parameter("lod_band", bands[j])
		if ch.near_on:
			_sort_near(ch)


func _finish_chunk(ch: Chunk, box: AABB) -> void:
	ch.center = box.get_center()
	ch.radius = box.size.length() * 0.5
	# Espalhadas por igual entre 0,5 e 1 (passos da razão áurea).
	ch.sort_k = 0.5 + 0.5 * fposmod(chunks.size() * 0.618034, 1.0)
	for lod in LOD_BANDS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _meshes[lod]
		mm.custom_aabb = box
		# As camadas de perto começam vazias (veja _sort_near).
		if lod >= NEAR_LODS:
			mm.instance_count = ch.count
			mm.buffer = ch.buf
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = _mats[ch.kind]
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.set_instance_shader_parameter("lod_band", _bands[lod])
		mmi.set_instance_shader_parameter("glow_color", _glow)
		mmi.visible = false
		add_child(mmi)
		ch.mms.append(mm)
		ch.mmis.append(mmi)
	for k in SHADOW_LODS.size():
		var smm := MultiMesh.new()
		smm.transform_format = MultiMesh.TRANSFORM_3D
		smm.use_colors = true
		smm.use_custom_data = true
		smm.mesh = _meshes[SHADOW_LODS[k]]
		smm.custom_aabb = box
		var smmi := MultiMeshInstance3D.new()
		smmi.multimesh = smm
		smmi.material_override = _mats[ch.kind]
		smmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		smmi.set_instance_shader_parameter("lod_band", _bands[k])
		smmi.visible = false
		add_child(smmi)
		ch.shadow_mms.append(smm)
		ch.shadow_mmis.append(smmi)
	chunks.append(ch)


func _process(delta: float) -> void:
	time += delta
	if not _refit.is_empty() and ground != null:
		for n in _refit:
			ground.fit(world, _height_img, height_size, n)
		_refit.clear()
	for m in _mats:
		m.set_shader_parameter("ant_time", time)
		m.set_shader_parameter("ant_cam", cam)
	if _scent_on:
		for m in _scent_mats:
			m.set_shader_parameter("ant_time", time)
			m.set_shader_parameter("ant_cam", cam)
	for ch in chunks:
		var changed := ch.dirty
		if ch.dirty:
			ch.dirty = false
			for lod in range(NEAR_LODS, LOD_BANDS.size()):
				ch.mms[lod].buffer = ch.buf
		var d := ch.center.distance_to(cam)
		var dmin := maxf(d - ch.radius, 0.0)
		var dmax := d + ch.radius
		var show := ch.alive > 0 and dmin < DRAW_DIST
		# Longe e já escondido: as camadas de longe continuam escondidas (no mapa
		# grande, a maior parte dos grupos fica assim).
		if show or not ch.far_off:
			for lod in range(NEAR_LODS, LOD_BANDS.size()):
				var band: Vector2 = _bands[lod]
				ch.mmis[lod].visible = show and band.x < dmax and band.y > dmin
			ch.far_off = not show
		var near: bool = show and dmin < float(_bands[NEAR_LODS - 1].y) + SORT_MARGIN
		if near:
			var move := SORT_MOVE * ch.sort_k
			if changed or not ch.near_on or time - ch.sorted_at > SORT_EVERY * ch.sort_k \
					or cam.distance_squared_to(ch.sorted_cam) > move * move:
				_sort_near(ch)
		elif ch.near_on:
			_clear_near(ch)


## Separa as formigas do grupo nas camadas de perto: cada camada recebe as
## que estão (ou podem chegar até a próxima separação) na faixa dela.
## A conta inteira (onde a formiga está) só é feita para as que podem estar
## perto: as das partes da trilha longe da câmera, e as que passeiam longe
## (com o meio da câmara longe também), ficam de fora sem ela. Dá as mesmas
## camadas, na mesma ordem.
func _sort_near(ch: Chunk) -> void:
	ch.near_on = true
	ch.sorted_at = time
	ch.sorted_cam = cam
	var c2 := Vector2(cam.x, cam.z)
	var lists: Array[PackedInt32Array] = []
	var hi2 := 0.0
	for lod in NEAR_LODS:
		lists.append(PackedInt32Array())
		hi2 = maxf(hi2, _sort_hi2[lod])
	# Mais longe que `far` (no chão), a formiga não entra em camada nenhuma.
	var far := sqrt(hi2)
	var b := ch.buf
	var t := time
	var trail := ch.kind == TRAIL
	var tr = ch.trail
	var last := 0
	var mouth_h2 := 0.0
	if trail:
		# Os pontos da trilha de onde uma formiga pode estar a menos de `far`.
		var pts: PackedVector2Array = tr.points
		var reach2 := (far + ch.pad) * (far + ch.pad)
		for k in pts.size():
			ch.near[k] = 1 if pts[k].distance_squared_to(c2) < reach2 else 0
		last = pts.size() - 1
		# Dentro do buraco: vale a boca dele (pode sair a qualquer hora).
		mouth_h2 = tr.point_at(0.0).distance_squared_to(c2)
	# Passeio: fora do buraco e sem subir em nada, ela fica a menos de
	# ROAM_WARP_MAX de onde estaria sem contornar nada (_roam_raw); sumida
	# (no buraco ou numa árvore), vale o meio da câmara.
	var home_h2 := ch.home.distance_squared_to(c2)
	var home_far := home_h2 >= hi2
	var far_w := far + ROAM_WARP_MAX
	for i in ch.count:
		var o := i * STRIDE
		if b[o + 8] < 0.5:
			continue
		var h2: float
		if trail:
			var q := fposmod(b[o + 2] + t * b[o + 3], 1.0)
			var s := (2.0 * q if q < 0.5 else 2.0 - 2.0 * q) * b[o + 1]
			if _trail_hidden(b, o, s):
				h2 = mouth_h2
			elif ch.near[mini(int(s / TrailNetwork.STEP), last)] == 0:
				continue
			else:
				var lat := b[o + 4] + 0.03 * sin(t * 1.3 + b[o + 6] * 0.039)
				h2 = _trail_xz(tr, b, o, s, lat).distance_squared_to(c2)
		else:
			if home_far:
				# A volta toda dela (até b[o + 2] do meio) passa longe?
				var dx := b[o] - c2.x
				var dz := b[o + 1] - c2.y
				var loop := b[o + 2] + far_w
				if dx * dx + dz * dz >= loop * loop:
					continue
			var raw := _roam_raw(b, o)
			if raw == Vector2.INF:
				h2 = home_h2
			elif home_far and raw.distance_squared_to(c2) >= far_w * far_w:
				continue
			else:
				var p := _roam_xz(raw)
				h2 = home_h2 if p == Vector2.INF else p.distance_squared_to(c2)
		for lod in NEAR_LODS:
			if h2 < _sort_hi2[lod] and h2 >= _sort_lo2[lod]:
				lists[lod].append(i)
	for lod in NEAR_LODS:
		var idx := lists[lod]
		var mm := ch.mms[lod]
		var nb := PackedFloat32Array()
		for i in idx:
			nb.append_array(b.slice(i * STRIDE, (i + 1) * STRIDE))
		mm.instance_count = idx.size()
		if idx.size() > 0:
			mm.buffer = nb
		ch.mmis[lod].visible = idx.size() > 0
		if lod < ch.shadow_mms.size():
			ch.shadow_mms[lod].instance_count = idx.size()
			if idx.size() > 0:
				ch.shadow_mms[lod].buffer = nb
			ch.shadow_mmis[lod].visible = idx.size() > 0


func _clear_near(ch: Chunk) -> void:
	ch.near_on = false
	for lod in NEAR_LODS:
		ch.mms[lod].instance_count = 0
		ch.mmis[lod].visible = false
	for k in ch.shadow_mms.size():
		ch.shadow_mms[k].instance_count = 0
		ch.shadow_mmis[k].visible = false


# ------------------------------------------------------------------ A conta

## Onde está a formiga i do grupo agora: Vector4(x, y, z, rumo) ou, se ela
## está dentro do buraco (ou já foi comida), Vector4 com w = INF.
## No tronco de uma árvore, climb_up e climb_fwd dizem como o corpo dela fica.
func ant_state(ch: Chunk, i: int, even_hidden: bool = false) -> Vector4:
	climb_up = Vector3.ZERO
	var o := i * STRIDE
	var b := ch.buf
	if b[o + 8] < 0.5 and not even_hidden:
		return Vector4(0, 0, 0, INF)
	var t := time
	var seed := b[o + 6]
	if ch.kind == TRAIL:
		var q := fposmod(b[o + 2] + t * b[o + 3], 1.0)
		var going := q < 0.5
		var s := (2.0 * q if going else 2.0 - 2.0 * q) * b[o + 1]
		if _trail_hidden(b, o, s):
			return Vector4(0, 0, 0, INF)
		var tr = ch.trail
		var lat := b[o + 4] + 0.03 * sin(t * 1.3 + seed * 0.039)
		var p2: Vector2 = _trail_xz(tr, b, o, s, lat)
		var fwd: Vector2 = tr.dir_at(s) * (1.0 if going else -1.0)
		var f := clampf(s / TrailNetwork.STEP, 0.0, tr.heights.size() - 1.001)
		var k := int(f)
		var y := lerpf(tr.heights[k], tr.heights[k + 1], f - k)
		return Vector4(p2.x, y, p2.y, atan2(-fwd.x, -fwd.y))
	var c := b[o + 4] + t * b[o + 3]
	var cyc := floorf(c)
	var u := c - cyc
	var reach := b[o + 2] * (0.75 + 0.25 * sin(cyc * 2.1 + seed * 0.013))
	var w := u * 12.566 + seed * 0.05
	var th := b[o + 10] + cyc * 2.39996 + (u - 0.5) * b[o + 11] + 0.22 * sin(w)
	var rho := reach * sin(PI * u)
	if rho < _hide_rho(b, o):
		return Vector4(0, 0, 0, INF)
	var d := Vector2(cos(th), sin(th))
	var raw := Vector2(b[o], b[o + 1]) + d * rho
	var dth := b[o + 11] + 0.22 * 12.566 * cos(w)
	var dp := d * reach * PI * cos(PI * u) + Vector2(-d.y, d.x) * rho * dth
	# Sobe nos troncos das árvores.
	var cl := ground.climb(raw)
	if cl.w > 1.5:
		return Vector4(0, 0, 0, INF)
	if cl.w > 0.5:
		var nx := ground.climb(raw + dp.normalized() * 0.05)
		climb_up = ground.climb_side(raw, cl)
		climb_fwd = Vector3(nx.x - cl.x, nx.y - cl.y, nx.z - cl.z)
		if nx.w < 0.5 or nx.w > 1.5 or climb_fwd.length_squared() < 1e-8:
			climb_fwd = Vector3(dp.x, 0.0, dp.y)
		var mv := Vector2(nx.x - cl.x, nx.z - cl.z)
		if nx.w < 0.5 or nx.w > 1.5 or mv.length_squared() < 1e-8:
			mv = dp
		return Vector4(cl.x, cl.y, cl.z, atan2(-mv.x, -mv.y))
	# Contorna arbustos; sobe nas pedras e troncos caídos.
	var p2 := ground.warp(raw)
	if p2 == Vector2.INF:
		return Vector4(0, 0, 0, INF)
	var ahead := ground.warp(raw + dp.normalized() * 0.05)
	if ahead != Vector2.INF and ahead.distance_squared_to(p2) > 1e-8:
		dp = ahead - p2
	var y: float = world.ground_height(p2.x, p2.y) + ground.extra_height(p2)
	if b[o + 16] > 0.0:
		y += home_lift(Vector4(b[o + 16], b[o + 17], b[o + 18], b[o + 19]), p2 - Vector2(b[o], b[o + 1]))
	return Vector4(p2.x, y, p2.y, atan2(-dp.x, -dp.y))


## Trilha: some no olheiro e dentro do arbusto (b[o + 1] = trilha + TRAIL_TAIL,
## b[o + 11] = TRAIL_TAIL).
static func _trail_hidden(b: PackedFloat32Array, o: int, s: float) -> bool:
	return s < TRAIL_HIDE_S or s > b[o + 1] - b[o + 11] + TRAIL_TAIL_HIDE


## Ponto da trilha em `s`; depois da ponta, segue reto para dentro do arbusto.
static func _trail_xz(tr, b: PackedFloat32Array, o: int, s: float, lat: float) -> Vector2:
	var over := maxf(s - (b[o + 1] - b[o + 11]), 0.0)
	return tr.point_at(s) + tr.side_at(s) * lat + tr.dir_at(s) * over


## Até onde a formiga que passeia chega perto do meio antes de sumir.
static func _hide_rho(b: PackedFloat32Array, o: int) -> float:
	return ROAM_HIDE_HOLE if b[o + 18] > 0.0 else ROAM_HIDE_RHO


## Altura da tampa (ou da terra em volta da câmara aberta) e do buraco do meio
## a `off` do meio da câmara: field_home do shader. `ic` = (raio, altura do
## morrinho ou -altura da terra em volta, raio do buraco, beirada).
static func home_lift(ic: Vector4, off: Vector2) -> float:
	var d := off.length()
	if ic.x <= 0.0 or d * d >= ic.x * ic.x * 2.6:
		return 0.0
	var t := d / ic.x
	var h := 0.0
	if ic.y > 0.0:
		h = ic.y * pow(maxf(1.0 - t * t, 0.0), 1.4)
	elif ic.y < 0.0:
		h = -ic.y * exp(-pow((t - 1.07) / 0.15, 2.0))
	if ic.z > 0.0:
		var q := d / ic.z
		h += ic.z * ic.w * exp(-(q - 1.5) * (q - 1.5)) * (1.0 - smoothstep(HOLE_SPREAD * 0.71, HOLE_SPREAD, q))
		h -= HOLE_SINK * (1.0 - smoothstep(0.0, 1.3, q))
	return h


## A câmara do campo `code` mudou (tampa fechada ou aberta): as que passeiam
## nela passam a subir na forma nova (`shape`, veja home_lift).
func set_roam_shape(code: int, shape: Vector4) -> void:
	if not roam_chunk.has(code):
		return
	var ch := chunks[roam_chunk[code]]
	for i in ch.count:
		var o := i * STRIDE
		ch.buf[o + 16] = shape.x
		ch.buf[o + 17] = shape.y
		ch.buf[o + 18] = shape.z
		ch.buf[o + 19] = shape.w
	ch.dirty = true


## Só a posição no chão (x, z), sem a altura: mais rápido. Vector2.INF se a
## formiga está dentro do buraco ou já foi comida.
func ant_xz(ch: Chunk, i: int) -> Vector2:
	var o := i * STRIDE
	var b := ch.buf
	if b[o + 8] < 0.5:
		return Vector2.INF
	var t := time
	var seed := b[o + 6]
	if ch.kind == TRAIL:
		var q := fposmod(b[o + 2] + t * b[o + 3], 1.0)
		var s := (2.0 * q if q < 0.5 else 2.0 - 2.0 * q) * b[o + 1]
		if _trail_hidden(b, o, s):
			return Vector2.INF
		var lat := b[o + 4] + 0.03 * sin(t * 1.3 + seed * 0.039)
		return _trail_xz(ch.trail, b, o, s, lat)
	var raw := _roam_raw(b, o)
	if raw == Vector2.INF:
		return Vector2.INF
	return _roam_xz(raw)


## Passeio: de onde a formiga estaria sem contornar nem subir em nada (raw)
## para onde ela está (subindo num tronco ou contornando um arbusto), ou
## Vector2.INF se ela some (dentro do tronco ou do arbusto).
func _roam_xz(raw: Vector2) -> Vector2:
	var cl := ground.climb(raw)
	if cl.w > 1.5:
		return Vector2.INF
	if cl.w > 0.5:
		return Vector2(cl.x, cl.z)
	return ground.warp(raw)


## Passeio: onde a formiga estaria sem contornar nem subir em nada (ou
## Vector2.INF, dentro do buraco). O lugar de verdade fica a menos de
## ROAM_WARP_MAX disto.
func _roam_raw(b: PackedFloat32Array, o: int) -> Vector2:
	var seed := b[o + 6]
	var c := b[o + 4] + time * b[o + 3]
	var cyc := floorf(c)
	var u := c - cyc
	var rho := b[o + 2] * (0.75 + 0.25 * sin(cyc * 2.1 + seed * 0.013)) * sin(PI * u)
	if rho < _hide_rho(b, o):
		return Vector2.INF
	var th := b[o + 10] + cyc * 2.39996 + (u - 0.5) * b[o + 11] + 0.22 * sin(u * 12.566 + seed * 0.05)
	return Vector2(b[o] + cos(th) * rho, b[o + 1] + sin(th) * rho)


## Formigas de campo (vivas e fora do buraco) a menos de `radius` (no chão)
## de `center`. Cada item: Vector4(grupo, índice, distância², 0).
func gather(center: Vector3, radius: float, out: Array[Vector4]) -> void:
	var c2 := Vector2(center.x, center.z)
	var r2 := radius * radius
	for ci in chunks.size():
		var ch := chunks[ci]
		if ch.alive <= 0:
			continue
		var cc := Vector2(ch.center.x, ch.center.z)
		if cc.distance_to(c2) > ch.radius + radius:
			continue
		if ch.kind == TRAIL:
			# Só as partes da trilha perto do ponto.
			var pts: PackedVector2Array = ch.trail.points
			var reach2 := (radius + 0.6) * (radius + 0.6)
			var any := false
			for k in pts.size():
				var hit := pts[k].distance_squared_to(c2) <= reach2
				ch.near[k] = 1 if hit else 0
				any = any or hit
			if not any:
				continue
			var b := ch.buf
			var t := time
			var last := pts.size() - 1
			for i in ch.count:
				var o := i * STRIDE
				if b[o + 8] < 0.5:
					continue
				var q := fposmod(b[o + 2] + t * b[o + 3], 1.0)
				var s := (2.0 * q if q < 0.5 else 2.0 - 2.0 * q) * b[o + 1]
				if ch.near[mini(int(s / TrailNetwork.STEP), last)] == 0:
					continue
				var d2 := ant_xz(ch, i).distance_squared_to(c2)
				if d2 <= r2:
					out.append(Vector4(ci, i, d2, 0.0))
		else:
			if ch.home.distance_to(c2) > ch.reach + radius:
				continue
			# Primeiro a conta rápida (sem contornar nada); a de verdade (que lê
			# o chão das formigas) só para as que podem estar perto.
			var b := ch.buf
			var far := radius + ROAM_WARP_MAX
			var far2 := far * far
			for i in ch.count:
				var o := i * STRIDE
				if b[o + 8] < 0.5:
					continue
				# A volta toda dela (até b[o + 2] do centro) passa longe?
				var dx := b[o] - c2.x
				var dz := b[o + 1] - c2.y
				var reach := b[o + 2] + far
				if dx * dx + dz * dz > reach * reach:
					continue
				var raw := _roam_raw(b, o)
				if raw == Vector2.INF or raw.distance_squared_to(c2) > far2:
					continue
				var d2 := ant_xz(ch, i).distance_squared_to(c2)
				if d2 <= r2:
					out.append(Vector4(ci, i, d2, 0.0))


## Há alguma formiga de campo a menos de `radius` (em 3D) deste ponto?
func any_near(point: Vector3, radius: float) -> bool:
	var found: Array[Vector4] = []
	gather(point, radius + 0.3, found)
	for f in found:
		var st := ant_state(chunks[int(f.x)], int(f.y))
		if Vector3(st.x, st.y + WORKER_SIZE * 0.25, st.z).distance_squared_to(point) <= radius * radius:
			return true
	return false


# ------------------------------------------------------------------ Mudanças

## Na trilha: Vector2(s, sentido) da formiga agora (sentido +1 = para o arbusto).
func trail_s(ci: int, i: int) -> Vector2:
	var b := chunks[ci].buf
	var o := i * STRIDE
	var q := fposmod(b[o + 2] + time * b[o + 3], 1.0)
	return Vector2((2.0 * q if q < 0.5 else 2.0 - 2.0 * q) * b[o + 1], 1.0 if q < 0.5 else -1.0)


## Está voltando para casa (trilha: para o formigueiro; passeio: segunda metade)?
func returning(ci: int, i: int) -> bool:
	var ch := chunks[ci]
	var b := ch.buf
	var o := i * STRIDE
	if ch.kind == TRAIL:
		return fposmod(b[o + 2] + time * b[o + 3], 1.0) >= 0.5
	return fposmod(b[o + 4] + time * b[o + 3], 1.0) > 0.5


## Volta a desenhar a formiga sem mexer no caminho dela (ela estava só sendo
## acompanhada pelo enxame).
func unhide(ci: int, i: int) -> void:
	_show(chunks[ci], i * STRIDE)


func speed_of(ci: int, i: int) -> float:
	var ch := chunks[ci]
	return ch.buf[i * STRIDE + 10] if ch.kind == TRAIL else ROAM_SPEED


## Na trilha: desvio da formiga para o lado (m), sem o balanço dela.
func lateral_of(ci: int, i: int) -> float:
	return chunks[ci].buf[i * STRIDE + 4]


## Passo das patas agora (rad): a mesma conta do shader (gait).
func gait_of(ci: int, i: int) -> float:
	var ch := chunks[ci]
	var o := i * STRIDE
	var b := ch.buf
	var seed := b[o + 6]
	if ch.kind == TRAIL:
		return time * b[o + 10] / (b[o + 5] * GAIT_STEP) + seed
	# No passeio, o caminho já andado desde que saiu da câmara.
	var c := b[o + 4] + time * b[o + 3]
	var cyc := floorf(c)
	var u := c - cyc
	var w := u * 12.566 + seed * 0.05
	var cu := cos(TAU * u)
	var su := sin(TAU * u)
	var turn := absf(b[o + 11])
	var sw := sin(w)
	var walked := (2.38 + 0.214 * turn) * u + (0.824 - 0.209 * turn) * su * 0.159155 \
		+ signf(b[o + 11]) * ((0.101 + 0.455 * turn) * sw * 0.0795775 \
		- 0.876 * 0.159155 * (sw * cu * 2.0 - cos(w) * su) / 3.0)
	return b[o + 2] * (0.75 + 0.25 * sin(cyc * 2.1 + seed * 0.013)) * walked / (b[o + 5] * GAIT_STEP) + seed


## Tom da cor da formiga (multiplica).
func tone_of(ci: int, i: int) -> float:
	return chunks[ci].buf[i * STRIDE + 12]


## Quanto falta do brilho do faro (s).
func highlight_left(ci: int, i: int) -> float:
	return maxf(chunks[ci].buf[i * STRIDE + 9] - time, 0.0)


func is_alive(ci: int, i: int) -> bool:
	return chunks[ci].buf[i * STRIDE + 8] > 0.5


## Tira a formiga do desenho (comida, ou o enxame cuida dela por enquanto).
func hide_ant(ci: int, i: int) -> void:
	var ch := chunks[ci]
	var o := i * STRIDE
	if ch.buf[o + 8] > 0.5:
		ch.buf[o + 8] = 0.0
		ch.alive -= 1
		ch.dirty = true


## A formiga volta para a trilha no ponto `s`, indo no sentido `dir` (+1 para
## o arbusto, -1 para o formigueiro).
func rejoin_trail(ci: int, i: int, s: float, dir: float) -> void:
	var ch := chunks[ci]
	var o := i * STRIDE
	var length := ch.buf[o + 1]
	var q := clampf(s, 0.0, length) / (2.0 * length)
	if dir < 0.0:
		q = 1.0 - q
	ch.buf[o + 2] = fposmod(q - time * ch.buf[o + 3], 1.0)
	_show(ch, o)


## A formiga entra na câmara dela e logo sai para um passeio novo.
func rejoin_home(ci: int, i: int) -> void:
	var ch := chunks[ci]
	var o := i * STRIDE
	ch.buf[o + 4] = fposmod(-time * ch.buf[o + 3], 1.0)
	_show(ch, o)


func _show(ch: Chunk, o: int) -> void:
	if ch.buf[o + 8] < 0.5:
		ch.buf[o + 8] = 1.0
		ch.alive += 1
	ch.dirty = true


## Formigueiro dono de um grupo: o da trilha, ou o da câmara do passeio.
func chunk_nest(ci: int) -> int:
	var ch := chunks[ci]
	if ch.kind == TRAIL:
		return int(ch.trail.nest)
	return ch.index / 16


## Brilho do faro até `seconds` segundos a partir de agora.
func highlight(ci: int, i: int, seconds: float) -> void:
	var ch := chunks[ci]
	ch.buf[i * STRIDE + 9] = time + seconds
	ch.dirty = true


## Some com `n` formigas do grupo (jogo salvo: as que já foram comidas).
func remove_count(ci: int, n: int) -> void:
	var ch := chunks[ci]
	for i in ch.count:
		if n <= 0:
			break
		if ch.buf[i * STRIDE + 8] > 0.5:
			hide_ant(ci, i)
			n -= 1


## Uma formiga viva qualquer do grupo (ou -1).
func random_alive(ci: int) -> int:
	var ch := chunks[ci]
	if ch.alive <= 0:
		return -1
	for _k in 12:
		var i := randi() % ch.count
		if ch.buf[i * STRIDE + 8] > 0.5:
			return i
	for i in ch.count:
		if ch.buf[i * STRIDE + 8] > 0.5:
			return i
	return -1


func flags_of(ci: int, i: int) -> float:
	return chunks[ci].buf[i * STRIDE + 7]


func size_of(ci: int, i: int) -> float:
	return chunks[ci].buf[i * STRIDE + 5]


func seed_of(ci: int, i: int) -> float:
	return chunks[ci].buf[i * STRIDE + 6]


func alive_total() -> int:
	var n := 0
	for ch in chunks:
		n += ch.alive
	return n


func set_scent_overlay(enabled: bool) -> void:
	_scent_on = enabled
	for ch in chunks:
		for mmi in ch.mmis:
			mmi.material_overlay = _scent_mats[ch.kind] if enabled else null


func set_sniff_color(c: Color) -> void:
	_glow = c
	for m in _scent_mats:
		m.set_shader_parameter("tint", c)
	for ch in chunks:
		for mmi in ch.mmis:
			mmi.set_instance_shader_parameter("glow_color", c)

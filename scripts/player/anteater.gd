extends CharacterBody3D
## O tamanduá-bandeira em primeira pessoa: anda, corre, fareja, lambe formigas
## com a língua comprida, cava formigueiros e bate no chão (com os upgrades).

signal ate(count: int, tanajuras: int, queens: int)
signal ate_mushroom
## Farejou: quantas formigas sentiu, se havia mais, a distância da mais perto
## (-1 = nenhuma) e quantas câmaras fechadas achou (Faro de Câmara).
signal sniffed(count: int, capped: bool, nearest: float, chambers: int)
signal dug(nest, chamber_index: int, released: int)
signal tremor_used(count: int)
signal queen_blocked
## Tentou lamber correndo sem ter aprendido Lamber Correndo.
signal lick_blocked_running
## Quebrou o tronco que fecha a passagem para a área 2 (fim da demo).
signal exit_broken

const SnoutBuilder := preload("res://scripts/player/snout_builder.gd")
const ModelLibrary := preload("res://scripts/model_library.gd")
const DirtFx := preload("res://scripts/world/dirt_fx.gd")
const TouchFx := preload("res://scripts/player/touch_fx.gd")
const TONGUE_SHADER := preload("res://shaders/tongue.gdshader")

## O focinho é desenhado em escala reduzida bem perto da câmera: na tela fica
## idêntico, mas não atravessa o chão quando você olha para baixo.
const VIEW_SCALE := 0.25
## Altura dos olhos: alto o bastante para ver por cima do capim baixo.
const EYE_HEIGHT := 0.72
## Raio em volta do ponto onde a língua pega um inseto: os outros ali fogem.
const SCARE_RADIUS := 1.5
## Olhar para cima e para baixo: quase na vertical (90° certinho vira a câmera).
const PITCH_MAX := deg_to_rad(89.0)
const GRAVITY := 20.0
## Pulo normal (uns 95 cm de altura).
const JUMP_SPEED := 6.2

enum Tongue { IDLE, OUT, SPIN, BACK }

var world
var swarm
var colony
var controls_enabled := false
var bot := false

var head: Node3D
var camera: Camera3D
var viewmodel: Node3D
var snout_mi: MeshInstance3D
var arm_pivots: Array[Node3D] = []
var tongue_mi: MeshInstance3D
var tongue_mat: ShaderMaterial

var yaw := 0.0
var pitch := -0.12
var _sway := Vector2.ZERO

var t_state := Tongue.IDLE
var t_time := 0.0
var t_dur_out := 0.1
var t_dur_back := 0.14
var t_target := Vector3.ZERO
## Mira: a formiga que a língua vai buscar (Língua Certeira, ou -1) e se a
## lambida pega alguma formiga daqui.
var aim_ant := -1
var aim_hits := false
var t_tip := Vector3.ZERO
## Tanajura que a língua está indo buscar (a ponta acompanha ela), ou -1.
var t_follow := -1
var _path_tanajura := -1
## Grupinho de cogumelos no caminho da língua (ou -1) e o que está preso nela.
var _path_mushroom := -1
## A língua reta encosta em alguma coisa dura (chão, monte, pedra, tronco).
var _path_solid := false
var t_solid := false
var t_mushroom := -1
var t_stuck := PackedInt32Array()
var _stuck_offsets: Array[Vector3] = []
var lick_cooldown := 0.0
## A ida da língua leva no máximo isto (s): ela chega e já gruda. O ritmo das
## lambidas não muda (quem manda nele é lick_cooldown).
const TONGUE_OUT_MAX := 0.14
## Olheiro: o buraco para onde a mira aponta (formigueiro, câmara aberta ou -1
## para um olheiro do monte, e o ponto da boca do buraco), a recarga e se a
## lambida em andamento é dentro de um buraco.
var hole_nest = null
var hole_chamber := -1
var hole_point := Vector3.INF
var aim_hole := false
var olheiro_cd := 0.0
var t_hole := false
var _hole_of_flick = null
var _hole_ci_of_flick := -1
## Quanto tempo a língua gira dentro do buraco.
const OLHEIRO_SPIN := 0.7
## Folga da mira em volta da boca do buraco (m).
const OLHEIRO_AIM := 0.22
## De quantos em quantos passos a mira da tela confere se a lambida pega algo.
const AIM_CHECK_EVERY := 3
## Clique guardado por um instante (sem a Lambida Contínua, cada clique é uma lambida).
var _lick_click := 0.0
var _blocked_note := 0.0

var sniff_cd := 0.0
var sniff_left := 0.0
var sniff_target := Vector3.INF
## Câmaras fechadas achadas pelo último faro (Faro de Câmara).
var sniff_chambers: Array[Vector3] = []
var tremor_cd := 0.0
## Descanso das garras depois de abrir uma câmara.
var dig_cd := 0.0
## Perto do tronco da saída (com a clareira limpa) e quanto dele já foi quebrado.
var near_exit := false
var exit_progress := 0.0
var _jump_request := false
## Pulo apertado um pouco antes de tocar o chão: fica guardado este tempo (s).
const JUMP_BUFFER := 0.12
## Saindo de uma beirada, ainda dá para pular por este tempo (s).
const JUMP_LATE := 0.1
var _jump_buffer := 0.0
## No ar por causa de um pulo (e não de uma beirada).
var _jumped := false
## Pouso: há quanto tempo foi (s) e a força dele (0 a 1).
var _land_time := 10.0
var _land_power := 0.0
## Velocidade do pulo pedido (o pulo normal ou o do Tremor).
var _jump_speed := 0.0
var _stomp_pending := false
var _air_time := 0.0
var pull_time := 0.0
var dig_progress := 0.0
var _run_latch := false
var _dig_latch := false
var near_nest = null
## Câmara fechada ao alcance das garras (formigueiro + índice).
var dig_nest = null
var dig_chamber := -1
const DIG_REACH := 1.4
## Folga em volta da câmara para a mira contar (m).
const DIG_AIM_MARGIN := 0.35
## Até onde a mira procura o chão (m).
const DIG_AIM_RANGE := 4.5
var arm_anim := 0.0
var _dig_swipe := 0.0
## Batidas das garras já dadas (uma pata de cada vez).
var _dig_beat := 0
## Ritmo das garras (rad/s): uma batida a cada PI.
const PAW_SPEED := 14.0
## Ponto do balanço em que a garra bate (rad), um pouco antes do fim da descida.
const PAW_HIT := PI * 0.5 - 0.5
var touch_fx: Node3D
var _tremor_anim := 0.0
var shake := 0.0
var _shake_time := 0.0
## Câmera lisa em monitores rápidos: a física anda a 60 passos por segundo, e a
## cada quadro a cabeça é desenhada entre a posição do passo anterior e a do
## atual (veja _place_head). Mira, língua e garras usam a posição da física.
var _step_from := Vector3.ZERO
var _step_to := Vector3.ZERO
var _step_delta := 1.0 / 60.0
var _bob_offset := Vector3(0.0, EYE_HEIGHT, 0.0)
var _bob := 0.0
var _run_blend := 0.0
var _last_step_sign := 1.0
var running := false
## Estamina (ver GameState.stamina_*). -1 = começa cheia.
var stamina := -1.0
## Zerou a estamina: só volta a correr quando ela encher um pouco.
var exhausted := false
var _stamina_rest := 0.0

# Bot (teste automático)
var _bot_target := -1
## Alvo do bot entre as formigas do campo (trilhas e passeios): grupo e índice.
var _bot_field := Vector2i(-1, -1)
## Tempo desde a última formiga comida: se passar muito, o bot muda de alvo.
var _bot_hungry := 0.0
## Alvos que o bot desistiu de pegar (índice -> quando tentar de novo).
var _bot_skip := {}
## Quantos insetos estão no raio do Tremor (contado junto com a escolha do alvo).
var _bot_crowd := 0
var _bot_eaten := 0
var _bot_think := 0.0
var _bot_lick := false
var _bot_run := false
var _bot_input := Vector2.ZERO
var _bot_sniff := 0.0
var _bot_dig := false
var _bot_check := 1.2
var _bot_last_pos := Vector2.ZERO
var _bot_side := 1.0
var _bot_side_t := 0.0
## O ninho do objetivo (-1 = sem foco; ver BOT_FOCUS_FACTOR).
var bot_focus_nest := -1


func _ready() -> void:
	# A câmera do quadro fica pronta antes de quem a usa para desenhar (as
	# formigas, a mira e o losango do objetivo). A ordem da física não muda.
	process_priority = -1
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(55.0)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.0
	col.shape = cap
	col.position.y = 0.5
	add_child(col)
	head = Node3D.new()
	head.name = "Head"
	head.position.y = EYE_HEIGHT
	add_child(head)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = Settings.fov
	camera.near = 0.02
	camera.far = 1500.0
	head.add_child(camera)
	viewmodel = Node3D.new()
	viewmodel.name = "Viewmodel"
	viewmodel.scale = Vector3.ONE * VIEW_SCALE
	camera.add_child(viewmodel)
	var ai_snout := _ai_snout()
	if ai_snout:
		viewmodel.add_child(ai_snout)
	else:
		snout_mi = MeshInstance3D.new()
		snout_mi.name = "Snout"
		snout_mi.mesh = SnoutBuilder.build_snout()
		snout_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewmodel.add_child(snout_mi)
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.2, -0.5, -0.08)
		viewmodel.add_child(pivot)
		var arm := MeshInstance3D.new()
		arm.mesh = SnoutBuilder.build_arm(side)
		arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(arm)
		pivot.visible = false
		arm_pivots.append(pivot)
	tongue_mat = ShaderMaterial.new()
	tongue_mat.shader = TONGUE_SHADER
	tongue_mi = MeshInstance3D.new()
	tongue_mi.name = "Tongue"
	tongue_mi.mesh = SnoutBuilder.build_tongue_mesh()
	tongue_mi.material_override = tongue_mat
	tongue_mi.top_level = true
	tongue_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tongue_mi.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400))
	tongue_mi.visible = false
	add_child(tongue_mi)
	touch_fx = TouchFx.new()
	touch_fx.name = "TouchFx"
	add_child(touch_fx)
	Settings.changed.connect(func(): camera.fov = Settings.fov)


## Focinho gerado por IA (assets/models/tamandua_focinho.glb), se existir:
## o modelo deve apontar para -Z, com a boca na ponta da frente.
func _ai_snout() -> Node3D:
	var node := ModelLibrary.instantiate("tamandua_focinho", Vector3(0, 0, 0.62))
	if node == null:
		return null
	var box := ModelLibrary.compute_aabb(node)
	node.position += Vector3(0, SnoutBuilder.MOUTH.y - box.get_center().y, SnoutBuilder.MOUTH.z - box.position.z)
	_no_shadows(node)
	return node


func _no_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadows(c)


func setup(w, sw, col_) -> void:
	world = w
	swarm = sw
	colony = col_


## Põe o tamanduá em pé nesse ponto (em cima do monte, se houver um ali).
func place_at(pos2: Vector2, yaw_value: float) -> void:
	global_position = Vector3(pos2.x, world.ground_height(pos2.x, pos2.y) + 0.05, pos2.y)
	yaw = yaw_value
	pitch = -0.12
	velocity = Vector3.ZERO
	_step_from = global_position
	_step_to = global_position
	_place_head(global_position)


## Vira a cabeça para onde o jogador olha, com os olhos em cima de `feet`.
func _place_head(feet: Vector3) -> void:
	rotation.y = yaw
	head.rotation.x = pitch
	head.position = _bob_offset + (feet - global_position).rotated(Vector3.UP, -yaw)


## O clique de lamber é lido antes da interface, para nenhum elemento da tela engolir o clique.
func _input(event: InputEvent) -> void:
	if controls_enabled and event.is_action_pressed("lick"):
		_lick_click = 0.3


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := Settings.mouse_sensitivity * 0.01
		var rel: Vector2 = event.relative
		yaw -= rel.x * sens
		pitch -= rel.y * sens * (-1.0 if Settings.invert_y else 1.0)
		pitch = clampf(pitch, -PITCH_MAX, PITCH_MAX)
		_sway += rel * 0.00035


# ------------------------------------------------------------- Movimento

func _physics_process(delta: float) -> void:
	if world == null:
		return
	_step_delta = delta
	_step_from = global_position
	# Volta a cabeça para a posição da física (o desenho a deixou entre dois passos).
	_place_head(global_position)
	var input := Vector2.ZERO
	var want_run := false
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		want_run = _run_held(input) and GameState.can_run()
		_update_dig_latch()
	elif bot:
		_bot_update(delta)
		input = _bot_input
		want_run = _bot_run and GameState.can_run()
	if exhausted or stamina == 0.0:
		want_run = false
	var digging := _is_digging() or _breaking_exit()
	var target_speed := GameState.run_speed() if want_run else GameState.walk_speed()
	if digging:
		target_speed = 0.0
	var wish := Basis(Vector3.UP, yaw) * Vector3(input.x, 0.0, input.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var accel := 16.0 if wish.length() > 0.05 else 20.0
	hv = hv.move_toward(wish * target_speed, accel * delta)
	velocity.x = hv.x
	velocity.z = hv.z
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if _jump_request:
		# Pulo (o do Tremor: a pancada vem quando ele cai de volta no chão).
		velocity.y = _jump_speed
		_jumped = true
	_jump_request = false
	var fall := -velocity.y
	move_and_slide()
	if is_on_floor():
		if _air_time > 0.2:
			_land(fall)
		_jumped = false
		if _stomp_pending and _air_time > 0.12:
			_stomp()
		_air_time = 0.0
	else:
		_air_time += delta
		if _stomp_pending and _air_time > 3.0:
			_stomp()
	# Os penhascos são o limite (dá para entrar na caverna e ir até o tronco).
	var flat := Vector2(global_position.x, global_position.z)
	var limit: float = world.walk_limit(flat)
	if flat.length() > limit:
		flat = flat.normalized() * limit
		global_position.x = flat.x
		global_position.z = flat.y
	var floor_y: float = world.ground_height(global_position.x, global_position.z)
	if global_position.y < floor_y - 0.6:
		global_position.y = floor_y + 0.2
		velocity.y = 0.0
		_step_from = global_position
	_step_to = global_position
	_place_head(global_position)
	var spd := hv.length()
	running = want_run and spd > GameState.walk_speed() * 1.1
	_update_stamina(delta)
	if controls_enabled:
		var rv := get_real_velocity()
		GameState.count("distance", Vector2(rv.x, rv.z).length() * delta)
		if running:
			GameState.count("run_time", delta)
	swarm.threat_pos = global_position
	# Os insetos podem fugir a 2 m de você parado, a 2,5 m andando e mais longe
	# correndo (a língua alcança 1 m, até 3,5 m com Comprimento). Só uma parte
	# deles foge: 35% andando, 70% correndo, nenhum com Corrida nível 3.
	var pace := spd / maxf(GameState.walk_speed(), 0.1)
	swarm.flee_radius = (2.0 + clampf(pace, 0.0, 1.0) * 0.5 + clampf(pace - 1.0, 0.0, 1.0) * 0.9) \
		* (1.5 if running else 1.0)
	swarm.flee_chance = GameState.flee_chance(running)
	_update_aim()
	_update_tongue(delta)
	_update_abilities(delta)


func _process(delta: float) -> void:
	if world == null:
		return
	if controls_enabled:
		# Olhar com o controle (o mouse vira em _unhandled_input).
		var look := Settings.look_curve(Input.get_vector("look_left", "look_right", "look_up", "look_down"))
		var gs := Settings.gamepad_sensitivity
		var inv := -1.0 if Settings.invert_y else 1.0
		yaw -= look.x * delta * 2.6 * gs
		pitch = clampf(pitch - look.y * delta * 2.0 * gs * inv, -PITCH_MAX, PITCH_MAX)
	var spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and spd > 0.2:
		_bob += delta * (4.0 + spd * 1.6)
	# Balanço da cabeça: leve ao andar, um galope perceptível ao correr.
	_run_blend = move_toward(_run_blend, 1.0 if running else 0.0, delta * 3.0)
	var bob_k: float = Settings.camera_bob
	var amp := clampf(spd / 6.0, 0.0, 1.2) * 0.02 * (0.4 + 0.6 * bob_k)
	var gallop := _run_blend * bob_k
	amp += 0.035 * gallop
	_bob_offset = Vector3(sin(_bob * 0.5) * amp * 0.7, EYE_HEIGHT + absf(sin(_bob)) * amp, 0.0)
	# Pouso: afunda depressa e volta devagar.
	_land_time += delta
	var dip := _land_time / 0.07 if _land_time < 0.07 else 1.0 - smoothstep(0.07, 0.3, _land_time)
	_bob_offset.y -= maxf(dip, 0.0) * _land_power * 0.05 * bob_k
	var feet := _step_from.lerp(_step_to, Engine.get_physics_interpolation_fraction())
	_place_head(feet)
	camera.rotation.z = sin(_bob * 0.5) * (amp * 0.25 + 0.014 * gallop)
	camera.rotation.x = (absf(cos(_bob)) - 0.5) * 0.022 * gallop
	var s := signf(sin(_bob))
	if s != _last_step_sign and spd > 0.4:
		Sfx.play("step", -14.0 + minf(spd, 6.0), 1.0, 0.15, 4)
	_last_step_sign = s
	if shake > 0.0:
		shake = maxf(shake - delta * 1.4, 0.0)
		# Ondas de ritmo fixo: o mesmo tremor a 60 e a 165 quadros por segundo.
		_shake_time += delta
		var push := shake * 0.02 * bob_k
		camera.h_offset = (sin(_shake_time * 69.0) + 0.6 * sin(_shake_time * 107.0 + 1.3)) * push
		camera.v_offset = (sin(_shake_time * 81.0 + 2.1) + 0.6 * sin(_shake_time * 123.0)) * push
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
	var fov_target := Settings.fov + (7.0 if running else 0.0)
	camera.fov = lerpf(camera.fov, fov_target, minf(delta * 6.0, 1.0))
	# Balanço do focinho.
	_sway = _sway.lerp(Vector2.ZERO, minf(delta * 8.0, 1.0))
	var lick_kick := 0.0
	if t_state == Tongue.OUT:
		lick_kick = 0.012
	viewmodel.position = Vector3(-_sway.x * 0.02 + sin(_bob * 0.5) * amp * 0.08,
		_sway.y * 0.02 - absf(sin(_bob)) * amp * 0.06, -lick_kick)
	viewmodel.rotation = Vector3(_sway.y * 0.25, -_sway.x * 0.25, 0.0)
	_update_arms(delta)
	_update_tongue_visual()
	world.follow_camera(camera.global_position)
	swarm.cam_pos = camera.global_position
	RenderingServer.global_shader_parameter_set("player_pos", feet)


## Pouso: som abafado e uma leve afundada (veja _process), mais fortes de mais alto.
func _land(fall: float) -> void:
	_land_power = clampf(fall / 9.0, 0.0, 1.0)
	_land_time = 0.0
	if not _stomp_pending:
		Sfx.play("step", -13.0 + 8.0 * _land_power, 0.75, 0.08, 4)
		if _land_power > 0.35:
			Settings.rumble(0.0, 0.4 * _land_power, 0.08)


## Correr: segurando a tecla ou, com "Correr: Apertar" nas configurações,
## apertando uma vez (desliga ao apertar de novo ou ao parar de andar).
## Correndo gasta; sem correr, recupera depois de STAMINA_DELAY segundos.
func _update_stamina(delta: float) -> void:
	var top := GameState.stamina_max()
	if stamina < 0.0:
		stamina = top
	if running:
		stamina = maxf(stamina - GameState.stamina_drain() * delta, 0.0)
		_stamina_rest = 0.0
		if stamina <= 0.0:
			exhausted = true
	else:
		_stamina_rest += delta
		if _stamina_rest >= GameState.STAMINA_DELAY:
			stamina = minf(stamina + GameState.stamina_regen() * delta, top)
	stamina = minf(stamina, top)
	if exhausted and stamina >= top * GameState.STAMINA_RESUME:
		exhausted = false


func _run_held(input: Vector2) -> bool:
	if not Settings.run_toggle:
		_run_latch = false
		return Input.is_action_pressed("run")
	if Input.is_action_just_pressed("run"):
		_run_latch = not _run_latch
	if input.length() < 0.1:
		_run_latch = false
	return _run_latch


## Cavar com "Cavar: Apertar": um toque começa e as garras seguem até abrir
## (ou até você se afastar, ou apertar de novo).
## Onde a mira encosta no chão (ou nos montes), até DIG_AIM_RANGE; senão Vector2.INF.
func _aim_ground() -> Vector2:
	if camera == null:
		return Vector2.INF
	var from := camera.global_position
	var dir := -camera.global_basis.z
	var t := 0.0
	while t < DIG_AIM_RANGE:
		t += 0.08
		var p := from + dir * t
		if p.y <= world.ground_height(p.x, p.z):
			return Vector2(p.x, p.z)
	return Vector2.INF


func _update_dig_latch() -> void:
	if not Settings.dig_toggle:
		_dig_latch = false
		return
	if Input.is_action_just_pressed("dig"):
		_dig_latch = not _dig_latch
	if dig_nest == null and not near_exit:
		_dig_latch = false


func _dig_held() -> bool:
	return _dig_latch if Settings.dig_toggle else Input.is_action_pressed("dig")


## Quebrando o tronco da saída com as garras (só com a clareira 100% limpa).
func _breaking_exit() -> bool:
	if not near_exit or not GameState.can_dig():
		return false
	if controls_enabled:
		return _dig_held()
	return false


func _is_digging() -> bool:
	if dig_nest == null or dig_chamber < 0 or not GameState.can_dig() or dig_cd > 0.0:
		return false
	# Buraco grande demais para o nível de Cavar que você tem.
	if GameState.dig_level() < dig_nest.chambers[dig_chamber].size_class:
		return false
	if controls_enabled:
		return _dig_held()
	return bot and _bot_dig


# ------------------------------------------------------------- Língua

func mouth_real() -> Vector3:
	return camera.global_transform * SnoutBuilder.MOUTH


func mouth_view() -> Vector3:
	return viewmodel.global_transform * SnoutBuilder.MOUTH


func _wants_lick() -> bool:
	if controls_enabled:
		if GameState.lick_hold() and Input.is_action_pressed("lick"):
			return true
		return _lick_click > 0.0
	return bot and _bot_lick


## Correndo, só dá para lamber com Lamber Correndo.
func _lick_blocked() -> bool:
	return running and not GameState.can_lick_running()


func _update_tongue(delta: float) -> void:
	lick_cooldown -= delta
	# Com a língua ocupada o clique fica guardado (um só): no começo ela leva
	# 0,71 s, e um clique nesse tempo se perdia.
	if t_state == Tongue.IDLE and lick_cooldown <= 0.0:
		_lick_click = maxf(_lick_click - delta, 0.0)
	_blocked_note = maxf(_blocked_note - delta, 0.0)
	if t_state == Tongue.IDLE and lick_cooldown <= 0.0 and _wants_lick() and not _is_digging():
		if _lick_blocked():
			_lick_click = 0.0
			if _blocked_note <= 0.0:
				_blocked_note = 6.0
				lick_blocked_running.emit()
		else:
			_lick_click = 0.0
			_start_flick()
	match t_state:
		Tongue.OUT:
			t_time += delta
			# Com Mira, a ponta vai atrás do inseto até alcançar.
			if t_follow >= 0 and swarm.alive[t_follow] == 1 and swarm.mode[t_follow] != swarm.Mode.STUCK:
				t_target = swarm.body_point(t_follow)
			t_tip = _tip_at(t_time)
			if t_time >= t_dur_out:
				t_time = 0.0
				if t_hole:
					t_state = Tongue.SPIN
					Sfx.play("dig", -12.0, 1.6, 0.1)
				else:
					_capture()
					t_state = Tongue.BACK
		Tongue.SPIN:
			t_time += delta
			t_tip = _tip_at(t_time)
			if t_time >= OLHEIRO_SPIN:
				_capture_hole()
				t_target = t_tip
				t_state = Tongue.BACK
				t_time = 0.0
		Tongue.BACK:
			t_time += delta
			t_tip = _tip_at(t_time)
			_carry_stuck(t_tip)
			if t_time >= t_dur_back:
				_swallow()
				t_state = Tongue.IDLE


## Onde está a ponta da língua aos `t` segundos deste pedaço da lambida.
func _tip_at(t: float) -> Vector3:
	if t_state == Tongue.OUT:
		var k := clampf(t / t_dur_out, 0.0, 1.0)
		return mouth_view().lerp(t_target, 1.0 - pow(1.0 - k, 2.0))
	if t_state == Tongue.SPIN:
		# A ponta gira dentro do buraco, cada vez mais funda.
		var a := t * 22.0
		var depth := 0.03 + 0.05 * minf(t / OLHEIRO_SPIN, 1.0)
		return t_target + Vector3(cos(a) * 0.022, -depth, sin(a) * 0.022)
	var k := clampf(t / t_dur_back, 0.0, 1.0)
	return t_target.lerp(mouth_view(), k * k)


func _start_flick() -> void:
	var period := 1.0 / GameState.lick_rate()
	lick_cooldown = period
	t_dur_out = minf(period * 0.36, TONGUE_OUT_MAX)
	t_dur_back = period * 0.5
	t_hole = false
	if aim_hole:
		# Olheiro: a língua entra no buraco.
		t_hole = true
		_hole_of_flick = hole_nest
		_hole_ci_of_flick = hole_chamber
		t_follow = -1
		t_target = hole_point
		t_dur_out = maxf(t_dur_out, 0.16)
		t_dur_back = maxf(t_dur_back, 0.3)
		olheiro_cd = GameState.olheiro_cooldown()
		aim_hole = false
		t_state = Tongue.OUT
		t_time = 0.0
		GameState.count("licks")
		Sfx.play("tongue", -7.0, 0.85, 0.12)
		return
	var target := _straight_target()
	# Sem Mira, a língua vai reta. Com Mira, vai atrás do inseto mais perto
	# da mira e o acompanha. A tanajura no caminho ela sempre acompanha (voando,
	# ela sai do lugar antes de a ponta chegar).
	t_follow = -1
	var ant := _tracked_ant()
	if ant >= 0:
		target = swarm.body_point(ant)
		t_follow = ant
	else:
		t_follow = _path_tanajura
	t_target = target
	t_solid = _path_solid and t_follow < 0
	t_state = Tongue.OUT
	t_time = 0.0
	GameState.count("licks")
	Sfx.play("tongue", -7.0, 1.0, 0.12)


## Onde a língua chega indo reta: no chão (ou no monte) para onde você mira,
## no máximo até o alcance dela; ou numa tanajura voando no caminho.
func _straight_target() -> Vector3:
	var cam_t := camera.global_transform
	var origin := cam_t.origin
	var fwd := -cam_t.basis.z
	var mouth := mouth_real()
	var reach := GameState.tongue_range()
	var q := PhysicsRayQueryParameters3D.create(origin, origin + fwd * (reach + 1.0))
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var target := origin + fwd * (reach + 0.5)
	_path_solid = not hit.is_empty()
	if _path_solid:
		target = hit.position
	var off := target - mouth
	if off.length() > reach:
		_path_solid = false
		target = mouth + off.normalized() * reach
	# Tanajura voando no caminho: a língua para nela (e não no chão atrás).
	_path_tanajura = swarm.tanajura_on_path(origin, target, GameState.capture_radius())
	if _path_tanajura >= 0:
		target = swarm.body_point(_path_tanajura)
	# Cogumelos no caminho: a língua para neles.
	_path_mushroom = -1
	if _path_tanajura < 0 and _mushrooms():
		_path_mushroom = world.mushrooms.on_path(origin, target, GameState.capture_radius())
		if _path_mushroom >= 0:
			target = world.mushrooms.center(_path_mushroom)
	return target


## Com Língua Certeira, a formiga que a língua vai buscar (ou -1).
func _tracked_ant() -> int:
	if not GameState.tongue_tracking():
		return -1
	var cam_t := camera.global_transform
	var reach := GameState.tongue_range()
	var best: int = swarm.best_target(cam_t.origin, -cam_t.basis.z, reach + 0.7, cos(deg_to_rad(GameState.aim_cone_deg())))
	if best >= 0 and swarm.pos[best].distance_to(mouth_real()) > reach + 0.2:
		return -1
	return best


## Para a mira da tela: a formiga que a língua vai buscar e se a lambida pega alguma.
func _update_aim() -> void:
	aim_ant = _tracked_ant()
	swarm.aim_target = aim_ant
	if aim_ant >= 0:
		aim_hits = true
	elif Engine.get_physics_frames() % AIM_CHECK_EVERY == 1:
		# Só para a cor da mira: não precisa ser todo passo (a busca pelas formigas
		# de campo pesa onde há muitas; e fora do passo da fuga, que também busca).
		var target := _straight_target()
		aim_hits = swarm.any_near(target, GameState.capture_radius()) or _path_mushroom >= 0 \
				or (_mushrooms() and world.mushrooms.near(target, GameState.capture_radius()) >= 0)


func _capture() -> void:
	var res: Dictionary = swarm.lick(t_target, GameState.capture_radius(), GameState.lick_capacity())
	t_stuck = res.captured
	_stuck_offsets.clear()
	for i in t_stuck.size():
		_stuck_offsets.append(Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)) * 0.04)
	t_mushroom = -1
	if _mushrooms():
		t_mushroom = world.mushrooms.near(t_target, GameState.capture_radius())
		if t_mushroom >= 0:
			world.mushrooms.grab(t_mushroom)
			if t_stuck.is_empty():
				Sfx.play("slurp", -4.0, 0.9, 0.1)
	if res.queen_protected and t_stuck.is_empty():
		queen_blocked.emit()
		Sfx.play("deny", -8.0)
	if t_stuck.is_empty() and t_mushroom < 0:
		if not res.queen_protected:
			_miss()
	else:
		touch_fx.pop(TouchFx.DROPS, t_target)
	if t_stuck.size() > 0:
		GameState.count("licks_hit")
		Sfx.play_lick(-4.0)
		Settings.rumble(0.25, 0.0, 0.05)
		# As vizinhas da que foi pega saem correndo (com Corrida nível 3, não).
		if not GameState.insects_calm():
			swarm.scare(t_target, SCARE_RADIUS)


## Errou: um toque baixinho no que a língua bateu e, no chão, uns grãos de terra.
func _miss() -> void:
	if not t_solid:
		return
	if t_target.y - world.ground_height(t_target.x, t_target.z) < 0.08:
		touch_fx.pop(TouchFx.GRAINS, t_target)
		Sfx.play("dig", -19.0, 1.5, 0.12)
	else:
		Sfx.play("knock", -20.0, 1.5, 0.12)


## Olheiro: as formigas lá de dentro saem grudadas na ponta da língua.
func _capture_hole() -> void:
	t_mushroom = -1
	t_stuck = PackedInt32Array()
	if _hole_of_flick != null:
		t_stuck = colony.pull_from_hole(_hole_of_flick, _hole_ci_of_flick, t_tip, GameState.olheiro_ants())
	_stuck_offsets.clear()
	for i in t_stuck.size():
		_stuck_offsets.append(Vector3(randf_range(-1, 1), randf_range(-0.3, 1), randf_range(-1, 1)) * 0.04)
	if DevTools.args.has("olheiro"):
		print("OLHEIRO puxou ", t_stuck.size())
	if t_stuck.size() > 0:
		GameState.count("licks_hit")
		Sfx.play_lick(-3.0, 0.9)
		Settings.rumble(0.25, 0.0, 0.05)


## Olheiro: procura o buraco para onde a mira aponta (um olheiro do monte ou
## o túnel de uma câmara aberta), ao alcance da língua e com gente escondida.
func _update_hole_aim(aim: Vector2) -> void:
	hole_nest = null
	hole_chamber = -1
	hole_point = Vector3.INF
	aim_hole = false
	if not GameState.can_olheiro() or aim == Vector2.INF:
		return
	var reach := GameState.tongue_range() + 0.3
	var mouth := mouth_real()
	var best := OLHEIRO_AIM
	for n in world.nests:
		if aim.distance_to(n.center2) > n.radius + 8.0:
			continue
		if colony.hidden_behind(n, -1) > 0:
			for h in n.olheiro_holes():
				var d: float = aim.distance_to(Vector2(h.x, h.z)) - h.w
				var at := Vector3(h.x, h.y, h.z)
				if d < best and at.distance_to(mouth) < reach:
					best = d
					hole_nest = n
					hole_chamber = -1
					hole_point = at
		for ci in n.chambers.size():
			var c = n.chambers[ci]
			if not c.opened or colony.hidden_behind(n, ci) <= 0:
				continue
			var at: Vector3 = n.chamber_world_pos(c)
			var d: float = aim.distance_to(c.pos2) - 0.15
			if d < best and at.distance_to(mouth) < reach:
				best = d
				hole_nest = n
				hole_chamber = ci
				hole_point = at
	aim_hole = hole_nest != null and olheiro_cd <= 0.0


## Teste (--olheiro): vira a cabeça para o olheiro mais perto e lambe dentro dele.
func dev_olheiro() -> void:
	var best := Vector3.INF
	for n in world.nests:
		for h in n.olheiro_holes():
			var at := Vector3(h.x, h.y, h.z)
			if at.distance_to(global_position) < best.distance_to(global_position):
				best = at
	if best == Vector3.INF:
		return
	var to := best - camera.global_position
	yaw = atan2(-to.x, -to.z)
	pitch = atan2(to.y, Vector2(to.x, to.z).length())
	rotation.y = yaw
	head.rotation.x = pitch
	await get_tree().process_frame
	_update_hole_aim(_aim_ground())
	print("OLHEIRO alvo=", hole_point, " ok=", aim_hole, " escondidas=", colony.hidden_behind(hole_nest, hole_chamber) if hole_nest != null else -1)
	if aim_hole:
		_start_flick()


func _carry_stuck(tip: Vector3) -> void:
	var cam := camera.global_position
	var shrink := clampf(tip.distance_to(cam) / 0.9, 0.12, 1.0)
	if t_mushroom >= 0:
		world.mushrooms.carry(t_mushroom, tip - Vector3(0, 0.02, 0) * shrink, shrink)
	for k in t_stuck.size():
		var i := t_stuck[k]
		swarm.pos[i] = tip + _stuck_offsets[k] * shrink - Vector3(0, 0.02, 0) * shrink
		swarm.shrink[i] = shrink


func _swallow() -> void:
	if t_mushroom >= 0:
		world.mushrooms.eat(t_mushroom)
		t_mushroom = -1
		GameState.eat_mushroom()
		ate_mushroom.emit()
		Sfx.play("munch", -3.0, 0.85, 0.1, 3)
		Sfx.play("frenzy", -2.0)
	var n := t_stuck.size()
	if n == 0:
		return
	var taj := 0
	var queens := 0
	var value := 0
	var noel := false
	for i in t_stuck:
		if swarm.kind[i] == swarm.TANAJURA:
			taj += 1
		elif swarm.kind[i] == swarm.QUEEN:
			queens += 1
		if (swarm.carry[i] & 2) != 0:
			noel = true
		value += colony.ant_eaten(i)
		swarm.despawn(i)
	t_stuck = PackedInt32Array()
	GameState.add_eaten(value, taj, queens)
	ate.emit(value, taj, queens)
	if noel:
		# A de chapéu de Natal veio na língua: conta como achada, mesmo que
		# tenha sido pega de longe (collectible_ants.gd só olha até 3,5 m).
		GameState.collect("noel")
	Sfx.play_swallow(n)
	if n >= 14:
		Settings.rumble(0.35, 0.15, 0.09)
	if taj > 0:
		Sfx.play("frenzy", -2.0)
	if queens > 0:
		Sfx.play("queen", 0.0)


func _update_tongue_visual() -> void:
	if t_state == Tongue.IDLE:
		tongue_mi.visible = false
		return
	tongue_mi.visible = true
	# A ponta também anda a cada quadro, no mesmo atraso da câmera.
	var late := (1.0 - Engine.get_physics_interpolation_fraction()) * _step_delta
	var tip := _tip_at(maxf(t_time - late, 0.0))
	if t_state == Tongue.BACK:
		_carry_stuck(tip)
	tongue_mi.global_transform = Transform3D.IDENTITY
	var p0 := mouth_view()
	var p3 := tip
	var length := p0.distance_to(p3)
	var sdir := (camera.global_transform.basis * SnoutBuilder.SNOUT_DIR).normalized()
	var p1 := p0 + sdir * length * 0.3
	var p2 := p3.lerp(p0, 0.3) + Vector3(0, 0.05 * length, 0)
	if t_hole and t_state != Tongue.BACK:
		# Dentro do buraco: a língua desce quase reta e torce na boca dele.
		p2 = t_target + Vector3(0, 0.08 * length, 0) + (p3 - t_target) * 1.5
	tongue_mat.set_shader_parameter("p0", p0)
	tongue_mat.set_shader_parameter("p1", p1)
	tongue_mat.set_shader_parameter("p2", p2)
	tongue_mat.set_shader_parameter("p3", p3)
	tongue_mat.set_shader_parameter("r0", 0.0032)
	tongue_mat.set_shader_parameter("r1", 0.0095)
	tongue_mat.set_shader_parameter("wobble", 1.0 if t_state == Tongue.BACK or t_state == Tongue.SPIN else 0.3)


# ------------------------------------------------------------- Habilidades

func _update_abilities(delta: float) -> void:
	sniff_cd = maxf(sniff_cd - delta, 0.0)
	tremor_cd = maxf(tremor_cd - delta, 0.0)
	dig_cd = maxf(dig_cd - delta, 0.0)
	olheiro_cd = maxf(olheiro_cd - delta, 0.0)
	if sniff_left > 0.0:
		sniff_left -= delta
		world.scent_marks.set_fade(clampf(sniff_left / 0.8, 0.0, 1.0))
		if sniff_left <= 0.0:
			swarm.set_scent_overlay(false)
			sniff_target = Vector3.INF
			sniff_chambers.clear()
			world.scent_marks.set_fade(0.0)
	RenderingServer.global_shader_parameter_set("sniff_amount", clampf(sniff_left / 0.8, 0.0, 1.0))
	var want_sniff := controls_enabled and Input.is_action_just_pressed("sniff")
	if bot:
		_bot_sniff -= delta
		if _bot_sniff <= 0.0:
			_bot_sniff = 14.0
			want_sniff = true
	if want_sniff and sniff_cd <= 0.0 and GameState.can_sniff():
		do_sniff()
	# Formigueiro mais perto (para as dicas) e câmara fechada ao alcance das
	# garras (no monte ou no meio do campo).
	near_nest = null
	var p2 := Vector2(global_position.x, global_position.z)
	for n in world.nests:
		if p2.distance_to(n.center2) < n.radius + 2.0:
			near_nest = n
			break
	var prev_nest = dig_nest
	var prev_chamber := dig_chamber
	dig_nest = null
	dig_chamber = -1
	# Só a câmara para onde a mira aponta (e que está ao alcance das garras).
	var aim := _aim_ground()
	if t_state == Tongue.IDLE:
		_update_hole_aim(aim)
	if aim != Vector2.INF:
		var best_aim := DIG_AIM_MARGIN
		for n in world.nests:
			var ci: int = n.closed_chamber_near(aim, best_aim)
			if ci >= 0 and n.chambers[ci].edge_distance(p2) < DIG_REACH:
				dig_nest = n
				dig_chamber = ci
				best_aim = n.chambers[ci].edge_distance(aim)
	if prev_nest != null and (prev_nest != dig_nest or prev_chamber != dig_chamber):
		prev_nest.reset_dig(prev_chamber)
		dig_progress = 0.0
	if _is_digging():
		dig_progress += delta / GameState.dig_time()
		if _paw_hit(delta):
			Sfx.play("dig", -6.0, 1.0, 0.2)
			Settings.rumble(0.3, 0.15, 0.06)
			var at := aim + _paw_side()
			var y: float = world.ground_height(at.x, at.y) + dig_nest.cap_lift(dig_chamber, at)
			touch_fx.pop(TouchFx.CLODS, Vector3(at.x, y + 0.03, at.y), yaw)
			touch_fx.pop(TouchFx.PUFF, Vector3(at.x, y + 0.05, at.y))
		dig_nest.set_dig_progress(dig_chamber, dig_progress)
		if dig_progress >= 1.0:
			dig_progress = 0.0
			var opened_nest = dig_nest
			var opened_chamber := dig_chamber
			var released: int = colony.open_chamber(opened_nest, opened_chamber, false, GameState.dig_stun_time())
			dig_cd = GameState.dig_cooldown()
			_dig_latch = false
			shake = 0.5
			Sfx.play("burst", -2.0)
			Settings.rumble(0.5, 0.6, 0.22)
			dug.emit(opened_nest, opened_chamber, released)
	elif dig_progress > 0.0:
		dig_progress = maxf(dig_progress - delta * 2.0, 0.0)
		if dig_nest != null:
			dig_nest.set_dig_progress(dig_chamber, dig_progress)
			if dig_progress <= 0.0:
				dig_nest.reset_dig(dig_chamber)
	# Tronco da saída: com a clareira limpa, segurar E perto dele quebra o tronco.
	near_exit = world.exit_breakable and not world.exit_open and world.near_exit(p2, 2.4)
	if _breaking_exit():
		exit_progress += delta / 1.6
		if _paw_hit(delta):
			Sfx.play("dig", -5.0, 0.8, 0.2)
			Settings.rumble(0.3, 0.2, 0.06)
			var side := _paw_side()
			touch_fx.pop(TouchFx.CHIPS, camera.global_position - camera.global_basis.z * 0.9 \
				+ Vector3(side.x, -0.1, side.y), yaw)
		if exit_progress >= 1.0:
			exit_progress = 0.0
			world.break_exit()
			shake = 0.9
			Sfx.play("crack", 0.0)
			Settings.rumble(0.6, 0.9, 0.35)
			exit_broken.emit()
	else:
		exit_progress = maxf(exit_progress - delta * 2.0, 0.0)
	# Pulo: sobe nas pedras e sai dos buracos que cavou.
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	if controls_enabled and Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER
	var can_jump := is_on_floor() or (not _jumped and _air_time < JUMP_LATE)
	if _jump_buffer > 0.0 and can_jump and not _is_digging():
		_jump_buffer = 0.0
		_jump_request = true
		_jump_speed = JUMP_SPEED
		Sfx.play("step", -8.0, 0.85, 0.1, 4)
	var want_tremor := controls_enabled and Input.is_action_just_pressed("tremor")
	if bot and GameState.can_tremor() and tremor_cd <= 0.0:
		# Tremor quando vale a pena: um bolo de insetos em volta, ou o alvo
		# fugindo perto.
		var fleeing: bool = _bot_target >= 0 and swarm.alive[_bot_target] == 1 \
			and swarm.mode[_bot_target] == swarm.Mode.FLEE \
			and swarm.pos[_bot_target].distance_to(global_position) < GameState.tremor_radius() * 0.7
		want_tremor = _bot_crowd >= BOT_TREMOR_CROWD or fleeing
		if want_tremor:
			_bot_crowd = 0
	if want_tremor and GameState.can_tremor() and tremor_cd <= 0.0 and is_on_floor():
		do_tremor()
	if pull_time > 0.0:
		pull_time -= delta
		swarm.pull_target = mouth_real() + Basis(Vector3.UP, yaw) * Vector3(0, 0, -0.6)
	else:
		swarm.pull_target = Vector3.INF
	_tremor_anim = maxf(_tremor_anim - delta * 2.5, 0.0)


## De quem é o faro aqui: Vector2i(formigueiro, câmara) — a câmara aberta com
## moradoras a até 3 m (código formigueiro*16 + câmara), senão -1 e o
## formigueiro mais perto (contando o monte e as câmaras do campo dele).
func sniff_family_at(here: Vector2) -> Vector2i:
	for n in world.nests:
		var ci: int = n.open_chamber_near(here, 3.0)
		if ci >= 0:
			return Vector2i(n.index, n.index * 16 + ci)
	var best := -1
	var best_d := INF
	for n in world.nests:
		var d: float = here.distance_to(n.center2) - n.radius
		for c in n.chambers:
			if c.satellite:
				d = minf(d, c.edge_distance(here))
		if d < best_d:
			best_d = d
			best = n.index
	return Vector2i(best, -1)


## Farejar sem Família: a câmara aberta com moradoras mais perto, até o
## alcance do faro (código formigueiro*16 + câmara; -2 = nenhuma). Empate: a
## primeira da lista.
func nearest_sniff_chamber(here: Vector2) -> int:
	var best := -2
	var best_d := GameState.sniff_radius()
	for n in world.nests:
		for ci in n.chambers.size():
			var c = n.chambers[ci]
			if not c.opened or c.residents <= 0:
				continue
			var d: float = c.edge_distance(here)
			if d < best_d:
				best_d = d
				best = n.index * 16 + ci
	return best


func do_sniff() -> void:
	sniff_cd = GameState.sniff_cooldown()
	sniff_left = GameState.sniff_duration()
	var precision := GameState.sniff_precision()
	var here := Vector2(global_position.x, global_position.z)
	var fam := sniff_family_at(here)
	var radius := -1.0 if GameState.sniff_whole_family() else GameState.sniff_radius()
	var res: Dictionary
	if GameState.sniff_chamber_only():
		# Farejar sem Família: só as moradoras da câmara aberta mais perto.
		res = swarm.sniff_family(global_position, -1.0, fam.x, nearest_sniff_chamber(here), sniff_left)
	else:
		res = swarm.sniff_family(global_position, radius, fam.x, fam.y, sniff_left)
	# Família nível 3: as formigas farejadas aparecem nítidas através do capim.
	swarm.set_scent_overlay(precision >= 2)
	sniff_target = Vector3.INF
	var points: PackedVector3Array = res.points
	if not points.is_empty():
		# A bússola aponta o maior grupo. Família nível 1: um brilho sem foco
		# onde elas estão, visto através do capim.
		if precision == 1:
			world.scent_marks.show_clouds(points)
		var groups: Array = world.scent_marks.clusters(points)
		sniff_target = groups[0].center
	sniff_chambers.clear()
	if GameState.sniff_family_chambers() and fam.x >= 0:
		# Rastro: colunas de cheiro nas câmaras fechadas do formigueiro farejado.
		var nest = world.nests[fam.x]
		for c in nest.chambers:
			if not c.opened:
				sniff_chambers.append(nest.chamber_world_pos(c))
	var reach := GameState.sniff_chamber_reach()
	if reach > 0.0:
		for n in world.nests:
			if n.index == fam.x:
				continue
			for c in n.chambers:
				if not c.opened and here.distance_to(c.pos2) <= reach:
					sniff_chambers.append(n.chamber_world_pos(c))
	world.scent_marks.show_pillars(sniff_chambers)
	GameState.count("sniffs")
	Sfx.play("sniff", -3.0)
	sniffed.emit(res.count, false, res.nearest, sniff_chambers.size())


## Tremor: um pulo; a pancada (formigas tontas) vem quando ele cai no chão.
func do_tremor() -> void:
	tremor_cd = GameState.tremor_cooldown()
	_jump_request = true
	_jump_speed = GameState.tremor_jump_speed()
	_stomp_pending = true
	GameState.count("tremors")
	Sfx.play("step", -4.0, 0.7, 0.1, 4)


func _stomp() -> void:
	_stomp_pending = false
	var n: int = swarm.stun_radius(global_position, GameState.tremor_radius(), 3.0)
	if GameState.tremor_pulls():
		pull_time = 2.4
	shake = 1.0
	_tremor_anim = 1.0
	Sfx.play("tremor", 0.0)
	Settings.rumble(0.5, 0.9, 0.3)
	_dust_ring(GameState.tremor_radius())
	tremor_used.emit(n)


## Poeira que sobe em volta quando ele cai com força.
func _dust_ring(radius: float) -> void:
	DirtFx.dust_ring(world, global_position, radius)


## Um passo das garras cavando: verdadeiro quando uma delas bate.
func _paw_hit(delta: float) -> bool:
	if arm_anim <= 0.0:
		# Começando: a primeira batida vem assim que a pata aparece.
		_dig_swipe = PAW_HIT - PAW_SPEED * 0.12
		_dig_beat = -1
	_dig_swipe += delta * PAW_SPEED
	var beat := floori((_dig_swipe - PAW_HIT) / PI)
	if beat == _dig_beat:
		return false
	_dig_beat = beat
	return true


## Para que lado está a garra que bateu agora (x, z).
func _paw_side() -> Vector2:
	var side := 0.1 if _dig_beat % 2 == 0 else -0.1
	return Vector2(cos(yaw), -sin(yaw)) * side


func _update_arms(delta: float) -> void:
	var working := _is_digging() or _breaking_exit()
	var target := 1.0 if (working or _tremor_anim > 0.0) else 0.0
	arm_anim = move_toward(arm_anim, target, delta * 6.0)
	for k in arm_pivots.size():
		var pivot := arm_pivots[k]
		pivot.visible = arm_anim > 0.01
		var side := -1.0 if k == 0 else 1.0
		var late := (1.0 - Engine.get_physics_interpolation_fraction()) * _step_delta
		var swipe := sin(_dig_swipe - late * PAW_SPEED + k * PI) * 0.35 if working else -_tremor_anim * 0.5
		pivot.rotation = Vector3(lerpf(-1.4, 0.48, arm_anim) + swipe * arm_anim, side * 0.15, side * 0.1)


# ------------------------------------------------------------- Bot de teste

## Com --bot-objetivos, o bot prefere os insetos do ninho do objetivo (main.gd
## atualiza `bot_focus_nest`), como quem segue o cartão com a bússola e o Faro:
## os dos outros ninhos só valem a pena se estiverem BOT_FOCUS_FACTOR vezes
## mais perto.
const BOT_FOCUS_FACTOR := 3.0
## O bot usa o Tremor quando tem pelo menos isso de insetos no raio dele.
const BOT_TREMOR_CROWD := 12


func _bot_update(delta: float) -> void:
	_bot_think -= delta
	if GameState.ants_eaten != _bot_eaten:
		_bot_eaten = GameState.ants_eaten
		_bot_hungry = 0.0
	else:
		_bot_hungry += delta
	var field = swarm.field
	var field_pos := Vector3.INF
	if _bot_field.x >= 0:
		var st: Vector4 = field.ant_state(field.chunks[_bot_field.x], _bot_field.y)
		if st.w != INF:
			field_pos = Vector3(st.x, st.y, st.z)
	var lost: bool = _bot_target >= 0 and (swarm.alive[_bot_target] == 0 or swarm.mode[_bot_target] == swarm.Mode.STUCK)
	if _bot_hungry > 20.0:
		# Muito tempo sem comer: larga o alvo e dá uns passos para o lado.
		print("[bot] sem comer: pos=%s alvo=%d (tipo %d, modo %d) campo=%s alvo_pos=%s" % [global_position.snapped(Vector3.ONE * 0.1),
			_bot_target, swarm.kind[_bot_target] if _bot_target >= 0 else -1, swarm.mode[_bot_target] if _bot_target >= 0 else -1,
			_bot_field, (swarm.pos[_bot_target] if _bot_target >= 0 else field_pos).snapped(Vector3.ONE * 0.1)])
		if _bot_target >= 0:
			_bot_skip[_bot_target] = GameState.elapsed + 60.0
		elif _bot_field.x >= 0:
			_bot_skip[Vector2i(_bot_field)] = GameState.elapsed + 60.0
		_bot_hungry = 0.0
		lost = true
		_bot_side = -1.0 if randf() < 0.5 else 1.0
		_bot_side_t = 2.5
	# Alvo do campo sumiu (entrou no buraco): escolhe outro logo, mas sem
	# refazer a busca toda a cada quadro.
	var gone: bool = _bot_target < 0 and field_pos == Vector3.INF and _bot_think < 0.45
	if _bot_think <= 0.0 or lost or gone:
		_bot_think = 0.6
		_bot_pick_target(field)
		field_pos = Vector3.INF
		if _bot_field.x >= 0:
			var st: Vector4 = field.ant_state(field.chunks[_bot_field.x], _bot_field.y)
			field_pos = Vector3(st.x, st.y, st.z)
	_bot_lick = false
	_bot_input = Vector2.ZERO
	_bot_run = false
	if _bot_side_t > 0.0 and _bot_hungry < 3.0:
		# Acabou de desistir de um alvo: anda um pouco de lado antes de seguir.
		_bot_side_t -= delta
		_bot_input = Vector2(_bot_side, -0.3).normalized()
		return
	_bot_dig = dig_nest != null and GameState.can_dig() and dig_cd <= 0.0
	if _bot_dig:
		return
	var goal := Vector3.INF
	var to_chamber := false
	if _bot_target >= 0:
		goal = swarm.pos[_bot_target]
	elif field_pos != Vector3.INF:
		goal = field_pos + Vector3(0, 0.04, 0)
	if GameState.can_dig() and dig_cd <= 0.0:
		var ch := _bot_nearest_closed_chamber()
		if ch != Vector3.INF and (goal == Vector3.INF or ch.distance_to(global_position) + 10.0 < goal.distance_to(global_position)):
			goal = ch
			to_chamber = true
	if goal == Vector3.INF:
		return
	# Anda até o alvo (dá para subir nos montes) e mira na formiga.
	var move_goal := goal
	var cam_pos := camera.global_position
	var to_goal := goal - cam_pos
	var dist := Vector2(to_goal.x, to_goal.z).length()
	var reach := GameState.tongue_range()
	# Errando de longe faz tempo: chega bem perto antes de lamber de novo.
	var near := 0.9 if _bot_hungry > 6.0 else reach * 0.75
	var moving := to_chamber or dist > near
	var aim := move_goal if moving else goal
	var to := aim - cam_pos
	var flat_d := maxf(Vector2(to.x, to.z).length(), 0.01)
	var want_yaw := atan2(-to.x, -to.z)
	yaw = lerp_angle(yaw, want_yaw, minf(delta * 6.0, 1.0))
	# Indo cavar, olha para a câmara (as garras só cavam onde a mira aponta).
	var want_pitch := atan2(to.y, flat_d) if (not moving or to_chamber) else -0.15
	pitch = lerpf(pitch, clampf(want_pitch, deg_to_rad(-70.0), deg_to_rad(30.0)), minf(delta * 6.0, 1.0))
	if moving:
		if Vector2(move_goal.x - global_position.x, move_goal.z - global_position.z).length() > 0.25:
			_bot_input = Vector2(0, -1)
			# Correr assusta os insetos (menos com Corrida nível 3): sem ela,
			# só corre para longe; com ela, corre até perto do alvo.
			_bot_run = dist > (3.0 if GameState.has("patas_corrida_3") else 9.0)
			_bot_unstuck(delta)
		# Já ao alcance da língua: lambe andando (ou correndo, com Lamber Correndo).
		if not to_chamber and dist <= reach and (not _bot_run or GameState.can_lick_running()):
			_bot_lick = absf(angle_difference(yaw, want_yaw)) < 0.25
	else:
		_bot_lick = absf(angle_difference(yaw, want_yaw)) < 0.25


## Escolhe a formiga mais perto: entre as soltas (fugindo, das câmaras,
## rainhas, tanajuras) e as do campo (trilhas e passeios).
func _bot_pick_target(field) -> void:
	_bot_target = -1
	_bot_field = Vector2i(-1, -1)
	if GameState.can_tremor() and tremor_cd <= 0.0:
		var found: Array[Vector4] = []
		field.gather(global_position, GameState.tremor_radius() * 0.8, found)
		_bot_crowd = found.size()
	for k in _bot_skip.keys():
		if GameState.elapsed >= _bot_skip[k]:
			_bot_skip.erase(k)
	var best := INF
	var reach2 := GameState.tongue_range() * GameState.tongue_range()
	for i in swarm.CAPACITY:
		if swarm.alive[i] == 0 or swarm.mode[i] == swarm.Mode.STUCK or swarm._queen_blocked(i) or _bot_skip.has(i):
			continue
		var d: float = swarm.pos[i].distance_squared_to(global_position)
		# Tanajura voando foge mais rápido que o tamanduá andando: só vale
		# mirar nela quando ela passa perto.
		if swarm.kind[i] == swarm.TANAJURA and d > reach2:
			continue
		d = _bot_cost2(swarm.nest_of(i), d)
		if d < best:
			best = d
			_bot_target = i
	# Campo: primeiro o grupo mais perto (pela trilha ou pela câmara do passeio),
	# depois a formiga mais perto dentro dele.
	var me := Vector2(global_position.x, global_position.z)
	var best_ci := -1
	var best_cd := INF
	for ci in field.chunks.size():
		var ch = field.chunks[ci]
		if ch.alive <= 0:
			continue
		var cd := INF
		if ch.kind == field.TRAIL:
			for p in ch.trail.points:
				cd = minf(cd, p.distance_squared_to(me))
		else:
			cd = ch.home.distance_squared_to(me)
		cd = _bot_cost2(field.chunk_nest(ci), cd)
		if cd < best_cd:
			best_cd = cd
			best_ci = ci
	if best_ci < 0 or best_cd > best:
		return
	var ch = field.chunks[best_ci]
	var fbest := INF
	for i in ch.count:
		var p: Vector2 = field.ant_xz(ch, i)
		if p == Vector2.INF or _bot_skip.has(Vector2i(best_ci, i)):
			continue
		var d := _bot_cost2(field.chunk_nest(best_ci), p.distance_squared_to(me))
		if d < fbest:
			fbest = d
			_bot_field = Vector2i(best_ci, i)
	if _bot_field.x >= 0 and fbest < best:
		_bot_target = -1
	else:
		_bot_field = Vector2i(-1, -1)


## Se ficar preso numa árvore ou pedra, dá um passo de lado por um tempo.
func _bot_unstuck(delta: float) -> void:
	_bot_check -= delta
	if _bot_side_t > 0.0:
		_bot_side_t -= delta
		_bot_input = Vector2(_bot_side, -0.6).normalized()
		return
	if _bot_check <= 0.0:
		_bot_check = 1.2
		var moved := Vector2(global_position.x, global_position.z).distance_to(_bot_last_pos)
		_bot_last_pos = Vector2(global_position.x, global_position.z)
		if moved < 0.5:
			_bot_side = -1.0 if randf() < 0.5 else 1.0
			_bot_side_t = 1.4


func _bot_nearest_closed_chamber() -> Vector3:
	var best := Vector3.INF
	var best_d := INF
	for n in world.nests:
		for c in n.chambers:
			if c.opened or GameState.dig_level() < c.size_class:
				continue
			var p: Vector3 = n.chamber_world_pos(c)
			var d := _bot_cost2(n.index, p.distance_squared_to(global_position))
			if d < best_d:
				best_d = d
				best = p
	return best


## Custo de um alvo do ninho `nest` a `d2` (distância ao quadrado) do bot, na
## mesma escala: sem foco, ou do ninho do foco, é a própria distância.
func _bot_cost2(nest: int, d2: float) -> float:
	if bot_focus_nest < 0 or nest == bot_focus_nest:
		return d2
	return d2 * BOT_FOCUS_FACTOR * BOT_FOCUS_FACTOR


## Os cogumelos já existem (o mapa foi montado).
func _mushrooms() -> bool:
	return world != null and world.mushrooms != null

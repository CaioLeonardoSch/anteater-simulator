extends Node
## Ponto de entrada da demo. Monta o mundo, o enxame, o tamanduá e a interface,
## e controla os estados: menu inicial, jogando, pausa, árvore de habilidades e fim.

const World := preload("res://scripts/world/world.gd")
const Swarm := preload("res://scripts/ants/ant_swarm.gd")
const Colony := preload("res://scripts/ants/colony.gd")
const Player := preload("res://scripts/player/anteater.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const TabMenu := preload("res://scripts/ui/tab_menu.gd")
const Exploration := preload("res://scripts/world/exploration.gd")
const Menus := preload("res://scripts/ui/menus.gd")
const ModelLibrary := preload("res://scripts/model_library.gd")
const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const SnoutBuilder := preload("res://scripts/player/snout_builder.gd")
const AntMeshBuilder := preload("res://scripts/ants/ant_mesh_builder.gd")
const Props := preload("res://scripts/world/props.gd")
const CollectibleAnts := preload("res://scripts/world/collectible_ants.gd")
const Collectibles := preload("res://scripts/collectibles.gd")

enum State { LOADING, MENU, PLAYING, PAUSED, TREE, COMPLETE }

## Ao recomeçar, pula o menu e vai direto para um jogo novo.
static var skip_menu := false
const AUTOSAVE_EVERY := 30.0
## Ordem em que o bot de teste aprende as habilidades (junta pontos para a próxima).
## Bot de teste: compra uma habilidade de cada ramo por vez, nesta ordem, para
## as linhas crescerem juntas (ver _bot_buy).
const BOT_BRANCHES := [0, 1, 2, 3]
## Ordem do bot com --bot-compra=lingua (ver _bot_buy).
const BOT_LINGUA := ["lingua_segurar", "lingua_bocado_1", "garras_cavar", "lingua_bocado_2",
	"lingua_destreza_1", "garras_rapidez_1", "lingua_comprimento_1", "lingua_destreza_2"]

var state := State.LOADING
var world: World
var swarm: Swarm
var colony: Colony
var player: Player
var menu_cam: Camera3D
var ui: CanvasLayer
var hud: Hud
## O Caderno (Tab): mapa, árvore de habilidades e coleção.
var tab_ui: TabMenu
var exploration: Exploration
var menus: Menus
var fade: ColorRect

var _menu_t := 0.0
var _menu_center := Vector3.ZERO
var _complete_wait := -1.0
var _base_time_scale := 1.0
var _reloading := false
var _autosave := AUTOSAVE_EVERY
## Bot: de qual ramo é a vez de comprar, o arquivo do registro (--botlog) e o
## tempo até a próxima linha de progresso.
var _bot_turn := 0
var _bot_log: FileAccess
var _bot_log_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_base_time_scale = Engine.time_scale
	_bind_menu_buttons()
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	menus = Menus.new()
	ui.add_child(menus)
	menus.show_screen("loading")
	Settings.changed.connect(_apply_hud_visibility)
	fade = ColorRect.new()
	fade.color = Color(0.06, 0.03, 0.02, 1.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	top.add_child(fade)
	fade.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	_build_game()
	if DevTools.args.has("slot"):
		GameState.slot = clampi(int(DevTools.args.slot), 1, GameState.SLOTS)
	if DevTools.start_mode == "continue":
		_continue_game()
	elif DevTools.start_mode == "settings":
		_enter_menu()
		menus.open_settings(int(DevTools.args.get("tab", "0")))
	elif DevTools.start_mode == "slots":
		_enter_menu()
		menus._goto("slots", "title")
	elif skip_menu or DevTools.start_mode != "":
		skip_menu = false
		_start_play()
		if DevTools.start_mode == "tree":
			_open_tree(TabMenu.SKILLS)
		elif DevTools.start_mode == "colecao":
			_open_tree(TabMenu.COLLECTION)
		elif DevTools.start_mode == "map":
			_open_tree(TabMenu.MAP)
		elif DevTools.start_mode == "pause":
			_pause()
		elif DevTools.start_mode == "stats":
			_pause()
			menus._goto("stats", "pause")
		elif DevTools.start_mode == "end":
			GameState.playing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			hud.visible = false
			menus.show_end()
	else:
		_enter_menu()
	fade.modulate.a = 1.0
	create_tween().tween_property(fade, "modulate:a", 0.0, 0.8)


func _build_game() -> void:
	world = World.new()
	world.name = "World"
	if DevTools.peso > 0:
		# Teste de peso (docs/teste-de-peso.md, passo 4): a área grande no lugar da clareira.
		world.area = load("res://scripts/world/peso_area.gd").make(DevTools.peso, DevTools.peso_trail,
			DevTools.peso_roam, DevTools.peso_trees, DevTools.peso_models)
	# O Main roda sempre (menus), mas o mundo, as formigas e o tamanduá param na pausa.
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	world.build()
	swarm = Swarm.new()
	swarm.name = "Swarm"
	swarm.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(swarm)
	colony = Colony.new()
	colony.name = "Colony"
	colony.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(colony)
	swarm.setup(world, colony)
	colony.setup(world, swarm)
	colony.active = true
	DevTools.mark("formigas")
	if DevTools.peso > 0 or DevTools.args.has("tempos"):
		_print_split()
	player = Player.new()
	player.name = "Anteater"
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	player.setup(world, swarm, colony)
	player.place_at(world.player_start, world.player_start_yaw)
	player.exit_broken.connect(_on_exit_broken)
	# As formigas colecionáveis, fantasiadas, nos lugares escondidos.
	var collectibles := CollectibleAnts.new()
	collectibles.name = "Colecionaveis"
	world.add_child(collectibles)
	collectibles.setup(world, player, swarm)
	menu_cam = Camera3D.new()
	menu_cam.name = "MenuCamera"
	menu_cam.fov = 62.0
	menu_cam.near = 0.03
	add_child(menu_cam)
	var t = world.trails.trails[world.start_trail_index]
	var c2: Vector2 = t.point_at(t.length * 0.62)
	_menu_center = Vector3(c2.x, world.ground_height(c2.x, c2.y), c2.y)
	# Tamanduá de corpo inteiro (modelo de IA opcional) posando no menu.
	var showcase := ModelLibrary.instantiate("tamandua", Vector3(2.2, 0, 2.2))
	if showcase:
		var sp := _menu_center + Vector3(1.4, 0, 1.0)
		sp.y = world.ground_height(sp.x, sp.z)
		showcase.position = sp
		showcase.rotation.y = 0.8
		world.add_child(showcase)
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(player, swarm, colony, world)
	get_window().size_changed.connect(_fit_ui)
	Settings.changed.connect(_fit_ui)
	hud.visible = false
	exploration = Exploration.new()
	exploration.name = "Exploration"
	exploration.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(exploration)
	exploration.setup(player)
	tab_ui = TabMenu.new()
	ui.add_child(tab_ui)
	tab_ui.setup(player, world, colony, exploration)
	tab_ui.visible = false
	tab_ui.closed.connect(_close_tree)
	# Foto da clareira vista de cima para o mapa (enquanto a tela ainda está escura).
	tab_ui.map_view.take_shot()
	DevTools.mark("tamanduá, interface e foto do mapa")
	ui.move_child(menus, -1)
	menus.setup_stats(world, colony)
	_fit_ui(true)
	menus.play_pressed.connect(_on_play_pressed)
	menus.continue_pressed.connect(_on_continue_pressed)
	menus.slot_chosen.connect(_on_slot_chosen)
	menus.resume_pressed.connect(_resume)
	menus.restart_pressed.connect(_restart)
	menus.main_menu_pressed.connect(_to_main_menu)
	menus.skill_tree_pressed.connect(_open_tree.bind(TabMenu.SKILLS))
	GameState.level_completed.connect(_on_complete)
	GameState.ants_eaten_changed.connect(_on_eaten_changed)
	# O bônus de ninho limpo também dá pontos para o bot gastar.
	GameState.bonus_earned.connect(func(_p): _on_eaten_changed(GameState.ants_eaten, 0))
	colony.chamber_opened.connect(func(_n, _ci): GameState.count("chambers_opened"))
	colony.nest_cleaned.connect(func(_n): GameState.count("nests_cleaned"))
	# Marco 2: a primeira câmara aberta abre as linhas das Garras e o Olheiro.
	colony.chamber_opened.connect(func(_n, _ci): GameState.reach_marco(GameState.MARCO_CAMARA))
	# Cada ninho limpo dá pontos na hora; o primeiro é o marco 4 (Cavar fundo
	# nível 1 vem de presente).
	colony.nest_cleaned.connect(func(_n): GameState.add_bonus(GameState.NEST_BONUS))
	colony.nest_cleaned.connect(func(_n): GameState.reach_marco(GameState.MARCO_NINHO))
	# Marco 8: só falta o buraco da rainha (Cavar fundo nível 2 vem de presente).
	colony.only_queen_left.connect(func(): GameState.reach_marco(GameState.MARCO_RAINHA))
	if DevTools.autoplay and DevTools.args.has("botlog"):
		_bot_log = FileAccess.open(String(DevTools.args.botlog), FileAccess.WRITE)
		_bot_log.store_line("tempo;insetos;formigueiros;pontos_sobrando;habilidades;tremores;evento;detalhe")
		colony.nest_cleaned.connect(func(n): _bot_write.call_deferred("formigueiro", "%s (%s)" % [n.display_name, "grande" if n.big else ("médio" if n.medium else "pequeno")]))
		hud.objectives.step_done.connect(func(id): _bot_write.call_deferred("objetivo", id))
		GameState.marco_reached.connect(func(m): _bot_write.call_deferred("marco", str(m)))
	Settings.changed.connect(world.apply_graphics)
	Settings.changed.connect(_apply_sniff_color)
	_apply_sniff_color()
	Sfx.start_ambience()
	Sfx.start_music()


func _apply_sniff_color() -> void:
	swarm.set_sniff_color(Settings.sniff_color())
	world.scent_marks.set_color(Settings.sniff_color())


## Tamanho do HUD (configurações) e o menor tamanho das letras nesta janela.
## `force`: a interface acabou de ser criada e ainda não tem esses tamanhos.
func _fit_ui(force: bool = false) -> void:
	var px := get_window().get_final_transform().get_scale().y
	var hud_px := px * Settings.hud_size
	if not force and is_equal_approx(px, UiTheme.ui_px) and is_equal_approx(hud_px, UiTheme.hud_px):
		return
	UiTheme.ui_px = px
	UiTheme.hud_px = hud_px
	hud.set_hud_scale(Settings.hud_size)
	for c in ui.get_children():
		UiTheme.refit(c, c == hud)


## A interface some com "Mostrar a interface" desligado (ou --nohud nos testes).
func _apply_hud_visibility() -> void:
	if state == State.PLAYING or state == State.TREE or state == State.PAUSED:
		hud.visible = Settings.show_hud and not DevTools.args.has("nohud")


func _enter_menu() -> void:
	state = State.MENU
	GameState.playing = false
	get_tree().paused = false
	menu_cam.current = true
	hud.visible = false
	player.controls_enabled = false
	menus.show_screen("title")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.set_music_duck(0.0)


func _on_play_pressed() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.35)
	tw.tween_callback(_start_play)
	tw.tween_property(fade, "modulate:a", 0.0, 0.6)


## Escolheu um jogo salvo: continua ele, ou começa um jogo novo se estiver vazio.
func _on_slot_chosen(slot: int) -> void:
	GameState.slot = slot
	if GameState.has_saved_game():
		_on_continue_pressed()
	else:
		_on_play_pressed()


func _on_continue_pressed() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.35)
	tw.tween_callback(_continue_game)
	tw.tween_property(fade, "modulate:a", 0.0, 0.6)


## Jogo novo.
func _start_play() -> void:
	GameState.reset_run()
	GameState.mode = GameState.MODE_NORMAL
	player.place_at(world.player_start, world.player_start_yaw)
	_begin_playing()
	save_game()
	# Ele acorda na caverna com fome: a barriga ronca uma vez.
	if DevTools.start_mode == "" or DevTools.args.has("growl"):
		get_tree().create_timer(1.4).timeout.connect(_belly_growl)
	if DevTools.give > 0:
		GameState.add_eaten(DevTools.give * GameState.ANTS_PER_POINT)
		GameState.combo = 0
		GameState.best_combo = 0
	for id in DevTools.buy:
		# "id:2" = só os 2 primeiros cliques.
		var parts := id.split(":")
		GameState.grant(parts[0], int(parts[1]) if parts.size() > 1 else 0)
	if DevTools.pose.size() >= 4:
		player.place_at(Vector2(DevTools.pose[0], DevTools.pose[1]), deg_to_rad(DevTools.pose[2]))
		player.pitch = deg_to_rad(DevTools.pose[3])
	if DevTools.args.has("explored"):
		# Teste: o mapa todo já explorado.
		exploration.reveal(Vector2.ZERO, 80.0)
	if DevTools.args.has("marker"):
		# Teste: um marcador no mapa (--marker=x,z).
		var mk := String(DevTools.args.marker).split(",")
		GameState.marker = Vector2(float(mk[0]), float(mk[1]))
	if DevTools.args.has("sniff"):
		# Teste: fareja sozinho nesse instante (para capturas do faro).
		get_tree().create_timer(float(DevTools.args.sniff)).timeout.connect(player.do_sniff)
	if DevTools.args.has("olheiro"):
		# Teste: mira no olheiro mais perto e lambe nesse instante.
		get_tree().create_timer(float(DevTools.args.olheiro)).timeout.connect(player.dev_olheiro)
	if DevTools.args.has("open"):
		# Teste: abre todas as câmaras de um formigueiro (ou de todos, com --open=all).
		for nest in world.nests:
			if DevTools.args.open == "all" or nest.index == int(DevTools.args.open):
				for ci in nest.chambers.size():
					colony.open_chamber(nest, ci)


## Testes (--peso, --tempos): quantos insetos ficaram em cada peça (trilhas, passeando em
## volta das câmaras do campo e morando nas câmaras).
func _print_split() -> void:
	var on_trails := 0
	var roaming := 0
	var residents := 0
	var chambers := 0
	for nest in world.nests:
		on_trails += nest.pool
		roaming += nest.roamers_left()
		residents += nest.residents_left()
		chambers += nest.chambers.size()
	print("[formigas] repartidos: %d nas trilhas, %d passeando, %d nas câmaras (%d câmaras, %d formigueiros, %d trilhas)" % [
		on_trails, roaming, residents, chambers, world.nests.size(), world.trails.trails.size()])


## Continua o jogo salvo (ou começa um novo, se não houver).
func _continue_game() -> void:
	var data := GameState.read_saved_game()
	if data.is_empty():
		_start_play()
		return
	GameState.reset_run()
	GameState.from_save(data.get("state", {}), int(data.get("version", GameState.SAVE_VERSION)))
	colony.from_save(data.get("colony", {}))
	# Marcos que vêm da colônia (num jogo salvo da versão 8, o do ninho limpo
	# chega aqui pela primeira vez, com o presente novo).
	if colony.nests_cleaned() > 0:
		GameState.reach_marco(GameState.MARCO_NINHO)
	if colony.rest_left() == 0:
		GameState.reach_marco(GameState.MARCO_RAINHA)
	exploration.from_save(String(data.get("explored", "")))
	world.mushrooms.from_save(data.get("mushrooms", []))
	var p: Dictionary = data.get("player", {})
	player.place_at(Vector2(float(p.get("x", world.player_start.x)), float(p.get("z", world.player_start.y))),
		float(p.get("yaw", world.player_start_yaw)))
	player.pitch = float(p.get("pitch", -0.12))
	_begin_playing()
	if GameState.skills_refunded:
		# Jogo salvo de antes da árvore com cliques: os pontos voltaram.
		GameState.skills_refunded = false
		save_game()
	if GameState.completed:
		# A clareira já estava limpa: o tronco da saída continua esperando as garras.
		world.exit_breakable = true


func _begin_playing() -> void:
	GameState.playing = true
	state = State.PLAYING
	_autosave = AUTOSAVE_EVERY
	if DevTools.args.has("colecao"):
		# Teste: este jogo já tem essas na coleção (--colecao=all ou ids
		# separados por vírgula); elas não contam para as conquistas.
		var ids := String(DevTools.args.colecao).split(",", false)
		for c in Collectibles.LIST:
			if ids.has("all") or ids.has(String(c.id)):
				GameState.collection[c.id] = 0
	player.camera.current = true
	player.bot = DevTools.autoplay
	player.controls_enabled = not DevTools.autoplay
	menus.show_screen("")
	# "Mostrar a interface" desligado (ou --nohud nos testes) esconde o HUD.
	_apply_hud_visibility()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_music_duck(0.35)


## Salva o progresso (formigas, câmaras, habilidades e onde o tamanduá está).
func save_game() -> void:
	if state == State.COMPLETE:
		return
	var gp := player.global_position
	var ok := GameState.write_saved_game({
		"version": GameState.SAVE_VERSION,
		"state": GameState.to_save(),
		"colony": colony.to_save(),
		"player": {"x": gp.x, "z": gp.z, "yaw": player.yaw, "pitch": player.pitch},
		"explored": exploration.to_save(),
		"mushrooms": world.mushrooms.to_save(),
	})
	if hud:
		hud.show_saved(ok)


## Pausa e árvore são tratadas em _input (antes da interface): assim o TAB
## fecha a árvore em vez de só trocar o foco entre os botões.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		match state:
			State.PLAYING:
				_pause()
			State.PAUSED:
				if menus.current() == "pause":
					_resume()
				else:
					menus.show_screen("pause")
			State.TREE:
				_close_tree()
			State.MENU:
				if menus.current() != "title":
					menus.show_screen("title")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("skill_tree") and state in [State.PLAYING, State.TREE]:
		if state == State.PLAYING:
			# Com a dica de cadeado na tela, abre direto naquela habilidade;
			# sem ela, na última aba que estava aberta.
			var skill := hud.locked_skill()
			if skill.is_empty():
				_open_tree(tab_ui.page)
			else:
				_open_tree(TabMenu.SKILLS, skill)
		else:
			_close_tree()
		get_viewport().set_input_as_handled()
	elif (event.is_action_pressed("open_map") or event.is_action_pressed("open_skills")
			or event.is_action_pressed("open_collection")) and state in [State.PLAYING, State.TREE]:
		# M abre o mapa, H as habilidades e C a coleção; na mesma aba, fecha.
		var page := TabMenu.MAP
		if event.is_action_pressed("open_skills"):
			page = TabMenu.SKILLS
		elif event.is_action_pressed("open_collection"):
			page = TabMenu.COLLECTION
		if state == State.PLAYING:
			_open_tree(page)
		elif tab_ui.page == page:
			_close_tree()
		else:
			tab_ui.show_page(page)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		# B do controle (e o Esc, se a pausa mudou de tecla). Com uma lista
		# aberta não chega aqui: a janela dela fica com o evento e se fecha.
		_go_back()


## Volta uma tela: a mesma coisa que o botão Voltar, ou continuar o jogo.
func _go_back() -> void:
	if state == State.MENU and menus.current() != "title" \
			or state == State.PAUSED and menus.current() != "pause":
		menus.show_screen("title" if state == State.MENU else "pause")
		get_viewport().set_input_as_handled()
	elif state in [State.PAUSED, State.TREE]:
		get_viewport().set_input_as_handled()
		# B também é o Tremor: o jogo só volta depois do passo de física deste
		# aperto, senão o tamanduá pulava ao fechar o menu.
		var from := state
		await get_tree().physics_frame
		await get_tree().physics_frame
		if state != from:
			return
		if from == State.TREE:
			_close_tree()
		elif menus.current() == "pause":
			_resume()


## O Godot não liga nenhum botão do controle a confirmar e voltar nos menus:
## A confirma e B volta.
func _bind_menu_buttons() -> void:
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var ev := InputEventJoypadButton.new()
		ev.device = -1
		ev.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], ev):
			InputMap.action_add_event(pair[0], ev)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.PLAYING and event is InputEventMouseButton and event.pressed \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == State.PLAYING and not DevTools.autoplay \
			and not DevTools.measuring:
		_pause()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and state in [State.PLAYING, State.PAUSED, State.TREE]:
		save_game()


func _pause() -> void:
	state = State.PAUSED
	save_game()
	get_tree().paused = true
	menus.show_screen("pause")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.set_music_duck(0.8)


func _resume() -> void:
	state = State.PLAYING
	get_tree().paused = false
	menus.show_screen("")
	tab_ui.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.set_music_duck(0.35)


## Abre o Caderno na aba `page` (Tab: a última aberta; M: mapa; H: habilidades;
## C: coleção).
func _open_tree(page: int = TabMenu.MAP, focus_skill: String = "") -> void:
	if state == State.COMPLETE:
		return
	state = State.TREE
	get_tree().paused = true
	menus.show_screen("")
	Settings.learn_hint("map")
	tab_ui.open(page, focus_skill)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play("ui_open", -6.0)


func _close_tree() -> void:
	tab_ui.visible = false
	_resume()


func _restart() -> void:
	GameState.delete_saved_game()
	skip_menu = true
	_reload()


func _to_main_menu() -> void:
	if state in [State.PLAYING, State.PAUSED, State.TREE]:
		save_game()
	skip_menu = false
	_reload()


func _exit_tree() -> void:
	if _reloading:
		return
	# Saindo do jogo: solta os recursos guardados em variáveis estáticas.
	UiTheme._theme = null
	SnoutBuilder._strands = null
	AntMeshBuilder.body_material = null
	AntMeshBuilder.wing_material = null
	Props.noise = null


func _reload() -> void:
	_reloading = true
	get_tree().paused = false
	Engine.time_scale = _base_time_scale
	GameState.playing = false
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade, "modulate:a", 1.0, 0.3)
	tw.tween_callback(func(): get_tree().reload_current_scene())


func _on_eaten_changed(_total: int, _delta: int) -> void:
	if DevTools.autoplay and state == State.PLAYING:
		_bot_buy()


## Bot de teste: compra em rodízio, uma habilidade de cada ramo por vez (Língua,
## Garras, Patas, Faro). No ramo da vez, pega a de menor nível (a mais perto da
## raiz) e, empatando, a mais barata; assim as linhas de dentro do ramo também
## crescem juntas. Se ainda não dá para pagar, espera juntar os pontos (não
## pula para outro ramo). Ramo terminado (ou trancado) sai do rodízio.
## Com --bot-compra=lingua, antes do rodízio vem BOT_LINGUA, na ordem: a
## primeira dessa lista que já abriu espera os pontos (o jogador que só
## melhora a língua e o Cavar). As chaves (Cavar fundo) vêm de presente.
func _bot_buy() -> void:
	if String(DevTools.args.get("bot-compra", "rodizio")) == "lingua":
		for id in BOT_LINGUA:
			if GameState.upgrade_state(id) == 1:
				if GameState.can_buy(id):
					_bot_buy_one(id)
				return
	for _i in BOT_BRANCHES.size() * 2:
		var id := _bot_next(BOT_BRANCHES[_bot_turn % BOT_BRANCHES.size()])
		if id.is_empty():
			_bot_turn += 1
			continue
		if not GameState.can_buy(id):
			return
		_bot_buy_one(id)
		_bot_turn += 1


func _bot_buy_one(id: String) -> void:
	var cost := GameState.cost_of(id)
	GameState.buy(id)
	var u := GameState.get_upgrade(id)
	print("[bot] comprou %s (%d/%d) com %d formigas comidas" % [id, GameState.rank(id),
		GameState.max_rank(id), GameState.ants_eaten])
	_bot_write("compra", "%s;%s %d/%d;%d" % [id, u.name, GameState.rank(id), GameState.max_rank(id), cost])


## A próxima habilidade do ramo para o bot: requisitos prontos, sem área trancada,
## a de menor nível e, empatando, a mais barata. Vazio se não há nenhuma.
func _bot_next(branch: int) -> String:
	var best := ""
	var best_key := Vector2(INF, INF)
	for u in GameState.UPGRADES:
		if u.branch != branch or GameState.complete(u.id) or GameState.upgrade_state(u.id) != 1:
			continue
		var key := Vector2(_bot_depth(u.id), GameState.cost_of(u.id))
		if key.x < best_key.x or (key.x == best_key.x and key.y < best_key.y):
			best_key = key
			best = u.id
	return best


func _bot_depth(id: String) -> int:
	var req: Array = GameState.get_upgrade(id).requires
	return 0 if req.is_empty() else 1 + _bot_depth(req[0])


## Registro do bot (--botlog=arquivo.csv): tempo de jogo, insetos comidos,
## formigueiros limpos, pontos sobrando, habilidades, tremores usados, o que
## aconteceu e detalhes.
func _bot_write(what: String, detail: String = "") -> void:
	if _bot_log == null:
		return
	_bot_log.store_line("%.1f;%d;%d;%d;%d;%d;%s;%s" % [GameState.elapsed, GameState.ants_eaten,
		colony.nests_cleaned(), GameState.points_available(), GameState.clicks_total(),
		int(GameState.stat("tremors")), what, detail])
	_bot_log.flush()


## Clareira 100% limpa: o tronco da saída já pode ser quebrado com as garras.
func _on_complete(_time: float) -> void:
	if _bot_log:
		_bot_write("fim")
		get_tree().quit()
	world.exit_breakable = true
	Sfx.play("complete", 0.0)
	save_game()


func _belly_growl() -> void:
	if state != State.PLAYING:
		return
	Sfx.play("growl", 0.0)
	player.shake = 0.35


## O tronco foi quebrado: a passagem para a área 2 está aberta (fim da demo).
func _on_exit_broken() -> void:
	# O jogo salvo fica, com o tronco ainda esperando as garras: dá para voltar
	# à clareira (e achar as formigas fantasiadas que faltam).
	save_game()
	GameState.count("exit_broken")
	state = State.COMPLETE
	player.controls_enabled = false
	player.bot = false
	Engine.time_scale = _base_time_scale * 0.35
	_complete_wait = 2.6


func _process(delta: float) -> void:
	if state == State.PLAYING:
		_autosave -= delta / maxf(Engine.time_scale, 0.01)
		if _autosave <= 0.0:
			_autosave = AUTOSAVE_EVERY
			save_game()
		if _bot_log:
			_bot_log_t -= delta
			if _bot_log_t <= 0.0:
				_bot_log_t = 30.0
				_bot_write("progresso")
		if player.bot and DevTools.args.has("bot-objetivos"):
			player.bot_focus_nest = hud.objectives.target_nest()
	if state == State.MENU and menu_cam:
		_menu_t += delta
		var a := _menu_t * 0.06 + 2.2
		var pos := _menu_center + Vector3(cos(a) * 3.2, 0.0, sin(a) * 3.2)
		pos.y = world.ground_height(pos.x, pos.z) + 0.55 + sin(_menu_t * 0.3) * 0.08
		menu_cam.global_position = pos
		menu_cam.look_at(_menu_center + Vector3(0, 0.25, 0) + Vector3(cos(a + 1.9), 0, sin(a + 1.9)) * 2.0)
		RenderingServer.global_shader_parameter_set("player_pos", Vector3(9999, 0, 9999))
		world.follow_camera(pos)
		swarm.cam_pos = pos
	if state == State.COMPLETE and _complete_wait > 0.0:
		_complete_wait -= delta / maxf(Engine.time_scale, 0.01)
		if _complete_wait <= 0.0:
			Engine.time_scale = _base_time_scale
			GameState.playing = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			hud.visible = false
			menus.show_end()

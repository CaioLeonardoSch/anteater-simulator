extends Node
## Ferramentas de desenvolvimento, ativadas só por argumentos de linha de comando
## (depois de "--"). Exemplos:
##   godot --path . -- --start=play --captures=3:shot.png --quit
##   godot --path . -- --start=play --autoplay --timescale=3 --stats
## Opções:
##   --start=play|tree|complete   pula o menu
##   --captures=SEG:arquivo.png,... salva capturas de tela nesses instantes
##   --quit                       fecha depois da última captura
##   --quit-after=SEG             fecha depois de SEG segundos
##   --autoplay                   um "bot" controla o tamanduá e compra as habilidades
##                                em rodízio entre os ramos
##   --botlog=arquivo.csv         o bot anota cada compra, formigueiro limpo e o
##                                progresso a cada 30 s de jogo; fecha no fim
##   --bot-compra=lingua          o bot compra primeiro a língua e o Cavar (main.gd,
##                                BOT_LINGUA) e depois em rodízio; sem isso, só rodízio
##   --bot-objetivos              o bot prefere os insetos do ninho do objetivo
##                                (como quem segue o cartão de objetivo)
##   --physics-scale              com --timescale, roda a física mais vezes por
##                                segundo (o mesmo passo de 1/60 s do jogo normal)
##   --give=N                     começa com N formigas comidas
##   --buy=id1,id2:2              compra upgrades no início (id:N = só N cliques)
##   --timescale=K                acelera o tempo do jogo
##   --pose=x,z,yaw,pitch         posiciona o jogador
##   --open=N|all                 abre as câmaras do formigueiro N (ou de todos)
##   --allow-save                 deixa o bot salvar o jogo (teste)
##   --start=continue             continua o jogo salvo
##   --recado=NOME                volta à situação de um recado do F1 (recados/); não salva nada
##   --start=slots                abre a tela dos jogos salvos
##   --slot=N                     usa o jogo salvo N (1 a 3)
##   --start=mode                 abre a escolha do modo (jogo novo)
##   --start=pause                abre a pausa
##   --start=stats                abre as estatísticas (pela pausa)
##   --start=end                  abre a tela do fim (com as estatísticas)
##   --start=colecao              abre a aba Coleção (no Caderno)
##   --colecao=all|abobora,noel   o jogo já tem essas formigas na coleção (não contam para as conquistas)
##   --mode=relogio               o jogo novo é contra o relógio
##   --conquistas                 mostra as conquistas (escondidas na demo)
##   --start=settings --tab=N     abre as configurações na aba N
##   --sniff=SEG                  fareja sozinho depois de SEG segundos
##   --olheiro=SEG                mira no olheiro mais perto e lambe (Olheiro) depois de SEG segundos
##   --hats                       chapéu de Natal em uma formiga a cada 20
##   --stats                      imprime FPS e estatísticas de render a cada segundo
##   --counter=a|b|c              esboço do canto esquerdo (medalhão e pontos), só para prints
## Medição (teste de peso, docs/teste-de-peso.md):
##   --render-size=3440x1440      desenha o jogo nesse tamanho, qualquer que seja a janela
##                                (mede e captura como num monitor desse tamanho)
##   --volta=arquivo.csv          volta de medição: vai a cada lugar, espera --esperar=3 s,
##                                anota --anotar=20 s e acrescenta uma linha por lugar no CSV;
##                                fecha no fim. Os quadros são medidos no relógio de verdade
##                                (com a física atrasada, o do jogo anda mais devagar).
##                                processo e física: o pior tempo de cada segundo (como no
##                                F3), na média dos 20 s
##   --lugares=nome@x,z,rumo,incl|...  os lugares da volta (sem isso, os três da clareira);
##                                sem pose = onde o jogo começa (ex.: "caverna"); "+lamber"
##                                no fim do nome = lambe sem parar
##   --rotulo=texto               coluna livre do CSV (ex.: media, dia-a-dia)
##   --fotos=pasta/prefixo        uma captura de cada lugar (prefixo-lugar.jpg, metade do tamanho)
##   --jogar=SEG                  no menu, clica em Jogar depois de SEG s e mede até dar para andar
##   --tempos                     imprime quanto demora cada parte da montagem do mundo e
##                                como os insetos ficaram repartidos
##   --peso=N                     a área de teste grande (scripts/world/peso_area.gd), com N
##                                insetos; não salva jogo nem conquista. As contas dos montes
##                                ficam guardadas em .godot/teste_de_peso (uns 160 MB; veja
##                                scripts/world/peso_mounds.gd): a 1ª abertura de cada mapa
##                                leva uns 8 s a mais. Com ela:
##     --partes=20,35             % de cada formigueiro nas trilhas e passeando (o resto mora
##                                nas câmaras; padrão: a proporção de hoje)
##     --arvores=N                árvores de enfeite (padrão 1000)
##     --modelos=N                só N modelos de árvore, repetidos (padrão 20, o teto da
##                                seção 8.3 do plano do Cupinzeiro; 0 = cada uma a sua)

var args: Dictionary = {}
var start_mode: String = ""
var autoplay := false
var recado := ""
var give := 0
var buy: PackedStringArray = []
var pose: PackedFloat32Array = []
var _captures: Array = []
var _quit_when_done := false
var _quit_after := -1.0
var _stats := false
var _time := 0.0
var _stat_timer := 0.0
var _frames := 0
## A volta de medição está rodando (o jogo não pausa ao perder o foco).
var measuring := false
## Teste de peso (--peso=N): insetos da área grande (0 = o jogo de sempre), a
## parte nas trilhas e passeando, árvores de enfeite e modelos de árvore.
var peso := 0
var peso_trail := 0.2
var peso_roam := 0.35
var peso_trees := 1000
var peso_models := 20
var _mark_t := 0

## Os três lugares da clareira (passo 1 do teste de peso): a caverna do começo,
## o meio (olhando o ninho do centro) e entre o ninho da rainha e a saída.
const ROUTE_CLAREIRA := "caverna|meio@2,8,0,-7|saida@-20,6,-51,-7"
const MAIN_LOADING := 0
const MAIN_MENU := 1
const MAIN_PLAYING := 2
var _route: Array = []
var _route_i := -1
var _route_t := 0.0
var _route_rec := false
var _rec: Dictionary = {}
var _wait := 3.0
var _rec_len := 20.0
var _boot_logged := false
var _jogar_at := -1.0
var _menu_t := 0.0
var _jogar_t0 := 0
var _after_play := 0.0
var _after_play_worst := 0.0
## Relógio de verdade no quadro anterior (µs), para medir os quadros (veja _measure).
var _wall_us := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--"):
			s = s.substr(2)
		var eq := s.find("=")
		if eq >= 0:
			args[s.substr(0, eq)] = s.substr(eq + 1)
		else:
			args[s] = "1"
	if args.is_empty():
		set_process(false)
		return
	start_mode = String(args.get("start", ""))
	autoplay = args.has("autoplay")
	recado = String(args.get("recado", ""))
	give = int(args.get("give", "0"))
	if args.has("buy"):
		buy = String(args.buy).split(",", false)
	if args.has("pose"):
		for p in String(args.pose).split(","):
			pose.append(float(p))
	if args.has("timescale"):
		Engine.time_scale = float(args.timescale)
		if args.has("physics-scale"):
			Engine.physics_ticks_per_second = int(60.0 * Engine.time_scale)
			Engine.max_physics_steps_per_frame = 64
	if args.has("captures"):
		for item in String(args.captures).split(","):
			# Só o primeiro ":" separa (o caminho pode ter "E:/...").
			var parts := item.split(":", true, 1)
			if parts.size() == 2:
				_captures.append([float(parts[0]), parts[1]])
	if args.has("render-size"):
		var wh := String(args["render-size"]).split("x")
		if wh.size() == 2:
			var win := get_window()
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			win.content_scale_size = Vector2i(int(wh[0]), int(wh[1]))
			win.content_scale_factor = 1.0
	if args.has("volta"):
		measuring = true
		_wait = float(args.get("esperar", "3"))
		_rec_len = float(args.get("anotar", "20"))
		for item in String(args.get("lugares", ROUTE_CLAREIRA)).split("|", false):
			var at := String(item).split("@")
			var spot := {"name": at[0].trim_suffix("+lamber"), "lick": at[0].ends_with("+lamber"),
				"pose": PackedFloat32Array()}
			if at.size() > 1:
				for v in at[1].split(","):
					spot.pose.append(float(v))
			_route.append(spot)
	_jogar_at = float(args.get("jogar", "-1"))
	peso = int(args.get("peso", "0"))
	if args.has("partes"):
		var parts := String(args.partes).split(",")
		peso_trail = float(parts[0]) / 100.0
		peso_roam = float(parts[1]) / 100.0 if parts.size() > 1 else peso_roam
	peso_trees = int(args.get("arvores", "1000"))
	peso_models = int(args.get("modelos", "20"))
	_quit_when_done = args.has("quit")
	_quit_after = float(args.get("quit-after", "-1"))
	_stats = args.has("stats")
	print("[DevTools] args: ", args)


func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.0001)
	_time += real_dt
	_frames += 1
	# --hide=Grass+Swarm: esconde esses nós aos 4 s (para medir o que pesa no desenho).
	if args.has("hide") and _time > 4.0 and not has_meta("hid"):
		set_meta("hid", true)
		for nm in String(args.hide).split("+"):
			var nd = get_tree().root.find_child(nm, true, false)
			print("HIDE ", nm, " ", nd)
			if nd:
				nd.visible = false
	if _stats:
		_stat_timer += real_dt
		if _stat_timer >= 1.0:
			var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var draws := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var swarm := get_tree().root.find_child("Swarm", true, false)
			var alive: int = (swarm.alive_count + swarm.field.alive_total()) if swarm else 0
			print("[stats] t=%.1f fps=%d frames=%d prims=%d draws=%d eaten=%d vivas=%d proc=%.2fms fisica=%.2fms" % [
				_time, Engine.get_frames_per_second(), _frames, prims, draws, GameState.ants_eaten, alive,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
			_stat_timer = 0.0
	_measure(real_dt)
	while not _captures.is_empty() and _time >= float(_captures[0][0]):
		var c: Array = _captures.pop_front()
		_capture(String(c[1]))
		if _captures.is_empty() and _quit_when_done:
			Sfx.quit_game()
	if _quit_after > 0.0 and _time >= _quit_after:
		Sfx.quit_game()


func _capture(path: String, half := false) -> void:
	var img := get_viewport().get_texture().get_image()
	if img == null:
		push_warning("[DevTools] sem imagem para capturar")
		return
	if half:
		img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	var err := img.save_jpg(path, 0.9) if path.ends_with(".jpg") else img.save_png(path)
	print("[DevTools] captura salva: ", path, " (", err, ") ", img.get_size())


# ------------------------------------------------------------ Medição

## Quanto demorou a parte da montagem que acabou agora (com --tempos ou
## --peso). A primeira chamada só marca o começo.
func mark(label: String) -> void:
	if not (args.has("tempos") or peso > 0):
		return
	var now := Time.get_ticks_usec()
	if _mark_t > 0:
		print("[montagem] %s: %.0f ms" % [label, (now - _mark_t) / 1000.0])
	_mark_t = now


## Tempo para abrir, clique em Jogar (--jogar) e a volta de medição (--volta).
func _measure(real_dt: float) -> void:
	# Os quadros são medidos no relógio de verdade: quando a física não dá conta
	# (no máximo 8 passos por quadro), o relógio do jogo anda mais devagar e o
	# delta fica menor que o quadro de verdade.
	var now := Time.get_ticks_usec()
	var wall_dt := real_dt if _wall_us == 0 else (now - _wall_us) / 1000000.0
	_wall_us = now
	var main := get_tree().current_scene
	if main == null or main.get("state") == null:
		return
	var state: int = main.state
	if not _boot_logged and state != MAIN_LOADING:
		_boot_logged = true
		print("[tempo] mundo pronto: %d ms desde que o jogo abriu; memória %.0f MB, vídeo %.0f MB" % [
			Time.get_ticks_msec(), OS.get_static_memory_usage() / 1048576.0,
			Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	if _jogar_at >= 0.0 and state == MAIN_MENU:
		_menu_t += real_dt
		if _menu_t >= _jogar_at:
			_jogar_at = -1.0
			_jogar_t0 = Time.get_ticks_usec()
			main._on_play_pressed()
	if _jogar_t0 > 0 and state == MAIN_PLAYING:
		print("[tempo] Jogar -> andar: %.0f ms" % ((Time.get_ticks_usec() - _jogar_t0) / 1000.0))
		_jogar_t0 = 0
		_after_play = 3.0
		_after_play_worst = 0.0
	elif _after_play > 0.0:
		_after_play -= real_dt
		_after_play_worst = maxf(_after_play_worst, wall_dt * 1000.0)
		if _after_play <= 0.0:
			print("[tempo] pior quadro nos 3 s depois de Jogar: %.1f ms" % _after_play_worst)
	if not measuring or state != MAIN_PLAYING or _jogar_t0 > 0 or _jogar_at >= 0.0:
		return
	var vp := get_viewport().get_viewport_rid()
	if _route_i < 0:
		_next_spot(main, vp)
		return
	var spot: Dictionary = _route[_route_i]
	if spot.lick:
		main.player._lick_click = 0.3
	_route_t += wall_dt
	if not _route_rec:
		if _route_t >= _wait:
			_route_rec = true
			_route_t = 0.0
			_rec = {"ms": PackedFloat32Array(), "gpu": 0.0, "cpu": 0.0, "proc": 0.0, "phys": 0.0,
				"prims": 0.0, "draws": 0.0, "game": 0.0}
		return
	_rec.ms.append(wall_dt * 1000.0)
	_rec.game += real_dt
	_rec.gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	_rec.cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	_rec.proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_rec.phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	_rec.prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_rec.draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	if _route_t >= _rec_len:
		_write_spot(main, spot)
		_next_spot(main, vp)


func _next_spot(main: Node, vp: RID) -> void:
	_route_i += 1
	_route_t = 0.0
	_route_rec = false
	if _route_i >= _route.size():
		measuring = false
		print("[volta] fim")
		Sfx.quit_game()
		return
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var spot: Dictionary = _route[_route_i]
	var player = main.player
	if spot.pose.size() >= 4:
		player.place_at(Vector2(spot.pose[0], spot.pose[1]), deg_to_rad(spot.pose[2]))
		player.pitch = deg_to_rad(spot.pose[3])
	else:
		player.place_at(main.world.player_start, main.world.player_start_yaw)
	print("[volta] lugar ", spot.name)


func _write_spot(main: Node, spot: Dictionary) -> void:
	var ms: PackedFloat32Array = _rec.ms
	var n := ms.size()
	if n == 0:
		return
	var total := 0.0
	for v in ms:
		total += v
	var sorted := ms.duplicate()
	sorted.sort()
	var median: float = sorted[n / 2]
	var p99: float = sorted[mini(int(n * 0.99), n - 1)]
	var hitches := 0
	for v in ms:
		if v >= maxf(median * 3.0, 20.0):
			hitches += 1
	var swarm = main.swarm
	var alive: int = swarm.alive_count + swarm.field.alive_total()
	var size := get_viewport().get_visible_rect().size
	var row := [
		Time.get_datetime_string_from_system(false, true), String(args.get("rotulo", "")), spot.name,
		Settings.QUALITY_NAMES[Settings.graphics_quality], "%dx%d" % [size.x, size.y],
		"%.2f" % Settings.render_scale, Settings.AA_NAMES[Settings.antialiasing],
		"%.1f" % (n * 1000.0 / total), "%.1f" % (1000.0 / p99), "%.1f" % sorted[n - 1], str(hitches),
		"%.2f" % (_rec.gpu / n), "%.2f" % (_rec.cpu / n), "%.2f" % (_rec.proc / n), "%.2f" % (_rec.phys / n),
		"%d" % int(_rec.prims / n), "%d" % int(_rec.draws / n), str(alive),
		"%.0f" % (OS.get_static_memory_usage() / 1048576.0),
		"%.0f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), str(n)]
	var line := ";".join(row.map(func(v): return str(v)))
	var path := String(args.volta)
	var exists := FileAccess.file_exists(path)
	var f := FileAccess.open(path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		push_warning("[volta] não abriu " + path)
	else:
		if exists:
			f.seek_end()
		else:
			f.store_line("data;rotulo;lugar;preset;resolucao;escala_3d;antisserrilhado;fps_medio;fps_1pct;"
				+ "pior_quadro_ms;travadas;placa_ms;cpu_desenho_ms;processo_pior_ms;fisica_pior_ms;triangulos;"
				+ "chamadas;formigas_vivas;memoria_mb;video_mb;quadros")
		f.store_line(line)
		f.close()
	print("[volta] ", line)
	print("[volta] relógio do jogo: %.0f%% do de verdade" % (100.0 * _rec.game * 1000.0 / total))
	if args.has("fotos"):
		_capture("%s-%s.jpg" % [String(args.fotos), spot.name], true)

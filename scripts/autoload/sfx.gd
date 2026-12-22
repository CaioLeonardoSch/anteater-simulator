extends Node
## Toca efeitos sonoros (pool de players), ambiente do cerrado e música.
## Os arquivos .wav ficam em res://assets/audio (gerados por tools/gen_audio.py).

const AUDIO_DIR := "res://assets/audio/"
const POOL_SIZE := 14
## A partir desta duração (segundos) o som é de recompensa ou de evento (rainha,
## ninho limpo, tremor...) e nunca é cortado por outro.
const LONG_SOUND := 0.85
## O mesmo som pedido de novo antes disto (segundos) não toca: vários iguais no
## mesmo quadro só somam volume.
const SAME_SOUND_GAP := 0.05

## Sequência de lambidas certeiras: cada uma sobe o tom um pouco, até o teto
## (em semitons). Sem acertar nada por LICK_PAUSE segundos, volta ao normal.
const LICK_STEP := 0.5
const LICK_TOP := 4.0
const LICK_PAUSE := 1.6
## Lambida grande: a partir de quantas formigas entram estalinhos (poucos,
## médios, muitos) e em que volume. No máximo um toque destes a cada SNAPS_GAP segundos.
const SNAPS := {28: ["snaps_c", 0.0], 14: ["snaps_b", -2.0], 6: ["snaps_a", -5.0]}
const SNAPS_GAP := 0.5

var _streams: Dictionary = {}
## Na ordem em que tocaram: o primeiro é o mais antigo.
var _pool: Array[AudioStreamPlayer] = []
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer
var _last_play: Dictionary = {}
var _last_same: Dictionary = {}
var _last_variant: Dictionary = {}
var _quitting := false
var _lick_count := 0
var _last_lick := -100.0
var _last_snaps := -100.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX")
	_ensure_bus("Ambience")
	_ensure_bus("Music")
	_ensure_limiter()
	for i in POOL_SIZE:
		_add_player()
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Ambience"
	add_child(_ambience)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)
	Settings.apply_audio()
	get_tree().auto_accept_quit = false


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


## Segura só os picos (vários sons altos juntos); abaixo do teto nada muda.
func _ensure_limiter() -> void:
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)


func _add_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "SFX"
	add_child(p)
	_pool.append(p)
	return p


## Um tocador livre; sem livre, o mais antigo entre os de som curto. Se todos
## estiverem com sons longos (raríssimo), entra mais um.
func _pick_player() -> AudioStreamPlayer:
	var picked: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			picked = p
			break
		if picked == null and p.stream.get_length() < LONG_SOUND:
			picked = p
	if picked == null:
		return _add_player()
	_pool.erase(picked)
	_pool.append(picked)
	return picked


## Sorteia de 1 a `variants` sem repetir a última deste som.
func _pick_variant(sound: String, variants: int) -> int:
	var last := int(_last_variant.get(sound, 0))
	var v := 1
	if last == 0 or variants == 1:
		v = randi_range(1, variants)
	else:
		v = randi_range(1, variants - 1)
		if v >= last:
			v += 1
	_last_variant[sound] = v
	return v


func _get_stream(sound: String) -> AudioStream:
	if _streams.has(sound):
		return _streams[sound]
	var path := AUDIO_DIR + sound + ".wav"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path)
	elif OS.has_feature("editor"):
		push_warning("Som não encontrado: " + path)
	_streams[sound] = stream
	return stream


## Toca um som. `variants` > 1 sorteia entre nome_1..nome_N.
func play(sound: String, volume_db: float = 0.0, pitch: float = 1.0, pitch_jitter: float = 0.0,
		variants: int = 0, min_interval: float = 0.0) -> void:
	if _quitting:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if min_interval > 0.0 and now - float(_last_play.get(sound, -100.0)) < min_interval:
		return
	var key := sound
	if variants > 0:
		key = "%s_%d" % [sound, _pick_variant(sound, variants)]
	else:
		# Em outro tom é outra nota: toca junto.
		var same := "%s|%.2f" % [sound, pitch]
		if now - float(_last_same.get(same, -100.0)) < SAME_SOUND_GAP:
			return
		_last_same[same] = now
	_last_play[sound] = now
	var stream := _get_stream(key)
	if stream == null:
		return
	var p := _pick_player()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = maxf(0.05, pitch + randf_range(-pitch_jitter, pitch_jitter))
	p.play()


## A língua pegou alguma coisa (o tom sobe com a sequência).
func play_lick(volume_db: float, pitch: float = 1.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_lick_count = _lick_count + 1 if now - _last_lick < LICK_PAUSE else 0
	_last_lick = now
	# Subindo, quase sem sorteio (senão a subida some nele); no teto, varia de
	# novo, para não virar a mesma nota sem parar.
	play("slurp", volume_db, pitch * _lick_pitch(), 0.07 if _at_top() else 0.02)


## Engoliu `n` formigas: a mordida acompanha a sequência e a grande estala.
func play_swallow(n: int) -> void:
	play("munch", -3.0 + minf(n, 8) * 0.5, _lick_pitch(), 0.07 if _at_top() else 0.03, 3)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_snaps < SNAPS_GAP:
		return
	for least: int in SNAPS:
		if n >= least:
			_last_snaps = now
			# Numa sequência longa eles vão ficando mais baixos, para não cansar.
			play(SNAPS[least][0], SNAPS[least][1] - minf(_lick_count, 6), 1.0, 0.1, 2)
			return


func _at_top() -> bool:
	return _lick_count * LICK_STEP >= LICK_TOP


func _lick_pitch() -> float:
	return pow(2.0, minf(_lick_count * LICK_STEP, LICK_TOP) / 12.0)


func start_ambience() -> void:
	var s := _get_stream("amb_cerrado")
	if s == null or (_ambience.playing and _ambience.stream == s):
		return
	_make_loop(s)
	_ambience.stream = s
	_ambience.volume_db = -6.0
	_ambience.play()


func start_music() -> void:
	var s := _get_stream("music_violao")
	if s == null or (_music.playing and _music.stream == s):
		return
	_make_loop(s)
	_music.stream = s
	_music.volume_db = -9.0
	_music.play()


func _make_loop(s: AudioStream) -> void:
	var wav := s as AudioStreamWAV
	if wav == null:
		return
	if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD


func set_music_duck(amount: float) -> void:
	if _music:
		_music.volume_db = lerpf(-9.0, -20.0, clampf(amount, 0.0, 1.0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


## Fecha o jogo parando os sons antes (o mixer precisa de alguns quadros para
## soltá-los; assim o Godot não acusa recursos presos ao sair).
func quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	_release_all()
	for _i in 4:
		await get_tree().process_frame
	await get_tree().create_timer(0.08, true, false, true).timeout
	get_tree().quit()


func _release_all() -> void:
	for p in _pool:
		p.stop()
		p.stream = null
	for p in [_ambience, _music]:
		if p:
			p.stop()
			p.stream = null
	# Sons tocados fora daqui (o bater de asas da tanajura, no enxame).
	for p in get_tree().get_nodes_in_group("game_sound"):
		p.stop()
		p.stream = null
	_streams.clear()


func _exit_tree() -> void:
	_release_all()

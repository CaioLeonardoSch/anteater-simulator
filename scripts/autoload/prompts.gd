extends Node
## Nomes das teclas e botões nas dicas, conforme o último aparelho usado: teclado
## e mouse, ou controle (nomes do Xbox pela posição; num controle de PlayStation,
## os dele). Quem mostra uma dica usa key() e refaz o texto quando `changed` avisa.

## Mudou o aparelho, ou as teclas nas configurações.
signal changed

## O analógico (ou gatilho) só conta ao passar de ON, e só conta de novo depois
## de voltar abaixo de OFF: a folga dele parado não troca as dicas.
const STICK_ON := 0.45
const STICK_OFF := 0.25
## O mouse só conta depois de andar isto (pixels) sem parar por MOUSE_PAUSE
## segundos: um esbarrão ou a mesa tremendo não trocam as dicas.
const MOUSE_MOVE := 40.0
const MOUSE_PAUSE := 0.2

const XBOX := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→"}
const PLAYSTATION := {
	JOY_BUTTON_A: "X", JOY_BUTTON_B: "Círculo", JOY_BUTTON_X: "Quadrado", JOY_BUTTON_Y: "Triângulo",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options"}
const PLAYSTATION_NAMES := ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]

## O último aparelho usado foi um controle?
var pad := false
## Qual deles (é o que vibra).
var device := 0
var playstation := false
var _held := {}
var _mouse_path := 0.0
var _mouse_time := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Antes de qualquer tela: em _input, um botão já usado por um menu não chegaria.
	get_window().window_input.connect(_on_input)
	Input.joy_connection_changed.connect(_on_joy_connection)
	Settings.changed.connect(func(): changed.emit())


func _on_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		if event.pressed:
			_use(true, event.device)
	elif event is InputEventJoypadMotion:
		var id := Vector2i(event.device, event.axis)
		var force := absf(event.axis_value)
		if force > STICK_ON and not _held.has(id):
			_held[id] = true
			_use(true, event.device)
		elif force < STICK_OFF:
			_held.erase(id)
	elif event is InputEventKey or event is InputEventMouseButton:
		if event.pressed:
			_use(false)
	elif event is InputEventMouseMotion and pad:
		var now := Time.get_ticks_msec() / 1000.0
		if now - _mouse_time > MOUSE_PAUSE:
			_mouse_path = 0.0
		_mouse_time = now
		_mouse_path += event.relative.length()
		if _mouse_path > MOUSE_MOVE:
			_use(false)


func _use(is_pad: bool, id: int = 0) -> void:
	_mouse_path = 0.0
	var ps := playstation
	if is_pad:
		device = id
		var joy := Input.get_joy_name(id).to_lower()
		ps = PLAYSTATION_NAMES.any(func(n): return joy.contains(n))
	if is_pad == pad and ps == playstation:
		return
	pad = is_pad
	playstation = ps
	changed.emit()


## O controle foi desligado: as dicas voltam para o teclado.
func _on_joy_connection(which: int, connected: bool) -> void:
	for id in _held.keys():
		if id.x == which:
			_held.erase(id)
	if not connected and Input.get_connected_joypads().is_empty():
		_use(false)


## Nome curto da tecla (ou do botão) de uma ação, para as dicas na tela.
func key(action: String) -> String:
	if pad and InputMap.has_action(action):
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton:
				return button(ev.button_index)
			if ev is InputEventJoypadMotion:
				return _axis(ev.axis)
	return Settings.key_label(action)


func button(index: JoyButton) -> String:
	if playstation and PLAYSTATION.has(index):
		return PLAYSTATION[index]
	return XBOX.get(index, "Botão %d" % index)


func _axis(axis: JoyAxis) -> String:
	match axis:
		JOY_AXIS_TRIGGER_LEFT: return "L2" if playstation else "LT"
		JOY_AXIS_TRIGGER_RIGHT: return "R2" if playstation else "RT"
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "Analógico esquerdo"
	return "Analógico direito"


## `text` com cada {ação} trocada pela tecla dela ("{dig}" vira "E").
func fill(text: String) -> String:
	for action in InputMap.get_actions():
		if text.contains("{%s}" % action):
			text = text.replace("{%s}" % action, key(action))
	return text

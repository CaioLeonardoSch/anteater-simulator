extends Node
## Bloco de recados (F1), só no desenvolvimento: tira uma foto da tela, pausa e
## abre uma caixa de texto. Cada recado vira uma pasta em recados/novos/ com o
## texto e a situação (recado.md), a foto (tela.jpg) e o jogo naquele instante
## (jogo.json). O Claude lê essas pastas e corrige; veja recados/LEIA-ME.md.
## Para voltar à situação de um recado: godot --path . -- --recado=NOME
##
## Só funciona rodando pelo editor do Godot ou com "godot --path ."; no jogo
## exportado (o dos amigos e o da Steam) o F1 não faz nada.

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const NEW_DIR := "res://recados/novos"
const DONE_DIR := "res://recados/feitos"
const STATE_NAMES := ["carregando", "menu inicial", "jogando", "pausa", "Caderno", "fim"]
const PAGE_NAMES := ["Mapa", "Habilidades", "Coleção"]
const AIM_RANGE := 80.0

## A caixa está na tela: o resto do jogo ignora o teclado.
var is_open := false

var _layer: CanvasLayer
var _panel: Control
var _edit: TextEdit
var _count: Label
var _toast: Label
var _toast_tween: Tween
var _image: Image
var _situation := ""
var _game := {}
var _was_paused := false
var _old_mouse := Input.MOUSE_MODE_VISIBLE
var _old_focus: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.has_feature("editor"):
		set_process_input(false)
		return
	_build()


## Lê o jogo guardado num recado (pelo nome da pasta, em novos ou em feitos).
static func read_game(note: String) -> Dictionary:
	for dir in [NEW_DIR, DONE_DIR]:
		var path := "%s/%s/jogo.json" % [dir, note.get_file()]
		if FileAccess.file_exists(path):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
			return parsed if parsed is Dictionary else {}
	return {}


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if not is_open:
		if event.keycode == KEY_F1:
			_open()
			get_viewport().set_input_as_handled()
		return
	match event.keycode:
		KEY_ESCAPE, KEY_F1:
			_close()
		KEY_ENTER, KEY_KP_ENTER:
			# Shift+Enter pula linha.
			if event.shift_pressed or event.alt_pressed:
				return
			_send()
		_:
			return
	get_viewport().set_input_as_handled()


func _open() -> void:
	var main = get_tree().current_scene
	if main == null or not main.has_method("save_data") or main.state == main.State.LOADING:
		return
	# A foto e a situação vêm antes da caixa, para ela não sair na foto.
	_toast.visible = false
	_image = get_viewport().get_texture().get_image()
	_game = {}
	if main.state != main.State.MENU:
		_game = main.save_data()
		# O que o jogo salvo não guarda: a altura do tamanduá e a tela aberta.
		_game["note"] = {"y": main.player.global_position.y, "state": main.state,
			"screen": main.menus.current(), "page": main.tab_ui.page}
	_situation = _describe(main)
	_was_paused = get_tree().paused
	_old_mouse = Input.mouse_mode
	_old_focus = get_viewport().gui_get_focus_owner()
	is_open = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var waiting := _pending()
	_count.text = "" if waiting == 0 else ("1 recado guardado" if waiting == 1 else "%d recados guardados" % waiting)
	_edit.text = ""
	_panel.visible = true
	_edit.grab_focus()


func _close() -> void:
	is_open = false
	_panel.visible = false
	_image = null
	_game = {}
	get_tree().paused = _was_paused
	Input.mouse_mode = _old_mouse
	if is_instance_valid(_old_focus) and _old_focus.is_visible_in_tree():
		_old_focus.grab_focus()
	_old_focus = null


func _send() -> void:
	var text := _edit.text.strip_edges()
	if text.is_empty():
		_edit.grab_focus()
		return
	var err := _write(text)
	if err != OK:
		# A caixa continua aberta, para o texto não se perder.
		_show_toast("Não deu para guardar o recado (%s)" % error_string(err))
		return
	_close()
	_show_toast("Recado guardado")


## Escreve numa pasta provisória e só depois põe em novos/, para quem vigia
## nunca ler um recado pela metade.
func _write(text: String) -> Error:
	var id := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	while DirAccess.dir_exists_absolute("%s/%s" % [NEW_DIR, id]):
		id += "b"
	var tmp := "res://recados/.escrevendo-" + id
	for dir in [NEW_DIR, tmp]:
		var made := DirAccess.make_dir_recursive_absolute(dir)
		if made != OK:
			return made
	var md := "# Recado %s\n\n%s\n\n## Situação\n\n%s" % [id, text, _situation]
	if not _game.is_empty():
		md += "\n## Voltar a este ponto\n\n```bash\ngodot --path . -- --recado=%s\n```\n" % id
		var err := _store(tmp + "/jogo.json", JSON.stringify(_game, "\t"))
		if err != OK:
			return err
	if _image:
		var err := _image.save_jpg(tmp + "/tela.jpg", 0.92)
		if err != OK:
			return err
	var err := _store(tmp + "/recado.md", md)
	if err != OK:
		return err
	return DirAccess.rename_absolute(tmp, "%s/%s" % [NEW_DIR, id])


func _store(path: String, text: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(text)
	return f.get_error()


func _pending() -> int:
	return DirAccess.get_directories_at(NEW_DIR).size() if DirAccess.dir_exists_absolute(NEW_DIR) else 0


# ------------------------------------------------------------- A situação

func _describe(main) -> String:
	var l: PackedStringArray = []
	var where: String = STATE_NAMES[main.state]
	if main.state == main.State.TREE:
		where += ", aba " + PAGE_NAMES[main.tab_ui.page]
	elif main.menus.current() != "":
		where += ", tela \"%s\"" % main.menus.current()
	l.append("- Tela: " + where)
	l.append("- Versão: %s, commit %s" % [ProjectSettings.get_setting("application/config/version"), _commit()])
	l.append("- Imagem: %s, %d FPS, %s" % [get_viewport().get_visible_rect().size,
		Engine.get_frames_per_second(), RenderingServer.get_video_adapter_name()])
	if main.state == main.State.MENU:
		return "\n".join(l) + "\n"
	var p = main.player
	var pos: Vector3 = p.global_position
	l.append("- Tamanduá: x %.2f, y %.2f, z %.2f; rumo %.1f°, inclinação %.1f°; velocidade %.2f m/s" % [
		pos.x, pos.y, pos.z, rad_to_deg(p.yaw), rad_to_deg(p.pitch), p.velocity.length()])
	l.append("- Na mira: " + _aim(p))
	var nest = null
	for n in main.world.nests:
		if nest == null or n.center2.distance_to(Vector2(pos.x, pos.z)) < nest.center2.distance_to(Vector2(pos.x, pos.z)):
			nest = n
	if nest:
		l.append("- Formigueiro mais perto: %s (índice %d), a %.1f m do centro" % [
			nest.display_name, nest.index, nest.center2.distance_to(Vector2(pos.x, pos.z))])
	l.append("- Progresso: %d insetos, %d pontos sobrando, %s de jogo, combo %d, Frenesi %.1f s" % [
		GameState.ants_eaten, GameState.points_available(), GameState.format_time(GameState.elapsed),
		GameState.combo, GameState.frenzy_time])
	var skills: PackedStringArray = []
	for id in GameState.purchased:
		skills.append("%s:%d" % [id, int(GameState.purchased[id])])
	l.append("- Habilidades: " + ("nenhuma" if skills.is_empty() else ", ".join(skills)))
	return "\n".join(l) + "\n"


## O objeto com colisão no meio da tela (as formigas e o capim não têm colisão).
func _aim(p) -> String:
	var cam: Camera3D = p.camera
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * AIM_RANGE)
	q.exclude = [p.get_rid()]
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return "nada a até %d m" % AIM_RANGE
	var at: Vector3 = hit.position
	return "%s, a %.1f m (x %.2f, y %.2f, z %.2f)" % [
		get_tree().current_scene.get_path_to(hit.collider), from.distance_to(at), at.x, at.y, at.z]


func _commit() -> String:
	var out := []
	var code := OS.execute("git", ["-C", ProjectSettings.globalize_path("res://"), "rev-parse", "--short", "HEAD"], out)
	return String(out[0]).strip_edges() if code == 0 and not out.is_empty() else "desconhecido"


# ---------------------------------------------------------------- A caixa

func _build() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	_panel = Control.new()
	_panel.theme = UiTheme.get_theme()
	_panel.visible = false
	_layer.add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.018, 0.45)
	_panel.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	center.add_child(box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	box.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	margin.add_child(v)
	v.add_child(UiTheme.display_label("Recado para o Claude", 28))
	_edit = TextEdit.new()
	_edit.custom_minimum_size = Vector2(720, 170)
	_edit.placeholder_text = "O que está errado aqui?"
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.add_theme_font_size_override("font_size", 22)
	v.add_child(_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	_count = UiTheme.label("", 18, UiTheme.MUTED)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_count)
	var cancel := UiTheme.button("Cancelar (Esc)", 190)
	cancel.pressed.connect(_close)
	row.add_child(cancel)
	var send := UiTheme.button("Guardar (Enter)", 190)
	send.pressed.connect(_send)
	row.add_child(send)
	_toast = UiTheme.label("", 22, UiTheme.PALE, true)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.add_theme_color_override("font_outline_color", UiTheme.DARK_SOLID)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_layer.add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 90


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.visible = true
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_callback(_toast.hide)

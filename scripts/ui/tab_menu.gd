extends Control
## O Caderno (Tab): três abas, o mapa (abre primeiro), a árvore de habilidades
## e a coleção de formigas fantasiadas. Q e E (ou os botões de ombro do
## controle) trocam de aba; M, H e C abrem direto cada uma. As estatísticas
## ficam na pausa (Esc).

signal closed

const UiTheme := preload("res://scripts/ui/ui_theme.gd")
const MapView := preload("res://scripts/ui/map_view.gd")
const SkillTree := preload("res://scripts/ui/skill_tree.gd")
const CollectionView := preload("res://scripts/ui/collection_view.gd")

const MAP := 0
const SKILLS := 1
const COLLECTION := 2
const NAMES := ["Mapa", "Habilidades", "Coleção"]

var map_view: MapView
var tree: SkillTree
var collection: CollectionView
var page := MAP
var _tabs: Array[Button] = []
var _key_prev: Label
var _key_next: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.get_theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	map_view = MapView.new()
	add_child(map_view)
	map_view.closed.connect(func(): closed.emit())
	tree = SkillTree.new()
	add_child(tree)
	tree.closed.connect(func(): closed.emit())
	collection = CollectionView.new()
	collection.visible = false
	add_child(collection)
	collection.closed.connect(func(): closed.emit())
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 14)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -440
	bar.offset_right = 440
	bar.offset_top = 18
	bar.offset_bottom = 70
	add_child(bar)
	_key_prev = _key_chip(bar)
	for i in NAMES.size():
		var b := Button.new()
		b.text = NAMES[i]
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(196, 48)
		b.pressed.connect(show_page.bind(i))
		bar.add_child(b)
		_tabs.append(b)
	_key_next = _key_chip(bar)
	Prompts.changed.connect(_refresh_keys)
	_refresh_keys()


func setup(player, world, colony, exploration) -> void:
	map_view.setup(player, world, colony, exploration)


## As teclas de trocar de aba (Q e E são fixas; veja _input).
func _refresh_keys() -> void:
	_key_prev.text = Prompts.button(JOY_BUTTON_LEFT_SHOULDER) if Prompts.pad else "Q"
	_key_next.text = Prompts.button(JOY_BUTTON_RIGHT_SHOULDER) if Prompts.pad else "E"


func _key_chip(bar: Control) -> Label:
	var chip := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.02, 0.018, 0.9)
	box.border_color = Color(UiTheme.GOLD, 0.6)
	box.set_border_width_all(1)
	box.content_margin_left = 7
	box.content_margin_right = 7
	box.content_margin_bottom = 1
	chip.add_theme_stylebox_override("panel", box)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UiTheme.display_label("", 15, Color(UiTheme.GOLD, 0.85))
	l.add_theme_font_override("font", UiTheme.display_bold_font())
	chip.add_child(l)
	bar.add_child(chip)
	return l


## `focus_skill`: abre a aba de habilidades já mostrando essa.
func open(which: int = MAP, focus_skill: String = "") -> void:
	visible = true
	show_page(which)
	if which == SKILLS and not focus_skill.is_empty():
		tree.show_skill(focus_skill)


func show_page(which: int) -> void:
	if visible and which != page:
		Sfx.play("ui_hover", -10.0)
	page = which
	tree.visible = false
	map_view.visible = false
	collection.visible = false
	if which == MAP:
		map_view.open()
	elif which == SKILLS:
		tree.open()
	else:
		collection.open()
	for k in _tabs.size():
		_tabs[k].set_pressed_no_signal(k == which)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var to := -1
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_Q:
			to = maxi(page - 1, 0)
		elif event.keycode == KEY_E:
			to = mini(page + 1, NAMES.size() - 1)
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_LEFT_SHOULDER:
			to = maxi(page - 1, 0)
		elif event.button_index == JOY_BUTTON_RIGHT_SHOULDER:
			to = mini(page + 1, NAMES.size() - 1)
	if to >= 0:
		if to != page:
			show_page(to)
		get_viewport().set_input_as_handled()

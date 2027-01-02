extends Control
# Unang screen: 3 character slot. Isang save file bawat slot.

const HudStyle := preload("res://scripts/hud_style.gd")
const HeroSelect := preload("res://scripts/hero_select.gd")
const Loading := preload("res://scripts/loading.gd")
const Models := preload("res://scripts/models.gd")
const ItemData := preload("res://scripts/item_data.gd")
const Pedestal := preload("res://scripts/pedestal.gd")

const BACKGROUND_PATH := "res://assets/ui/character_select_bg.png"  # plain na kulay kung wala pa
const BOARD := Vector2(1280, 720)  # sukat ng layout, laging nakagitna
const CARD := Vector2(376, 440)
const PANEL_COLOR := Color("2b3045")
const CARD_COLOR := Color("222639")
const PLAY_COLOR := Color("1f7a3d")  # green ang pangunahing button

var board := Control.new()


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1c1f2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if ResourceLoader.exists(BACKGROUND_PATH):
		_add_background()

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -BOARD.x / 2
	board.offset_right = BOARD.x / 2
	board.offset_top = -BOARD.y / 2
	board.offset_bottom = BOARD.y / 2

	_label(board, "Choose Your Character", 42, Rect2(0, 24, BOARD.x, 60))
	for i in HeroSelect.SLOTS:
		_slot(i)
	_account_bar()


# Pinupuno ang screen nang hindi nababanat, at bahagyang pinadilim para mabasa ang text.
func _add_background() -> void:
	var picture := TextureRect.new()
	picture.texture = load(BACKGROUND_PATH)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.modulate = Color(0.6, 0.6, 0.65)
	add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


# Guest ang default. Wala pang Google sign-in: kailangan muna ng plugin at Play Console.
func _account_bar() -> void:
	var status := _label(board, "Guest: saved on this phone only.", 24, Rect2(58, 656, 760, 40), HORIZONTAL_ALIGNMENT_LEFT)
	var link := _button(board, "Link to Google", Rect2(942, 644, 280, 60), PANEL_COLOR)
	link.pressed.connect(func(): status.text = "Google linking is not available yet. You are a guest for now.")


func _slot(i: int) -> void:
	var at := Vector2(58 + i * (CARD.x + 18), 104)
	var save := ConfigFile.new()
	var taken := save.load(HeroSelect.save_path(i)) == OK and save.has_section_key("player", "name")
	var card := _button(board, "", Rect2(at, CARD), CARD_COLOR)

	if taken:
		var id: String = save.get_value("player", "hero", "squire")
		var look: Dictionary = save.get_value("player", "look", {})
		look.equip = save.get_value(id, "equip", ItemData.STARTING[id])
		var tint: Color = HeroData.HEROES[id].color
		_paint(card, CARD_COLOR, tint)
		_dress_up(card, id, look)
		_label(card, str(save.get_value("player", "name")), 34, Rect2(0, 312, CARD.x, 46))
		var job := _label(card, "%s  Lv %d" % [HeroData.HEROES[id].name, save.get_value(id, "level", 1)], 24, Rect2(0, 360, CARD.x, 32))
		job.add_theme_color_override("font_color", tint.lightened(0.25))
		_label(card, "Female" if look.get("female") else "Male", 19, Rect2(0, 396, CARD.x, 28))
	else:
		_label(card, "+", 110, Rect2(0, 110, CARD.x, 140))
		_label(card, "Empty slot", 26, Rect2(0, 270, CARD.x, 36))

	var open := func():
		HeroSelect.slot = i
		if taken:
			Loading.go(get_tree(), "res://scenes/battle.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/hero_select.tscn")
	card.pressed.connect(open)
	_button(board, "Play" if taken else "New Character", Rect2(at.x, 556, CARD.x, 68), PLAY_COLOR).pressed.connect(open)

	if not taken:
		return
	var erase := _button(board, "Delete", Rect2(at.x + CARD.x - 128, at.y + 12, 116, 48), PANEL_COLOR)
	erase.add_theme_font_size_override("font_size", 20)
	# Dalawang pindot bago mabura, para hindi aksidente.
	erase.pressed.connect(func():
		if erase.text == "Delete":
			erase.text = "Sure?"
			_paint(erase, Color("a13a3a"))
			return
		DirAccess.remove_absolute(HeroSelect.save_path(i))
		get_tree().reload_current_scene())


func _label(parent: Control, text: String, font_size: int, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, rect: Rect2, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 28)
	_paint(button, color)
	parent.add_child(button)
	return button


func _paint(button: Button, color: Color, border := Color.TRANSPARENT) -> void:
	if color != CARD_COLOR:  # ang card ng slot ay nananatiling patag
		HudStyle.paint(button, color, border)
		return
	var states := {"normal": color, "hover": color.lightened(0.08), "pressed": color.darkened(0.15)}
	for state in states:
		var style := StyleBoxFlat.new()
		style.bg_color = states[state]
		style.set_corner_radius_all(14)
		style.border_color = border
		style.set_border_width_all(3 if border.a > 0 else 0)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


# Ang mismong character (kasarian, buhok, at suot na weapon) sa loob ng card.
func _dress_up(card: Button, id: String, look: Dictionary) -> void:
	var view := SubViewportContainer.new()
	view.position = Vector2(8, 8)
	view.size = Vector2(CARD.x - 16, 300)
	view.stretch = true
	view.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(view)
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 35
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.3, 3.1), Vector3(0, 0.95, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	stage.add_child(Models.make(id, look))
	Pedestal.add(card, stage, camera, id)

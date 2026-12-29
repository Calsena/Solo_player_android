extends Control

const SLOTS := 3
const Models := preload("res://scripts/models.gd")
const BOARD := Vector2(1280, 720)  # sukat ng layout, laging nakagitna
const CONFIRM_COLOR := Color("1f7a3d")  # green ang pangunahing button
const PANEL_COLOR := Color("2b3045")
const PEDESTAL_PATH := "res://assets/props/pedestal.glb"  # basic shape kung wala pa
const PEDESTAL_WIDTH := 1.25
const PEDESTAL_HEIGHT := 0.4  # pinakamataas, para hindi maputol sa baba

static var slot := 0  # slot na nilalaro ngayon


# Slot 1 ang dating save.cfg, kaya hindi mawawala ang lumang character.
static func save_path(i := slot) -> String:
	return "user://save.cfg" if i == 0 else "user://save%d.cfg" % (i + 1)

var selected := ""
var weapons := {}  # id -> umiikot na weapon
var tabs := {}  # id -> button sa baba
var bars := {}  # stat -> [bar, numero]
var board := Control.new()
var stand: MeshInstance3D
var name_label: Label
var role_label: Label
var info: Label
var confirm: Button


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1c1f2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -BOARD.x / 2
	board.offset_right = BOARD.x / 2
	board.offset_top = -BOARD.y / 2
	board.offset_bottom = BOARD.y / 2

	_label("Choose Your Hero", 42, Rect2(0, 24, BOARD.x, 60))
	_build_display()
	_build_details()
	_build_tabs()

	confirm = _button("Select", Rect2(500, 636, 280, 76), CONFIRM_COLOR)
	confirm.pressed.connect(_confirm)

	var back := Button.new()
	back.text = "Back"
	back.position = Vector2(24, 24)
	back.size = Vector2(180, 72)
	back.add_theme_font_size_override("font_size", 30)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	add_child(back)

	_select(HeroData.HEROES.keys()[0])
	_load()


# Isang weapon sa gitna; umiikot ang napiling class.
func _build_display() -> void:
	var view := SubViewportContainer.new()
	view.position = Vector2(380, 100)
	view.size = Vector2(520, 460)
	view.stretch = true
	view.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(view)
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.15
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.7, 6.0), Vector3(0, 0.5, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	var shelf := Node3D.new()
	stage.add_child(shelf)
	if ResourceLoader.exists(PEDESTAL_PATH):
		_add_pedestal(shelf)
	else:
		stand = Models.part(shelf, Models.tube(0.62, 0.7, 0.2), PANEL_COLOR, Vector3(0, -0.1, 0))
	for id in HeroData.HEROES:
		var weapon := Models.display(id)
		weapon.position = Vector3(0, 0.85, 0)
		weapon.visible = false
		stage.add_child(weapon)
		weapons[id] = weapon

	_button("<", Rect2(330, 290, 70, 90), PANEL_COLOR).pressed.connect(_step.bind(-1))
	_button(">", Rect2(880, 290, 70, 90), PANEL_COLOR).pressed.connect(_step.bind(1))


# Sinusukat ang model sa lapad, at ang ibabaw nito ay nasa ilalim ng weapon.
func _add_pedestal(parent: Node3D) -> void:
	var mesh: Node3D = load(PEDESTAL_PATH).instantiate()
	var area := Models.bounds(mesh, mesh.transform)
	var size := PEDESTAL_WIDTH / maxf(maxf(area.size.x, area.size.z), 0.001)
	var fit := Vector3(size, minf(size, PEDESTAL_HEIGHT / maxf(area.size.y, 0.001)), size)
	var top := Vector3(area.get_center().x, area.end.y, area.get_center().z)
	var holder := Node3D.new()
	holder.scale = fit
	holder.position = -top * fit  # ang ibabaw ay nasa y = 0
	holder.add_child(mesh)
	parent.add_child(holder)


# Kaliwa: pangalan at paglalarawan. Kanan: stat bars.
func _build_details() -> void:
	name_label = _label("", 40, Rect2(40, 180, 280, 56), HORIZONTAL_ALIGNMENT_LEFT)
	role_label = _label("", 22, Rect2(40, 240, 280, 32), HORIZONTAL_ALIGNMENT_LEFT)
	info = _label("", 20, Rect2(40, 290, 270, 150), HORIZONTAL_ALIGNMENT_LEFT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var i := 0
	for stat in HeroData.HEROES.values()[0].stats:
		var y := 180 + i * 40
		_label(stat, 20, Rect2(980, y, 60, 30), HORIZONTAL_ALIGNMENT_LEFT)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 10
		bar.position = Vector2(1050, y + 8)
		bar.size = Vector2(150, 14)
		bar.add_theme_stylebox_override("background", _box(PANEL_COLOR))
		board.add_child(bar)
		bars[stat] = [bar, _label("", 20, Rect2(1215, y, 40, 30), HORIZONTAL_ALIGNMENT_LEFT)]
		i += 1


func _build_tabs() -> void:
	var i := 0
	for id in HeroData.HEROES:
		var hero: Dictionary = HeroData.HEROES[id]
		var tab := _button(hero.name, Rect2(58 + i * 168, 566, 156, 54), PANEL_COLOR)
		tab.add_theme_font_size_override("font_size", 21)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			tab.add_theme_color_override(state, hero.color.lightened(0.25))
		tab.pressed.connect(_select.bind(id))
		tabs[id] = tab
		i += 1


func _step(by: int) -> void:
	var ids := HeroData.HEROES.keys()
	_select(ids[posmod(ids.find(selected) + by, ids.size())])


func _box(color: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.border_color = border
	style.set_border_width_all(3 if border.a > 0 else 0)
	return style


func _button(text: String, rect: Rect2, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.add_theme_font_size_override("font_size", 30)
	_paint(button, color)
	board.add_child(button)
	return button


func _paint(button: Button, color: Color, border := Color.TRANSPARENT) -> void:
	button.add_theme_stylebox_override("normal", _box(color, border))
	button.add_theme_stylebox_override("hover", _box(color.lightened(0.1), border))
	button.add_theme_stylebox_override("pressed", _box(color.darkened(0.15), border))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _process(delta: float) -> void:
	for id in weapons:
		weapons[id].rotation.y += delta * (1.8 if id == selected else 0.5)


func _label(text: String, font_size: int, rect: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := Label.new()
	label.text = text
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = align
	label.add_theme_font_size_override("font_size", font_size)
	board.add_child(label)
	return label


func _select(id: String) -> void:
	selected = id
	var hero: Dictionary = HeroData.HEROES[id]
	for other in weapons:
		weapons[other].visible = other == id
		_paint(tabs[other], PANEL_COLOR, hero.color if other == id else Color.TRANSPARENT)
	if stand:  # kulay ng class; ang Meshy model ay may sariling texture
		stand.mesh.material.albedo_color = hero.color.darkened(0.35)
	name_label.text = hero.name
	name_label.add_theme_color_override("font_color", hero.color.lightened(0.25))
	role_label.text = hero.role
	info.text = hero.desc
	for stat in bars:
		bars[stat][0].value = hero.stats[stat]
		bars[stat][0].add_theme_stylebox_override("fill", _box(hero.color))
		bars[stat][1].text = str(hero.stats[stat])


func _confirm() -> void:
	var save := ConfigFile.new()
	save.load(save_path())  # para hindi mabura ang pangalan
	save.set_value("player", "hero", selected)
	if save.save(save_path()) == OK:
		get_tree().change_scene_to_file("res://scenes/name_entry.tscn")
	else:
		info.text = "Not saved. Please try again."


func _load() -> void:
	var save := ConfigFile.new()
	if save.load(save_path()) != OK:
		return
	var id: String = save.get_value("player", "hero", "")
	if HeroData.HEROES.has(id):
		_select(id)

extends Control

const Models := preload("res://scripts/models.gd")
const HeroSelect := preload("res://scripts/hero_select.gd")

var save := ConfigFile.new()
var input: LineEdit
var info: Label
var id := ""
var look := {"female": false, "style": 0, "color": 1}
var stage: SubViewport
var model: Node3D


func _ready() -> void:
	save.load(HeroSelect.save_path())
	id = save.get_value("player", "hero", "squire")
	var hero: Dictionary = HeroData.HEROES[id]
	look.merge(save.get_value("player", "look", {}), true)

	var bg := ColorRect.new()
	bg.color = Color("1c1f2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	_build_preview()

	# Kanang side at nasa taas para hindi matakpan ng keyboard ng phone.
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	box.offset_left = -640
	box.offset_right = -40
	box.offset_top = 24

	var title := Label.new()
	title.text = "Create your %s" % hero.name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	box.add_child(title)

	input = LineEdit.new()
	input.placeholder_text = "%s name" % hero.name
	input.text = save.get_value("player", "name", "")
	input.max_length = 12
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.custom_minimum_size = Vector2(480, 72)
	input.size_flags_horizontal = SIZE_SHRINK_CENTER
	input.add_theme_font_size_override("font_size", 36)
	input.text_submitted.connect(func(_text: String): _confirm())
	box.add_child(input)

	info = Label.new()
	info.text = "3 to 12 characters"
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 24)
	box.add_child(info)

	var genders := _row(box)
	_button(genders, "Male", _set_look.bind("female", false))
	_button(genders, "Female", _set_look.bind("female", true))

	var styles := _row(box)
	for i in Models.HAIR_STYLES.size():
		_button(styles, Models.HAIR_STYLES[i], _set_look.bind("style", i)).custom_minimum_size.x = 180

	var colors := _row(box)
	for i in Models.HAIR_COLORS.size():
		var swatch := _button(colors, "", _set_look.bind("color", i))
		swatch.custom_minimum_size = Vector2(72, 72)
		var flat := StyleBoxFlat.new()
		flat.bg_color = Color(Models.HAIR_COLORS[i])
		flat.set_corner_radius_all(36)
		for state in ["normal", "hover", "pressed"]:
			swatch.add_theme_stylebox_override(state, flat)

	var row := _row(box)
	_button(row, "Back", func(): get_tree().change_scene_to_file("res://scenes/hero_select.tscn"))
	var create := _button(row, "Create", _confirm)
	var green := StyleBoxFlat.new()
	green.bg_color = Color("1f7a3d")
	green.set_corner_radius_all(10)
	for state in ["normal", "hover", "pressed"]:
		create.add_theme_stylebox_override(state, green)


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	return row


func _build_preview() -> void:
	var view := SubViewportContainer.new()
	view.stretch = true
	view.position = Vector2(40, 40)
	view.size = Vector2(520, 640)
	add_child(view)
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 40
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.8, 4.4), Vector3(0, 0.95, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	var floor_holder := Node3D.new()
	stage.add_child(floor_holder)
	Models.part(floor_holder, Models.tube(0.8, 0.9, 0.1), Color("3a4058"), Vector3(0, -0.06, 0))
	_set_look("female", look.female)


func _set_look(key: String, value: Variant) -> void:
	look[key] = value
	var angle := model.rotation.y if model else 0.0
	if model:
		model.queue_free()
	model = Models.make(id, look)
	model.rotation.y = angle
	stage.add_child(model)


func _process(delta: float) -> void:
	model.rotation.y += delta * 0.6


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(228, 72)
	button.add_theme_font_size_override("font_size", 32)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _confirm() -> void:
	var hero_name := input.text.strip_edges()
	if hero_name.length() < 3:
		info.text = "Too short. Use at least 3 characters."
		return
	save.set_value("player", "name", hero_name)
	save.set_value("player", "look", look)
	if save.save(HeroSelect.save_path()) == OK:
		get_tree().change_scene_to_file("res://scenes/battle.tscn")
	else:
		info.text = "Not saved. Please try again."

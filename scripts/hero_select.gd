extends Control

const SLOTS := 3
const Models := preload("res://scripts/models.gd")
const SPACING := 1.5  # layo ng bawat weapon sa display

static var slot := 0  # slot na nilalaro ngayon


# Slot 1 ang dating save.cfg, kaya hindi mawawala ang lumang character.
static func save_path(i := slot) -> String:
	return "user://save.cfg" if i == 0 else "user://save%d.cfg" % (i + 1)

var selected := ""
var weapons := {}  # id -> umiikot na weapon
var stands := {}  # id -> patungan
var view: SubViewportContainer
var camera: Camera3D
var info: Label
var confirm: Button


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1c1f2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 48)

	root.add_child(_label("Pumili ng Hero", 48))

	_build_display(root)

	info = _label("I-tap ang weapon para makita ang stats.", 28)
	info.custom_minimum_size.y = 80
	root.add_child(info)

	confirm = Button.new()
	confirm.text = "Piliin"
	confirm.disabled = true
	confirm.custom_minimum_size = Vector2(360, 96)
	confirm.size_flags_horizontal = SIZE_SHRINK_CENTER
	confirm.add_theme_font_size_override("font_size", 36)
	confirm.pressed.connect(_confirm)
	root.add_child(confirm)

	var back := Button.new()
	back.text = "Bumalik"
	back.position = Vector2(24, 24)
	back.size = Vector2(180, 72)
	back.add_theme_font_size_override("font_size", 30)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	add_child(back)

	_load()


# Naka-display sa 3D ang mga weapon; i-tap para pumili.
func _build_display(parent: Control) -> void:
	view = SubViewportContainer.new()
	view.stretch = true
	view.size_flags_vertical = SIZE_EXPAND_FILL
	view.gui_input.connect(_on_display_input)
	parent.add_child(view)
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 2.0, 6.0), Vector3(0, 0.6, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	# Lumiliit ang tingin kapag makitid ang screen para kasya lahat.
	var shelf := Node3D.new()
	stage.add_child(shelf)
	var width := HeroData.HEROES.size() * SPACING + 0.2
	view.resized.connect(func(): camera.size = maxf(2.8, width * view.size.y / maxf(view.size.x, 1.0)))

	var i := 0
	for id in HeroData.HEROES:
		var hero: Dictionary = HeroData.HEROES[id]
		var x := (i - (HeroData.HEROES.size() - 1) / 2.0) * SPACING
		stands[id] = Models.part(shelf, Models.tube(0.5, 0.6, 0.15), Color("3a4058"), Vector3(x, 0, 0))
		var weapon := Models.display(id)
		weapon.position = Vector3(x, 0.85, 0)
		stage.add_child(weapon)
		weapons[id] = weapon
		var tag := Label3D.new()
		tag.text = "%s\n%s" % [hero.name, hero.role]
		tag.modulate = hero.color
		tag.font_size = 40
		tag.pixel_size = 0.005
		tag.position = Vector3(x, -0.4, 0.4)
		stage.add_child(tag)
		i += 1


# Ang pinakamalapit na column sa pinindot ang pipiliin.
func _on_display_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var half := absf(camera.unproject_position(Vector3(SPACING, 0, 0)).x - camera.unproject_position(Vector3.ZERO).x) / 2
	for id in stands:
		if absf(event.position.x - camera.unproject_position(stands[id].position).x) <= half:
			_select(id)


func _process(delta: float) -> void:
	for id in weapons:
		weapons[id].rotation.y += delta * (1.8 if id == selected else 0.5)


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _select(id: String) -> void:
	selected = id
	for other in stands:
		stands[other].mesh.material.albedo_color = HeroData.HEROES[other].color if other == id else Color("3a4058")
		weapons[other].scale = Vector3.ONE * (1.2 if other == id else 1.0)
	var hero: Dictionary = HeroData.HEROES[id]
	var parts := []
	for stat in hero.stats:
		parts.append("%s %d" % [stat, hero.stats[stat]])
	info.text = "%s\n%s" % [hero.desc, "   ".join(parts)]
	confirm.disabled = false


func _confirm() -> void:
	var save := ConfigFile.new()
	save.load(save_path())  # para hindi mabura ang pangalan
	save.set_value("player", "hero", selected)
	if save.save(save_path()) == OK:
		get_tree().change_scene_to_file("res://scenes/name_entry.tscn")
	else:
		info.text = "Hindi na-save. Subukan ulit."


func _load() -> void:
	var save := ConfigFile.new()
	if save.load(save_path()) != OK:
		return
	var id: String = save.get_value("player", "hero", "")
	if HeroData.HEROES.has(id):
		_select(id)

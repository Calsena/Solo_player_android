extends Control
# Unang screen: 3 character slot. Isang save file bawat slot.

const HeroSelect := preload("res://scripts/hero_select.gd")
const Models := preload("res://scripts/models.gd")
const ItemData := preload("res://scripts/item_data.gd")


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1c1f2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 48)

	var title := Label.new()
	title.text = "Pumili ng Character"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	root.add_child(row)

	for i in HeroSelect.SLOTS:
		_slot(row, i)

	_account_bar(root)


# Guest ang default. Wala pang Google sign-in: kailangan muna ng plugin at Play Console.
func _account_bar(parent: Control) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 24)
	parent.add_child(bar)

	var status := Label.new()
	status.text = "Guest: sa phone na ito lang naka-save."
	status.size_flags_horizontal = SIZE_EXPAND_FILL
	status.add_theme_font_size_override("font_size", 26)
	bar.add_child(status)

	var link := Button.new()
	link.text = "I-link sa Google"
	link.custom_minimum_size = Vector2(320, 72)
	link.add_theme_font_size_override("font_size", 30)
	link.pressed.connect(func(): status.text = "Hindi pa available ang Google link. Guest ka muna.")
	bar.add_child(link)


func _slot(row: Control, i: int) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	row.add_child(column)

	var card := Button.new()
	card.size_flags_vertical = SIZE_EXPAND_FILL
	card.add_theme_font_size_override("font_size", 32)
	column.add_child(card)

	var erase := Button.new()
	erase.text = "Burahin"
	erase.custom_minimum_size.y = 72
	erase.add_theme_font_size_override("font_size", 28)
	column.add_child(erase)

	var save := ConfigFile.new()
	var taken := save.load(HeroSelect.save_path(i)) == OK and save.has_section_key("player", "name")
	if taken:
		var id: String = save.get_value("player", "hero", "squire")
		var look: Dictionary = save.get_value("player", "look", {})
		look.equip = save.get_value(id, "equip", ItemData.STARTING[id])
		_dress_up(card, id, look, "%s\n%s  Lv %d\n%s" % [save.get_value("player", "name"), HeroData.HEROES[id].name,
			save.get_value(id, "level", 1), "Babae" if look.get("female") else "Lalaki"])
	else:
		card.text = "+\nBagong Character"
		erase.disabled = true
		erase.modulate.a = 0.0

	card.pressed.connect(func():
		HeroSelect.slot = i
		get_tree().change_scene_to_file("res://scenes/battle.tscn" if taken else "res://scenes/hero_select.tscn"))
	# Dalawang pindot bago mabura, para hindi aksidente.
	erase.pressed.connect(func():
		if erase.text == "Burahin":
			erase.text = "Sigurado? Pindutin ulit"
			return
		DirAccess.remove_absolute(HeroSelect.save_path(i))
		get_tree().reload_current_scene())


# Ang mismong character (kasarian, buhok, at suot na weapon) sa loob ng card.
func _dress_up(card: Button, id: String, look: Dictionary, text: String) -> void:
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	var view := SubViewportContainer.new()
	view.stretch = true
	view.mouse_filter = MOUSE_FILTER_IGNORE
	view.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(view)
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
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	box.add_child(label)

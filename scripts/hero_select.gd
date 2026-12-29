extends Control

const SLOTS := 3

static var slot := 0  # slot na nilalaro ngayon


# Slot 1 ang dating save.cfg, kaya hindi mawawala ang lumang character.
static func save_path(i := slot) -> String:
	return "user://save.cfg" if i == 0 else "user://save%d.cfg" % (i + 1)

var selected := ""
var cards := {}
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

	var row := GridContainer.new()
	row.columns = 4
	row.size_flags_vertical = SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 24)
	row.add_theme_constant_override("v_separation", 12)
	root.add_child(row)

	var group := ButtonGroup.new()
	for id in HeroData.HEROES:
		var hero: Dictionary = HeroData.HEROES[id]
		var card := Button.new()
		card.text = "%s\n%s" % [hero.name, hero.role]
		card.icon = hero.sprite
		card.add_theme_constant_override("icon_max_width", 72)
		card.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		card.toggle_mode = true
		card.button_group = group
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		card.size_flags_vertical = SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size", 26)
		card.add_theme_color_override("font_color", hero.color)
		card.pressed.connect(_select.bind(id))
		row.add_child(card)
		cards[id] = card

	info = _label("I-tap ang hero para makita ang stats.", 28)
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


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label


func _select(id: String) -> void:
	selected = id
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
	if cards.has(id):
		cards[id].button_pressed = true
		_select(id)

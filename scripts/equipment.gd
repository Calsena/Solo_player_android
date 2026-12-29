extends ColorRect
# Screen ng gamit. Pindot sa slot = hubarin; pindot sa bag = isuot.

const ItemData := preload("res://scripts/item_data.gd")

var battle: Node
var grid := GridContainer.new()
var bag_row := HBoxContainer.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color(0.11, 0.12, 0.17, 0.97)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	add_child(root)
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)

	var top := HBoxContainer.new()
	root.add_child(top)
	var title := Label.new()
	title.text = "%s's Items" % battle.hero_name
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 32)
	top.add_child(title)
	var close := _button(top, "Close", 180)
	close.pressed.connect(func():
		get_tree().paused = false
		queue_free())

	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	root.add_child(grid)
	bag_row.add_theme_constant_override("separation", 8)
	root.add_child(bag_row)
	_fill()


func _button(parent: Control, text: String, width: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, 72)
	button.add_theme_font_size_override("font_size", 22)
	parent.add_child(button)
	return button


func _fill() -> void:
	for node in grid.get_children() + bag_row.get_children():
		node.get_parent().remove_child(node)
		node.queue_free()
	for slot in ItemData.SLOTS:
		var item: String = battle.equip.get(slot[0], "")
		var button := _button(grid, "%s\n%s" % [slot[1], ItemData.label(item) if item else "-"], 196)
		button.custom_minimum_size.y = 64  # 7 hanay na, para kumasya
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.disabled = item.is_empty()
		button.pressed.connect(_unequip.bind(slot[0]))
	var label := Label.new()
	label.text = "Bag:" if battle.bag else "Bag: empty"
	label.add_theme_font_size_override("font_size", 24)
	bag_row.add_child(label)
	for entry in battle.bag:
		_button(bag_row, ItemData.label(entry.name), 180).pressed.connect(_wear.bind(entry))


func _unequip(slot: String) -> void:
	battle.bag.append({"slot": slot, "name": battle.equip[slot]})
	battle.equip.erase(slot)
	_changed()


func _wear(entry: Dictionary) -> void:
	battle.bag.erase(entry)
	battle.equip[entry.slot] = entry.name
	_changed()


func _changed() -> void:
	battle.refresh_gear()
	_fill()

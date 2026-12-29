extends ColorRect
# Screen ng gamit: character sa gitna, slot sa magkabilang gilid, bag sa baba.
# Pindot sa slot = hubarin; pindot sa gear sa bag = isuot.

const ItemData := preload("res://scripts/item_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")
const Loot := preload("res://scripts/loot.gd")

const BOARD := Vector2(1280, 720)
const SLOT_COLOR := Color("2b3045")
const WORN_COLOR := Color("7a5a2a")
# tab -> [slot sa kaliwa, slot sa kanan]
const TABS := {
	"Gear": [["crown", "helmet", "facemask", "weapon_r", "gloves", "leggings"], ["cape", "breastplate", "weapon_l", "belt", "shorts", "shoes"]],
	"Rings": [["ring_r1", "ring_r2", "ring_r3", "ring_r4", "ring_r5"], ["ring_l1", "ring_l2", "ring_l3", "ring_l4", "ring_l5"]],
	"Earrings": [["earring_r1", "earring_r2", "earring_r3"], ["earring_l1", "earring_l2", "earring_l3"]],
	"Tattoo": [["tattoo_head", "tattoo_r"], ["tattoo_l"]],
	"Elemental": [["elemental_1", "elemental_2"], ["elemental_3", "elemental_4"]],
	"Others": [["guardian", "wing", "pet"], ["aura", "title", "music"]],
}

var battle: Node
var tab := "Gear"
var open_bag := ""  # uri ng bag na nakabukas ang window; "" = sarado
var board := Control.new()
var content := Control.new()  # binubuo ulit kapag may nagbago
var portrait := HudPortrait.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color(0.11, 0.12, 0.17, 0.97)
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -BOARD.x / 2
	board.offset_right = BOARD.x / 2
	board.offset_top = -BOARD.y / 2
	board.offset_bottom = BOARD.y / 2

	var title := Label.new()
	title.text = "%s's Items" % battle.hero_name
	title.position = Vector2(32, 18)
	title.add_theme_font_size_override("font_size", 32)
	board.add_child(title)
	_button(board, "X", Rect2(1180, 14, 72, 56), Color("a8473f")).pressed.connect(func():
		get_tree().paused = false
		queue_free())

	portrait.position = Vector2(440, 76)
	portrait.size = Vector2(400, 440)
	board.add_child(portrait)
	portrait.show_hero(battle.id, battle._look())
	board.add_child(content)
	_fill()


func _button(parent: Control, text: String, rect: Rect2, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.clip_text = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	HudStyle.paint(button, tint)
	button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	parent.add_child(button)
	return button


func _fill() -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()

	var names := {}
	for slot in ItemData.SLOTS:
		names[slot[0]] = slot[1]
	for side in 2:
		var ids: Array = TABS[tab][side]
		for row in ids.size():
			var item: String = battle.equip.get(ids[row], "")
			var rect := Rect2(150 if side == 0 else 870, 80 + row * 72, 260, 66)
			var button := _button(content, "%s\n%s" % [names[ids[row]], ItemData.label(item) if item else "-"], rect, WORN_COLOR if item else SLOT_COLOR)
			button.disabled = item.is_empty()
			button.pressed.connect(_unequip.bind(ids[row]))

	var i := 0
	for key in TABS:
		var button := _button(content, key, Rect2(150 + i * 166, 524, 150, 56), Color("3f6fa8") if key == tab else SLOT_COLOR)
		button.pressed.connect(func():
			tab = key
			_fill())
		i += 1

	_fill_bag()


# Apat na uri ng bag sa baba; pindot = bubukas ang window ng laman.
func _fill_bag() -> void:
	var column := 0
	for type in ItemData.BAG_TYPES:
		var used: int = battle.bag_used(type)
		var capacity: int = battle.bag_capacity(type)
		var card := _button(content, "%s Bag\n%d / %d slots" % [ItemData.BAG_TYPES[type].label, used, capacity], Rect2(150 + column * 248, 600, 236, 96), WORN_COLOR)
		card.add_theme_font_size_override("font_size", 22)
		if used >= capacity:
			card.add_theme_color_override("font_color", Color("ff6b5e"))
		card.pressed.connect(func():
			open_bag = type
			_fill())
		column += 1
	if open_bag:
		_bag_window()


# Window sa ibabaw ng Items screen: mga bag na nakakabit, at lahat ng puwesto na naka-scroll.
func _bag_window() -> void:
	var shade := ColorRect.new()  # harang para hindi mapindot ang nasa likod
	shade.color = Color(0, 0, 0, 0.6)
	shade.position = Vector2(-2000, -2000)
	shade.size = Vector2(5280, 4720)
	content.add_child(shade)
	var window := Panel.new()
	window.position = Vector2(140, 40)
	window.size = Vector2(1000, 640)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18263d")
	style.border_color = Color("d9c08a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	window.add_theme_stylebox_override("panel", style)
	content.add_child(window)

	var used: int = battle.bag_used(open_bag)
	var capacity: int = battle.bag_capacity(open_bag)
	_text(window, "%s Bag" % ItemData.BAG_TYPES[open_bag].label, Vector2(32, 18), 32, Color("d9c08a"))
	_text(window, "Total slots: %d    Used: %d    Free: %d" % [capacity, used, maxi(capacity - used, 0)], Vector2(32, 66), 20, Color("ff6b5e") if used >= capacity else Color("9fb0c8"))
	_button(window, "X", Rect2(906, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		open_bag = ""
		_fill())

	var slots: Array = battle.bags[open_bag]
	for n in slots.size():
		var size: int = slots[n]
		var slot := _button(window, "Bag %d\n%s" % [n + 1, size if size else "empty"], Rect2(32 + n * 94, 104, 88, 56), WORN_COLOR if size else SLOT_COLOR)
		slot.add_theme_font_size_override("font_size", 15)
		slot.disabled = true  # pang-display muna: wala pang ibang bag na makukuha

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 180)
	scroll.size = Vector2(940, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	if open_bag == "gear":
		for entry in battle.bag:
			_cell(grid, ItemData.label(entry.name), Color("d9c08a")).pressed.connect(_wear.bind(entry))
	else:
		for item in Loot.ITEMS:
			if ItemData.bag_of(item[0]) != open_bag:
				continue
			var left: int = battle.loot.get(item[0], 0)
			while left > 0:
				_cell(grid, "%s\nx%d" % [item[0], mini(left, ItemData.STACK)], Color(item[2]))
				left -= ItemData.STACK
	# Mga bakanteng puwesto, para kita ang kabuuan.
	for n in range(grid.get_child_count(), capacity):
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(126, 90)
		empty.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
		var box := StyleBoxFlat.new()
		box.bg_color = Color("101a2b")
		box.border_color = Color(1, 1, 1, 0.1)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		empty.add_theme_stylebox_override("panel", box)
		grid.add_child(empty)
		_text(empty, str(n + 1), Vector2(10, 4), 14, Color(1, 1, 1, 0.25))


func _text(parent: Control, text: String, at: Vector2, font_size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)


# Isang puwestong may laman, may guhit na kulay ng item sa itaas.
func _cell(grid: Control, text: String, tint: Color) -> Button:
	var button := _button(grid, text, Rect2(0, 0, 126, 90), SLOT_COLOR)
	button.custom_minimum_size = Vector2(126, 90)
	button.add_theme_font_size_override("font_size", 17)
	button.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
	var stripe := ColorRect.new()
	stripe.color = tint
	stripe.position = Vector2(14, 8)
	stripe.size = Vector2(98, 6)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(stripe)
	return button


func _unequip(slot: String) -> void:
	if battle.bag_used("gear") >= battle.bag_capacity("gear"):  # puno na: hindi mahuhubad
		return
	battle.bag.append({"slot": slot, "name": battle.equip[slot]})
	battle.equip.erase(slot)
	_changed()


func _wear(entry: Dictionary) -> void:
	battle.bag.erase(entry)
	battle.equip[entry.slot] = entry.name
	_changed()


func _changed() -> void:
	battle.refresh_gear()
	portrait.show_hero(battle.id, battle._look())
	_fill()

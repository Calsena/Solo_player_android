extends ColorRect
# Screen ng gamit: character sa gitna, slot sa magkabilang gilid, bag sa baba.
# Pindot sa slot = hubarin; pindot sa bag = isuot.

const ItemData := preload("res://scripts/item_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")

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

	var bag_title := Label.new()
	bag_title.text = "Bag" if battle.bag else "Bag: empty"
	bag_title.position = Vector2(150, 592)
	bag_title.add_theme_font_size_override("font_size", 22)
	content.add_child(bag_title)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(150, 624)
	scroll.size = Vector2(980, 88)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var bag_row := HBoxContainer.new()
	bag_row.add_theme_constant_override("separation", 8)
	scroll.add_child(bag_row)
	for entry in battle.bag:
		var button := _button(bag_row, ItemData.label(entry.name), Rect2(0, 0, 150, 66), SLOT_COLOR)
		button.custom_minimum_size = Vector2(150, 66)
		button.pressed.connect(_wear.bind(entry))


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
	portrait.show_hero(battle.id, battle._look())
	_fill()

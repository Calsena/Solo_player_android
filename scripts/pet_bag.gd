# FILE: pet_bag.gd
# PURPOSE: Screen ng 4 na bag ng pet: tanggal/kabit ng bag at lipat ng item sa pagitan ng character at pet.
# DEPENDS: equipment.gd (mga helper), pet.gd, item_data.gd
# VERSION: v2 | 2026-12-30 | kabuuang slots ng character at pet
extends "res://scripts/equipment.gd"

const Pet := preload("res://scripts/pet.gd")

var type := "gem"  # bag na tinitingnan
var note := ""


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
	_text(board, "%s's Pet Bags" % battle.hero_name, Vector2(32, 18), 32, Color.WHITE)
	_button(board, "X", Rect2(1180, 14, 72, 56), Color("a8473f")).pressed.connect(func():
		get_tree().paused = false
		queue_free())
	board.add_child(content)
	_fill()


func _fill() -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()
	var pet: Pet = battle.pet
	var column := 0
	for key in ItemData.BAG_TYPES:
		var size: int = pet.bags[key]
		var text := "%s\n%s" % [ItemData.card_name(key), "%d / %d slots" % [pet.used(key), size] if size else "no bag"]
		var card := _button(content, text, Rect2(64 + column * 292, 84, 276, 84), Color("3f6fa8") if key == type else WORN_COLOR if size else SLOT_COLOR)
		card.add_theme_font_size_override("font_size", 16 if ItemData.BAG_TYPES[key].has("card") else 19)
		_bag_icon(card, key if size else "empty", Rect2(12, 14, 48, 48))
		card.pressed.connect(func():
			type = key
			note = ""
			_fill())
		column += 1

	var attached: bool = pet.bags[type] > 0
	_button(content, "Remove Bag" if attached else "Attach Bag", Rect2(64, 182, 200, 52), Color("5a6072") if attached else Color("2f8a4a")).pressed.connect(func():
		note = "" if pet.toggle_bag(type) else "Empty the bag first."
		_saved())
	_text(content, note, Vector2(284, 196), 20, Color("ff6b5e"))
	_totals()
	_side(true, Rect2(64, 250, 560, 440))
	_side(false, Rect2(656, 250, 560, 440))


# Kabuuang slots ng 4 na bag: character at pet.
func _totals() -> void:
	var mine := [0, 0]  # [nagamit, kabuuan]
	var pets := [0, 0]
	for key in ItemData.BAG_TYPES:
		mine[0] += battle.bag_used(key)
		mine[1] += battle.bag_capacity(key)
		pets[0] += battle.pet.used(key)
		pets[1] += battle.pet.bags[key]
	_text(content, "Total slots:  Character %d / %d    Pet %d / %d" % [mine[0], mine[1], pets[0], pets[1]], Vector2(656, 196), 20, Color("d9c08a"))


# Isang panig: laman ng pet (pindot = ibalik) o ng character (pindot = ibigay sa pet).
func _side(of_pet: bool, rect: Rect2) -> void:
	var used: int = battle.pet.used(type) if of_pet else battle.bag_used(type)
	var capacity: int = battle.pet.bags[type] if of_pet else battle.bag_capacity(type)
	var heading := "In Pet  (tap to return)" if of_pet else "In Character  (tap to give)"
	_text(content, "%s   %d / %d slots" % [heading, used, capacity], rect.position, 22, Color("ff6b5e") if capacity and used >= capacity else Color("d9c08a"))
	var scroll := ScrollContainer.new()
	scroll.position = rect.position + Vector2(0, 38)
	scroll.size = rect.size - Vector2(0, 38)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	if type == "gear":
		for entry in (battle.pet.gear if of_pet else battle.bag):
			_cell(grid, entry.name, Gear.text(entry.slot, entry.name, entry).replace("  ", "\n"), Gear.color(entry.get("lv", 1))).pressed.connect(_move_gear.bind(entry, of_pet))
		return
	var loot: Dictionary = battle.pet.loot if of_pet else battle.loot
	for item in Loot.ITEMS:
		if ItemData.bag_of(item[0]) != type:
			continue
		var left: int = loot.get(item[0], 0)
		while left > 0:
			var amount := mini(left, ItemData.STACK)
			_cell(grid, item[0], "%s\nx%d" % [item[0], amount], Color(item[2])).pressed.connect(_move_loot.bind(item[0], amount, of_pet))
			left -= amount


func _move_loot(item: String, amount: int, from_pet: bool) -> void:
	var moved: int
	if from_pet:
		moved = mini(amount, battle.room_for(item))
		if moved > 0:
			battle.loot[item] = battle.loot.get(item, 0) + moved
	else:
		moved = battle.pet.take(item, amount)
	var source: Dictionary = battle.pet.loot if from_pet else battle.loot
	if moved > 0:
		source[item] -= moved
		if source[item] <= 0:
			source.erase(item)
	note = "" if moved == amount else "Not enough space."
	_saved()


func _move_gear(entry: Dictionary, from_pet: bool) -> void:
	var fits: bool = battle.bag_used("gear") < battle.bag_capacity("gear") if from_pet else battle.pet.used("gear") < battle.pet.bags.gear
	if fits:
		var source: Array = battle.pet.gear if from_pet else battle.bag
		var target: Array = battle.bag if from_pet else battle.pet.gear
		source.erase(entry)
		target.append(entry)
	note = "" if fits else "Not enough space."
	_saved()


func _saved() -> void:
	battle._store()
	_fill.call_deferred()  # huwag burahin ang button habang pinipindot pa

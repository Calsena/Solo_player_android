# FILE: bag_picker.gd
# PURPOSE: "Change Bag" window: ikabit, i-craft, o bilhin ang bag ng character o ng pet.
# DEPENDS: forge.gd, item_data.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"

var bag_type := "gem"  # uri ng bag
var bag_slot := -1  # puwesto sa character; -1 = bag ng pet
var changed: Callable  # pang-refresh ng screen sa likod


func _current() -> int:
	return battle.pet.bags[bag_type] if bag_slot < 0 else battle.bags[bag_type][bag_slot]


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	var owner_name := "Pet" if bag_slot < 0 else "Slot %d" % (bag_slot + 1)
	_label(window, "Change Bag  -  %s (%s)" % [ItemData.BAG_TYPES[bag_type].label, owner_name], Vector2(32, 16), 28, Color("d9c08a"))
	var current := _current()
	_label(window, "Current: %s" % ("%s (%d slots)" % [ItemData.bag_name(current), current] if current else "no bag"), Vector2(32, 76), 20, Color.WHITE)
	_label(window, "Diamonds: %d" % battle.diamonds, Vector2(32, 108), 18, Color("8fe0ff"))
	_label(window, message, Vector2(32, 604), 18, Color("ffd84a"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	if current:
		_button(window, "Remove", Rect2(736, 80, 170, 52), Color("5a6072")).pressed.connect(_equip.bind(0))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 146)
	scroll.size = Vector2(940, 448)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for info: Dictionary in ItemData.BAGS:
		var size: int = info.size
		var spare: int = battle.bag_stock.get(size, 0)
		if (size == ItemData.DIMENSIONAL and bag_slot < 0) or (size == ItemData.OTHER_BAG and (bag_type != "other" or (spare == 0 and current != size))):
			continue
		var row := _box(list)
		_label(row, info.name, Vector2(14, 8), 20, Color("ffd84a") if size == current else Color.WHITE)
		var about := "%d slots    Spare: %d" % [size, spare]
		if size == ItemData.DIMENSIONAL:
			about += "    One per bag type, not for pets"
		_label(row, about, Vector2(14, 40), 15, Color("9fb0c8"))
		if spare > 0:
			var put := _button(row, "Equip", Rect2(556, 10, 170, 54), Color("3f6fa8"))
			put.mouse_filter = MOUSE_FILTER_PASS
			put.pressed.connect(_equip.bind(size))
		if info.has("parts"):
			row.custom_minimum_size.y = 96
			var can: bool = not _missing(info.parts)
			_label(row, _needs(info.parts), Vector2(14, 66), 15, Color("7dff8a") if can else Color("8a8f9c"))
			_action(row, "Craft", can, _craft_bag.bind(size, info.parts))
		elif info.has("diamonds"):
			_action(row, "Buy  %d" % info.diamonds, battle.diamonds >= info.diamonds, _buy_bag.bind(size, info.diamonds))


func _equip(size: int) -> void:
	var why: String = battle.equip_pet_bag(bag_type, size) if bag_slot < 0 else battle.equip_bag(bag_type, bag_slot, size)
	message = why if why else ("Bag removed" if size == 0 else "%s equipped" % ItemData.bag_name(size))
	_changed()


func _craft_bag(size: int, parts: Dictionary) -> void:
	if _missing(parts):
		return
	_take(parts)
	_got(size)


func _buy_bag(size: int, price: int) -> void:
	if battle.diamonds < price:
		return
	battle.diamonds -= price
	_got(size)


func _got(size: int) -> void:
	battle.bag_stock[size] = battle.bag_stock.get(size, 0) + 1
	message = "You got 1 %s" % ItemData.bag_name(size)
	battle._refresh()
	battle._store()
	_changed()


func _changed() -> void:
	if changed.is_valid():
		changed.call()
	_fill.call_deferred()  # huwag burahin ang button habang pinipindot pa

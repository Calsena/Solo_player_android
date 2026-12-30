# FILE: gear_shop.gd
# PURPOSE: Gear Shop sa loob ng castle: Common Lv 1 na gear kapalit ng gold (extra gear para sa upgrade).
# DEPENDS: battle.gd, gear.gd, forge.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Gear Shop", Vector2(32, 16), 32, Color("d9c08a"))
	var room: int = battle.bag_capacity("gear") - battle.bag_used("gear")
	_label(window, "You have %d g    Gear bag space: %d" % [battle.gold, maxi(room, 0)], Vector2(230, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	var list := _list(Vector2(32, 84), Vector2(940, 510))
	for slot: String in Gear.SLOTS:
		var item := Gear.basic_name(slot, battle.id)
		if item == "":
			continue
		var row := _box(list)
		var have: int = battle.bag.filter(func(entry): return entry.slot == slot).size()
		_label(row, "%s   (in bag: %d)" % [ItemData.label(item), have], Vector2(14, 8), 20, Color.WHITE)
		_label(row, "Common Lv1  -  %s" % Gear.bonus_text(slot, item), Vector2(14, 42), 15, Color("9fb0c8"))
		_action(row, "Buy  %dg" % Gear.SHOP_PRICE, room > 0 and battle.gold >= Gear.SHOP_PRICE, _buy.bind(slot, item))


func _buy(slot: String, item: String) -> void:
	if battle.gold < Gear.SHOP_PRICE or battle.bag_used("gear") >= battle.bag_capacity("gear"):
		return
	battle.gold -= Gear.SHOP_PRICE
	battle.bag.append({"slot": slot, "name": item})
	message = "You bought 1 %s" % ItemData.label(item)
	battle._refresh()
	battle._store()
	_fill()

# FILE: gear_shop.gd
# PURPOSE: Gear Shop sa loob ng castle: Common Lv 1 na gear kapalit ng gold (extra gear para sa upgrade).
# DEPENDS: battle.gd, gear.gd, forge.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"


var set_at := 0  # napiling set
var picking := false


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Gear Shop", Vector2(32, 16), 32, Color("d9c08a"))
	var room: int = battle.bag_capacity("gear") - battle.bag_used("gear")
	_label(window, "You have %d g    Gear bag space: %d" % [battle.gold, maxi(room, 0)], Vector2(230, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	if picking:
		var sets := _list(Vector2(32, 84), Vector2(940, 510))
		for n in GearSets.FOCUS.size():
			var choice := _box(sets)
			_label(choice, "%s Set" % GearSets.NAMES[battle.id][n], Vector2(14, 8), 20, Color.WHITE)
			_label(choice, GearSets.FOCUS[n], Vector2(14, 42), 15, Color("9fb0c8"))
			_action(choice, "Selected" if n == set_at else "Choose", n != set_at, _choose.bind(n))
		return
	var set_name: String = GearSets.NAMES[battle.id][set_at]
	_button(window, "Set: %s (%s)  - change" % [set_name, GearSets.FOCUS[set_at]], Rect2(32, 76, 940, 46), Color("7a5a2a")).pressed.connect(func():
		picking = true
		scroll_at = 0
		_fill())
	var list := _list(Vector2(32, 132), Vector2(940, 462))
	for slot: String in Gear.SLOTS:
		var item := Gear.basic_name(slot, battle.id)
		if item == "":
			continue
		var row := _box(list)
		var have: int = battle.bag.filter(func(entry): return entry.slot == slot).size()
		var shown := Gear.full_name(item, {"set": set_name} if slot in GearSets.PIECES else {})
		_label(row, "%s   (in bag: %d)" % [shown, have], Vector2(14, 8), 20, Color.WHITE)
		var parts := _cost(slot)
		_label(row, "Common Lv1  -  %s  -  %s" % [Gear.bonus_text(slot, item), _needs(parts)], Vector2(14, 42), 15, Color("9fb0c8"))
		_action(row, "Buy  %dg" % Gear.SHOP_PRICE, room > 0 and battle.gold >= Gear.SHOP_PRICE and not _missing(parts), _buy.bind(slot, item))


# Materials ng isang Common gear; may herb ng focus kung bahagi ng set.
func _cost(slot: String) -> Dictionary:
	var parts := {MineData.TIERS[0][MineData.ORE + 1][0]: 3}
	if slot in GearSets.PIECES:
		parts[HerbData.HERBS[0][set_at]] = 1
	return parts


func _buy(slot: String, item: String) -> void:
	if battle.gold < Gear.SHOP_PRICE or battle.bag_used("gear") >= battle.bag_capacity("gear") or _missing(_cost(slot)):
		return
	_take(_cost(slot))
	battle.gold -= Gear.SHOP_PRICE
	var entry := {"slot": slot, "name": item}
	if slot in GearSets.PIECES:
		entry["set"] = GearSets.NAMES[battle.id][set_at]
	battle.bag.append(entry)
	message = "You bought 1 %s" % Gear.full_name(item, entry)
	battle._refresh()
	battle._store()
	_fill()


func _choose(n: int) -> void:
	set_at = n
	picking = false
	scroll_at = 0
	_fill()

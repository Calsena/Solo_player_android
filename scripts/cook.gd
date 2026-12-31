# FILE: cook.gd
# PURPOSE: Cook NPC sa loob ng castle: magluto at kumain. Isang aktibong buff bawat uri: Basic, PVE, PVP.
# DEPENDS: forge.gd, food_data.gd
# VERSION: v2 | 2026-12-31 | PVE at PVP tabs
extends "res://scripts/forge.gd"

const FoodData := preload("res://scripts/food_data.gd")

var rank := 0  # rarity na nakabukas
var kind := 0  # 0 Basic, 1 PVE, 2 PVP


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Cook", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, _active(), Vector2(150, 26), 18, Color("7dff8a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	for i in MineData.TIERS.size():
		var tab := _button(window, MineData.TIERS[i][0], Rect2(32 + i * 94, 80, 90, 52), Color("3f6fa8") if i == rank else Color("2b3045"))
		tab.add_theme_font_size_override("font_size", 13)
		tab.pressed.connect(func():
			rank = i
			scroll_at = 0
			message = ""
			_fill())
	for k in FoodData.KINDS.size():
		_button(window, FoodData.KINDS[k], Rect2(32 + k * 126, 138, 118, 42), Color("7a5a2a") if k == kind else Color("2b3045")).pressed.connect(func():
			kind = k
			scroll_at = 0
			message = ""
			_fill())
	if kind == 2:
		_label(window, "PVP buffs will work once online PVP is available.", Vector2(430, 148), 16, Color("ff9a9a"))
	var list := _list(Vector2(32, 188), Vector2(940, 406))
	for recipe: Dictionary in FoodData.recipes(rank, kind):
		var row := _box(list)
		var owned: int = battle.loot.get(recipe.name, 0)
		var can := not _missing(recipe.parts)
		_label(row, "%s   (x%d)  -  %s" % [recipe.name, owned, recipe.buff], Vector2(14, 8), 19, Color.WHITE)
		_label(row, _needs(recipe.parts), Vector2(14, 42), 14, Color("7dff8a") if can else Color("8a8f9c"))
		_action(row, "Cook", can, _cook.bind(recipe))
		var eat := _button(row, "Eat", Rect2(600, 10, 124, 54), Color("a8861f") if owned else Color("5a6072"))
		eat.mouse_filter = MOUSE_FILTER_PASS
		eat.disabled = owned == 0
		eat.modulate.a = 1.0 if owned else 0.5
		eat.pressed.connect(_eat.bind(recipe))


func _active() -> String:
	var label: String = FoodData.KINDS[kind]
	if not battle.food.has(label):
		return "No active %s food buff" % label
	var buff: Dictionary = battle.food[label]
	var left := maxi(int(buff.until) - int(Time.get_unix_time_from_system()), 0)
	return "Active %s: %s (%d:%02d left)" % [label, buff.name, left / 60, left % 60]


func _cook(recipe: Dictionary) -> void:
	if _missing(recipe.parts):
		return
	var before: Dictionary = battle.loot.duplicate()
	_take(recipe.parts)
	if battle.add_item(recipe.name, 1) == 0:  # walang puwesto: ibalik
		battle.loot = before
		message = "Raw Material bag is full!"
	else:
		message = "You cooked %s" % recipe.name
		battle._store()
	_fill()


func _eat(recipe: Dictionary) -> void:
	var owned: int = battle.loot.get(recipe.name, 0)
	if owned <= 0:
		return
	if owned == 1:
		battle.loot.erase(recipe.name)
	else:
		battle.loot[recipe.name] = owned - 1
	battle.eat(recipe, FoodData.KINDS[kind])  # papalitan ang dating buff ng parehong uri
	message = "%s: %s for %d minutes" % [recipe.name, recipe.buff, FoodData.MINUTES]
	_fill()

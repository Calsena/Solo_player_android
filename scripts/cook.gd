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
	for i in MineData.TIERS.size():  # dalawang hanay na may pagitan
		var tab_button := _button(window, MineData.TIERS[i][0], Rect2(32 + (i % 5) * 190, 80 + (i / 5) * 52, 176, 40), Color("3f6fa8") if i == rank else Color("2b3045"))
		tab_button.add_theme_font_size_override("font_size", 17)
		tab_button.pressed.connect(func():
			rank = i
			_reset()
			message = ""
			_fill())
	for k in FoodData.KINDS.size():
		_button(window, FoodData.KINDS[k], Rect2(32 + k * 140, 192, 126, 40), Color("7a5a2a") if k == kind else Color("2b3045")).pressed.connect(func():
			kind = k
			_reset()
			message = ""
			_fill())
	if kind == 2:
		_label(window, "PVP buffs will work once online PVP is available.", Vector2(460, 200), 16, Color("ff9a9a"))
	var recipes: Array = FoodData.recipes(rank, kind)
	var entries := []
	for recipe: Dictionary in recipes:
		entries.append({"name": recipe.name, "badge": "x%d" % battle.loot.get(recipe.name, 0), "can": not _missing(recipe.parts)})
	_split(entries, 244.0, func(n: int) -> Dictionary:
		var recipe: Dictionary = recipes[n]
		var owned: int = battle.loot.get(recipe.name, 0)
		return {"name": recipe.name, "tint": Color(Gear.RARITIES[rank][1]), "parts": recipe.parts,
			"lines": [[recipe.buff, Color.WHITE], ["Owned: %d" % owned, Color("9fb0c8")]],
			"buttons": [["Eat", owned > 0, _eat.bind(recipe), Color("a8861f")], ["Cook", not _missing(recipe.parts), _cook.bind(recipe)]]})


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

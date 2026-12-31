# FILE: alchemist.gd
# PURPOSE: Alchemist sa loob ng castle: gumagawa ng Yellow at Blue na HP/SP Potion, at ng PVE potions.
# DEPENDS: forge.gd
# VERSION: v2 | 2026-12-31 | PVE potions
extends "res://scripts/forge.gd"

const YELLOW := {"Any Rare Herb": 3, "Any Rare Fish": 2}
const BLUE := {"Any Legendary Herb": 3, "Any Legendary Fish": 2, "Any Boss Essence": 1}
const RECIPES := [["Yellow HP Potion", "Heals 50% of Max HP", YELLOW], ["Yellow SP Potion", "Restores 50% of Max SP", YELLOW],
	["Blue HP Potion", "Heals 100% of Max HP", BLUE], ["Blue SP Potion", "Restores 100% of Max SP", BLUE],
	["Antidote", "Cleanse and immune to Poison and Bleed, 60s", {"Any Uncommon Herb": 3, "Any Uncommon Fish": 1}],
	["Burn Salve", "Cleanse and immune to Burn and Freeze, 60s", {"Any Rare Herb": 3, "Any Rare Fish": 1}],
	["Clarity Tonic", "Cleanse and immune to Sleep, Silence, Blind, Fear, 60s", {"Any Epic Herb": 3, "Any Epic Fish": 2}],
	["Iron Will Draught", "Cleanse and immune to Stun, Root, Slow, Paralysis, 30s", {"Any Legendary Herb": 3, "Any Legendary Fish": 2, "Any Boss Essence": 1}],
	["Purify Elixir", "Removes all debuffs", {"Any Rare Herb": 3, "Any Boss Essence": 1}],
	["Battle Tonic", "Attack +20%, 60s", {"Any Epic Herb": 3, "Any Epic Fish": 2}],
	["Stone Tonic", "Damage taken -20%, 60s", {"Any Epic Herb": 3, "Any Epic Fish": 2}],
	["Regen Potion", "Restores 2% of Max HP per second, 20s", {"Any Rare Herb": 3, "Any Rare Fish": 2}],
	["Shield Potion", "Shield worth 30% of Max HP, 60s", {"Any Epic Herb": 3, "Any Boss Essence": 1}],
	["Focus Tonic", "Skill cooldown -20%, 60s", {"Any Epic Herb": 3, "Any Epic Fish": 2}],
	["Poison Flask", "Throw: poisons the target, 6s", {"Any Rare Herb": 2, "Any Rare Fish": 1}],
	["Slow Bomb", "Throw: target is 40% slower, 4s", {"Any Rare Herb": 2, "Any Rare Fish": 1}],
	["Silence Powder", "Throw: target cannot use skills, 3s", {"Any Epic Herb": 2, "Any Epic Fish": 1}],
	["Armor Break Oil", "Throw: target takes +30% damage, 8s", {"Any Epic Herb": 2, "Any Epic Fish": 1}]]


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Alchemist", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	var entries := []
	for recipe: Array in RECIPES:
		entries.append({"name": recipe[0], "badge": "x%d" % battle.loot.get(recipe[0], 0), "can": not _missing(recipe[2])})
	_split(entries, 84.0, func(n: int) -> Dictionary:
		var recipe: Array = RECIPES[n]
		return {"name": recipe[0], "tint": Color("ffd84a"), "parts": recipe[2],
			"lines": [[recipe[1], Color.WHITE], ["Owned: %d" % battle.loot.get(recipe[0], 0), Color("9fb0c8")]],
			"buttons": [["Brew", not _missing(recipe[2]), _brew.bind(recipe[0], recipe[2])]]})


func _brew(item: String, parts: Dictionary) -> void:
	if _missing(parts):
		return
	var before: Dictionary = battle.loot.duplicate()
	_take(parts)
	if battle.add_item(item, 1) == 0:  # walang puwesto: ibalik
		battle.loot = before
		message = "Potion bag is full!"
	else:
		message = "You brewed 1 %s" % item
		battle._refresh()
		battle._store()
	_fill()

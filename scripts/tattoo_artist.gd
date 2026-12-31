# FILE: tattoo_artist.gd
# PURPOSE: Tattoo Artist sa loob ng castle: level ng suot na Tattoo (Head, R, L) at Elemental.
# DEPENDS: forge.gd, charm_data.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Tattoo Artist", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, "You have %d g" % battle.gold, Vector2(280, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	var slots := CharmData.SLOTS.keys()
	chosen = clampi(chosen, 0, slots.size() - 1)
	_detail(window, Rect2(32, 84, 340, SPLIT_BOTTOM - 84), _charm_info(slots[chosen]))
	for n in slots.size():
		_card(n, slots[n], Rect2(388 + (n % 2) * 295, 84 + (n / 2) * 261, 285, 251))


func _title(slot: String) -> String:
	return {"tattoo_head": "Head Tattoo", "tattoo_r": "Right Arm Tattoo", "tattoo_l": "Left Arm Tattoo", "elemental": "Elemental"}.get(slot, slot.capitalize())


func _charm_info(slot: String) -> Dictionary:
	if not battle.equip.has(slot):
		return {"name": _title(slot), "tint": Color("9fb0c8"),
			"lines": [["Not equipped", Color.WHITE], ["Wear one first. They drop from bosses.", Color("9fb0c8")]]}
	var level: int = battle.worn.get(slot, {}).get("lv", 1)
	var info := {"name": "%s  Lv %d" % [battle.equip[slot], level], "art": battle.equip[slot], "tint": Color("c58bff"),
		"lines": [["Now: %s" % CharmData.text(slot, level), Color.WHITE]]}
	if level >= CharmData.MAX_LEVEL:
		info.lines.append(["Max level", Color("9fb0c8")])
		return info
	info.lines.append(["Next: %s" % CharmData.text(slot, level + 1), Color("7dff8a")])
	info.lines.append(["Level %d of %d" % [level, CharmData.MAX_LEVEL], Color("9fb0c8")])
	info["parts"] = CharmData.parts(level)
	info["gold"] = CharmData.price(level)
	var can: bool = not _missing(info.parts) and battle.gold >= info.gold
	info["buttons"] = [["Level Up  %dg" % info.gold, can, _level_charm.bind(slot)]]
	return info


# Isang card: larawan, bonus, at bar ng level.
func _card(n: int, slot: String, rect: Rect2) -> void:
	var worn: bool = battle.equip.has(slot)
	var level: int = battle.worn.get(slot, {}).get("lv", 1) if worn else 0
	var card := Button.new()
	card.position = rect.position
	card.size = rect.size
	card.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	window.add_child(card)
	_panel(card, Rect2(Vector2.ZERO, rect.size), Color("101a2b"), Color("d9c08a") if n == chosen else Color("3a4866"), 3 if n == chosen else 2)
	_picture(card, Rect2(90, 16, 105, 105), {"name": _title(slot), "art": battle.equip[slot] if worn else _title(slot)}, Color("5a6072"))
	_text_in(card, _title(slot), Rect2(10, 128, 265, 28), 19, Color.WHITE if worn else Color("9fb0c8"), true)
	_text_in(card, CharmData.text(slot, level) if worn else "Not equipped", Rect2(10, 158, 265, 24), 15, Color("7dff8a") if worn else Color("9fb0c8"), true)
	_panel(card, Rect2(24, 190, 237, 14), Color("223352"))
	if level > 0:
		_panel(card, Rect2(24, 190, maxf(14.0, 237.0 * level / CharmData.MAX_LEVEL), 14), Color("c58bff"))
	_text_in(card, "Lv %d / %d" % [level, CharmData.MAX_LEVEL] if worn else "Drops from bosses", Rect2(10, 212, 265, 24), 14, Color("9fb0c8"), true)
	card.pressed.connect(_pick_cell.bind(n))

# FILE: enchanter.gd
# PURPOSE: Enchanter sa loob ng castle: gumawa ng Enchant Scroll at ikabit ang enchant sa suot na gear.
# DEPENDS: battle.gd, enchant.gd, forge.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"

const Enchant := preload("res://scripts/enchant.gd")
const MODES := ["Scrolls", "Enchant"]

var mode := 0
var picked := ""  # slot ng gear na ini-enchant; "" = pumipili pa
var level := 1  # 1..3
var star := false
var replacing := ""  # bagong enchant na naghihintay kung alin ang papalitan


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Enchanter", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, "You have %d g" % battle.gold, Vector2(230, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	for i in MODES.size():
		_button(window, MODES[i], Rect2(32 + i * 158, 80, 150, 52), Color("3f6fa8") if i == mode else Color("2b3045")).pressed.connect(func():
			mode = i
			_open_gear(""))
	var list := _list(Vector2(32, 146), Vector2(940, 448))
	if mode == 0:
		_fill_scrolls(list)
	elif picked == "" or not battle.equip.has(picked):
		_fill_gear(list)
	else:
		_fill_enchants(list)


func _open_gear(slot: String) -> void:
	picked = slot
	replacing = ""
	message = ""
	scroll_at = 0
	_fill()


func _scroll_price(i: int) -> int:
	return 0  # lahat ng player ay Fisher at Farmer na; Enchant.SCROLL_FEE[i] = may bayad ulit


func _fill_scrolls(list: Control) -> void:
	for i in Enchant.SCROLLS.size():
		var item: String = Enchant.SCROLLS[i]
		var parts: Dictionary = Enchant.SCROLL_PARTS[i]
		var price := _scroll_price(i)
		var row := _box(list)
		var can: bool = not _missing(parts) and battle.gold >= price
		_label(row, "%s   (x%d owned)" % [item, battle.loot.get(item, 0)], Vector2(14, 8), 20, Color.WHITE)
		var needs := _needs(parts).split(",  ")
		var shown := ",  ".join(needs.slice(0, 3))
		if needs.size() > 3:  # dalawang linya para hindi matakpan ang button
			shown += "\n" + ",  ".join(needs.slice(3))
			row.custom_minimum_size.y = 100
		_label(row, shown, Vector2(14, 42), 15, Color("7dff8a") if can else Color("8a8f9c"))
		_action(row, "Craft" if price == 0 else "Craft  %dg" % price, can, _craft.bind(i))


func _craft(i: int) -> void:
	var parts: Dictionary = Enchant.SCROLL_PARTS[i]
	var price := _scroll_price(i)
	if _missing(parts) or battle.gold < price:
		return
	var before: Dictionary = battle.loot.duplicate()
	_take(parts)
	if battle.add_item(Enchant.SCROLLS[i], 1) == 0:  # walang puwesto: ibalik
		battle.loot = before
		message = "Raw Material bag is full!"
	else:
		battle.gold -= price
		message = "You crafted 1 %s" % Enchant.SCROLLS[i]
		battle._refresh()
		battle._store()
	_fill()


func _ench(slot: String) -> Dictionary:
	return battle.worn.get(slot, {}).get("ench", {})


func _names(ench: Dictionary) -> String:
	var found := PackedStringArray()
	for id: String in ench:
		found.append("%s %s" % [Enchant.LIST[id].name, Enchant.ROMAN[ench[id] - 1]])
	return ", ".join(found) if not found.is_empty() else "no enchant"


func _fill_gear(list: Control) -> void:
	var shown := 0
	for slot: String in Gear.SLOTS:
		if not battle.equip.has(slot):
			continue
		var info: Dictionary = battle.worn.get(slot, {})
		var lv: int = info.get("lv", 1)
		var row := _box(list)
		_label(row, "%s   %s" % [Gear.text(slot, battle.equip[slot], info), Gear.rarity(lv)], Vector2(14, 8), 20, Gear.color(lv))
		_label(row, "%d/%d slots:  %s" % [_ench(slot).size(), Enchant.slots(lv), _names(_ench(slot))], Vector2(14, 42), 15, Color("9fb0c8"))
		_action(row, "Select", true, _open_gear.bind(slot))
		shown += 1
	if shown == 0:
		_label(_box(list), "Wear a gear first.", Vector2(14, 24), 20, Color("9fb0c8"))


func _fill_enchants(list: Control) -> void:
	var item: String = battle.equip[picked]
	var info: Dictionary = battle.worn.get(picked, {})
	var lv: int = info.get("lv", 1)
	var ench := _ench(picked)
	var head := _box(list)
	_label(head, Gear.text(picked, item, info), Vector2(14, 8), 20, Gear.color(lv))
	_label(head, "%d/%d slots:  %s" % [ench.size(), Enchant.slots(lv), _names(ench)], Vector2(14, 42), 15, Color("9fb0c8"))
	_action(head, "Back", true, _open_gear.bind(""))

	var options := _box(list)
	for i in 3:
		var button := _button(options, "Level %s" % Enchant.ROMAN[i], Rect2(14 + i * 140, 10, 130, 54), Color("3f6fa8") if level == i + 1 else Color("2b3045"))
		button.mouse_filter = MOUSE_FILTER_PASS
		button.pressed.connect(func():
			level = i + 1
			replacing = ""
			_fill())
	var toggle := _button(options, "Star Gem +20%%: %s  (x%d)" % ["ON" if star else "OFF", battle.loot.get(Enchant.STAR, 0)], Rect2(460, 10, 446, 54), Color("8a6a1f") if star else Color("2b3045"))
	toggle.mouse_filter = MOUSE_FILTER_PASS
	toggle.pressed.connect(func():
		star = not star
		_fill())

	if replacing != "":
		_label(_box(list), "Slots are full. Which one should %s replace?" % Enchant.LIST[replacing].name, Vector2(14, 24), 20, Color("ffd84a"))
		for old: String in ench:
			var row := _box(list)
			_label(row, "%s %s" % [Enchant.LIST[old].name, Enchant.ROMAN[ench[old] - 1]], Vector2(14, 24), 20, Color.WHITE)
			_action(row, "Replace", _ready_for(replacing), _enchant.bind(replacing, old))
		var cancel := _box(list)
		_action(cancel, "Cancel", true, func():
			replacing = ""
			_fill())
		return

	for id: String in Enchant.LIST:
		if not Enchant.fits(id, picked, item):
			continue
		var data: Dictionary = Enchant.LIST[id]
		var row := _box(list)
		var have: int = ench.get(id, 0)
		var owned := "   (now %s)" % Enchant.ROMAN[have - 1] if have else ""
		_label(row, "%s %s   %s%s" % [data.name, Enchant.ROMAN[level - 1], Enchant.value_text(id, level), owned], Vector2(14, 8), 20, Color.WHITE)
		var can := _ready_for(id) and have < level
		_label(row, "%d%%   %s" % [roundi(_chance() * 100), _needs(_parts(id))], Vector2(14, 42), 14, Color("7dff8a") if can else Color("8a8f9c"))
		if have >= level:
			_action(row, "Owned", false, _fill)
		elif have == 0 and ench.size() >= Enchant.slots(lv):
			_action(row, "Replace  %dg" % Enchant.FEE[level - 1], can, func():
				replacing = id
				_fill())
		else:
			_action(row, "Enchant  %dg" % Enchant.FEE[level - 1], can, _enchant.bind(id, ""))


func _parts(id: String) -> Dictionary:
	var mats := Enchant.materials(id, level)
	var count: int = Enchant.MATERIAL_COUNT[level - 1]
	var parts := {Enchant.SCROLLS[level - 1]: 1, mats[0]: count, mats[1]: count}
	if star:  # puwedeng Star Gem din ang gem ng Enchant III, kaya idinadagdag
		parts[Enchant.STAR] = parts.get(Enchant.STAR, 0) + 1
	return parts


func _ready_for(id: String) -> bool:
	return not _missing(_parts(id)) and battle.gold >= Enchant.FEE[level - 1]


func _chance() -> float:
	return minf(Enchant.CHANCE[level - 1] + (Enchant.STAR_BONUS if star else 0.0), 1.0)


# Ubos ang materials at gold, success man o palpak; ligtas ang gear at dating enchant.
func _enchant(id: String, old: String) -> void:
	if not _ready_for(id):
		return
	var info: Dictionary = battle.worn.get(picked, {}).duplicate(true)
	var ench: Dictionary = info.get("ench", {})
	if ench.get(id, 0) >= level:
		return
	_take(_parts(id))
	battle.gold -= Enchant.FEE[level - 1]
	replacing = ""
	if randf() < _chance():
		ench.erase(old)
		ench[id] = level
		info.merge({"lv": 1, "ref": 0})
		info.ench = ench
		battle.worn[picked] = info
		message = "Success! %s %s added" % [Enchant.LIST[id].name, Enchant.ROMAN[level - 1]]
	else:
		message = "Failed. The materials are gone, your gear is safe"
	_done()

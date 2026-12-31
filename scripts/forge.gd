# FILE: forge.gd
# PURPOSE: Forge window: raw -> Ingot / Prism / Cut Gem, tapos Weapon Core at Armor Core. Libre sa Miner. Dito rin ang Refine at Upgrade ng suot na gear.
# DEPENDS: battle.gd, mine_data.gd, gear.gd, item_data.gd, hud_style.gd
# VERSION: v2 | 2026-12-31 | Refine at Upgrade tab
extends ColorRect

const MineData := preload("res://scripts/mine_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const Gear := preload("res://scripts/gear.gd")
const ItemData := preload("res://scripts/item_data.gd")
const TABS := ["Ingot", "Prism", "Cut Gem", "Cores", "Refine", "Upgrade", "Set"]
const GearSets := preload("res://scripts/gear_sets.gd")

var battle: Node
var tab := 0
var message := ""
var window := Panel.new()
var scroll_at := 0
var set_slot := ""  # pinapalitan ang set; "" = listahan ng suot


func _ready() -> void:
	color = Color(0, 0, 0, 0.6)  # harang para hindi mapindot ang nasa likod
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	window.size = Vector2(1000, 640)
	window.position = (get_viewport_rect().size - window.size) / 2
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18263d")
	style.border_color = Color("d9c08a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	window.add_theme_stylebox_override("panel", style)
	add_child(window)
	_fill()


func _is_miner() -> bool:
	return true  # lahat ng player ay Miner na, kaya libre ang Forge; false = may bayad ulit


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Forge", Vector2(32, 16), 32, Color("d9c08a"))
	var note := "Miner: forging is free" if _is_miner() else "Blacksmith: pays gold    You have %d g" % battle.gold
	_label(window, note, Vector2(160, 26), 19, Color("7dff8a") if _is_miner() else Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(func():
		queue_free())
	for i in TABS.size():
		_button(window, TABS[i], Rect2(32 + i * 134, 80, 128, 52), Color("3f6fa8") if i == tab else Color("2b3045")).pressed.connect(func():
			tab = i
			scroll_at = 0
			message = ""
			set_slot = ""
			_fill())
	var list := _list(Vector2(32, 146), Vector2(940, 448))
	if tab == 6:
		_set_rows(list)
		return
	if tab >= 4:
		var shown := 0
		for slot: String in Gear.SLOTS:
			if battle.equip.has(slot):
				_gear_row(list, slot, tab == 4)
				shown += 1
		if shown == 0:
			_label(_box(list), "Wear a gear first.", Vector2(14, 24), 20, Color("9fb0c8"))
		return
	for tier in MineData.TIERS.size():
		if tab < 3:
			var raw: String = MineData.TIERS[tier][tab + 1][0]
			_row(list, MineData.refined(tier, tab), {raw: MineData.REFINE}, MineData.REFINE_FEE * (tier + 1))
		else:
			for side in 2:  # 0 = Weapon Core, 1 = Armor Core
				var parts := {}
				for kind in 3:
					parts[MineData.refined(tier, kind)] = MineData.CORE_PARTS[side][kind]
				_row(list, MineData.core(tier, side), parts, MineData.CORE_FEE * (tier + 1), "Weapon" if side == 0 else "Armor")


# Set tab: pumili ng suot na gear, tapos ng bagong set.
func _set_rows(list: Control) -> void:
	if set_slot == "":
		var shown := 0
		for slot: String in GearSets.PIECES:
			if not battle.equip.has(slot):
				continue
			var info: Dictionary = battle.worn.get(slot, {})
			var level: int = info.get("lv", 1)
			var row := _box(list)
			_label(row, "%s   %s" % [Gear.text(slot, battle.equip[slot], info), Gear.rarity(level)], Vector2(14, 8), 20, Gear.color(level))
			var note := "No set yet"
			if info.has("set"):
				note = "%s Set: %s" % [info["set"], GearSets.focus_of(battle.id, info["set"])]
			_label(row, note, Vector2(14, 42), 15, Color("9fb0c8"))
			_action(row, "Change Set", true, func():
				set_slot = slot
				scroll_at = 0
				_fill())
			shown += 1
		if shown == 0:
			_label(_box(list), "Wear a gear first.", Vector2(14, 24), 20, Color("9fb0c8"))
		return
	var current: Dictionary = battle.worn.get(set_slot, {})
	var price := 0 if _is_miner() else GearSets.SET_FEE * (Gear.tier(current.get("lv", 1)) + 1)
	for n in GearSets.FOCUS.size():
		var set_name: String = GearSets.NAMES[battle.id][n]
		var row := _box(list)
		_label(row, "%s Set" % set_name, Vector2(14, 8), 20, Color.WHITE)
		_label(row, GearSets.FOCUS[n], Vector2(14, 42), 15, Color("9fb0c8"))
		var mine: bool = current.get("set", "") == set_name
		var label := "Current" if mine else ("Choose" if price == 0 else "Choose  %dg" % price)
		_action(row, label, not mine and battle.gold >= price, _set_to.bind(set_name, price))


func _set_to(set_name: String, price: int) -> void:
	if battle.gold < price or not battle.equip.has(set_slot):
		return
	battle.gold -= price
	var info: Dictionary = battle.worn.get(set_slot, {}).duplicate(true)
	info["set"] = set_name
	battle.worn[set_slot] = info
	message = "Now wearing %s" % Gear.full_name(battle.equip[set_slot], info)
	set_slot = ""
	scroll_at = 0
	_done()


# Listahang naka-scroll; naaalala ang puwesto kapag binuo ulit.
func _list(at: Vector2, area: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = at
	scroll.size = area
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	scroll.set_deferred("scroll_vertical", scroll_at)
	scroll.get_v_scroll_bar().value_changed.connect(func(value): scroll_at = int(value))
	return list


func _box(list: Control) -> Panel:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(920, 74)
	row.mouse_filter = MOUSE_FILTER_PASS  # para ma-swipe
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101a2b")
	style.set_corner_radius_all(10)
	row.add_theme_stylebox_override("panel", style)
	list.add_child(row)
	return row


func _action(row: Control, text: String, can: bool, action: Callable) -> void:
	var button := _button(row, text, Rect2(736, 10, 170, 54), Color("2f8a4a") if can else Color("5a6072"))
	button.mouse_filter = MOUSE_FILTER_PASS
	button.disabled = not can
	button.modulate.a = 1.0 if can else 0.5
	button.pressed.connect(action)


func _missing(parts: Dictionary) -> bool:
	for part: String in parts:
		if battle.loot.get(part, 0) < parts[part]:
			return true
	return false


func _needs(parts: Dictionary) -> String:
	var needs := PackedStringArray()
	for part: String in parts:
		needs.append("%s %d/%d" % [part, battle.loot.get(part, 0), parts[part]])
	return ",  ".join(needs)


func _take(parts: Dictionary) -> void:
	for part: String in parts:
		battle.loot[part] -= parts[part]
		if battle.loot[part] <= 0:
			battle.loot.erase(part)


# Extra gear na kapareho ng slot: ang pinakamababa ang gagamitin; {} kung wala.
func _spare(slot: String) -> Dictionary:
	var best := {}
	for entry: Dictionary in battle.bag:
		if entry.slot == slot and (best.is_empty() or _worth(entry) < _worth(best)):
			best = entry
	return best


func _worth(entry: Dictionary) -> int:
	return entry.get("ench", {}).size() * 1000000 + entry.get("lv", 1) * 1000 + entry.get("ref", 0) * 2 + (1 if entry.has("set") else 0)


func _gear_row(list: Control, slot: String, refining: bool) -> void:
	var item: String = battle.equip[slot]
	var info: Dictionary = battle.worn.get(slot, {})
	var level: int = info.get("lv", 1)
	var refine: int = info.get("ref", 0)
	var most := Gear.max_refine(level)
	var row := _box(list)
	_label(row, "%s   %s" % [Gear.text(slot, item, info), Gear.rarity(level)], Vector2(14, 8), 20, Gear.color(level))
	var note := ""
	var can := false
	var label := ""
	var action: Callable
	if refining:
		var parts := {"Upgrade Stone": 1, MineData.TIERS[Gear.tier(level)][1][0]: 2}
		var price := 0 if _is_miner() else Gear.REFINE_FEE * (Gear.tier(level) + 1)
		if level < Gear.REFINE_FROM:
			note = "Refine opens at gear Lv %d" % Gear.REFINE_FROM
		elif refine >= most:
			note = "Max refine for Lv %d (+%d)" % [level, most]
		else:
			note = "%d%%   %s" % [roundi(Gear.chance(level, refine) * 100), _needs(parts)]
			can = not _missing(parts) and battle.gold >= price
		label = "Refine" if price == 0 else "Refine  %dg" % price
		action = _refine.bind(slot, parts, price)
	else:
		var side := 0 if Gear.is_weapon(slot, item) else 1
		var parts := {MineData.core(Gear.tier(level), side): 1}
		var price := 0 if _is_miner() else Gear.UPGRADE_FEE * (Gear.tier(level) + 1)
		var need := level * Gear.PLAYER_STEP
		if level >= Gear.MAX_LEVEL:
			note = "Max gear level"
		elif battle.level < need:
			note = "Needs player Lv %d" % need
		elif refine < most:
			note = "Refine to +%d first" % most
		else:
			note = _needs(parts)
			can = not _missing(parts) and battle.gold >= price
			if level >= Gear.REFINE_FROM:  # kailangan din ng extra gear
				var have := not _spare(slot).is_empty()
				note += ",  extra %s %d/1" % [ItemData.label(item), 1 if have else 0]
				can = can and have
		label = "Upgrade" if price == 0 else "Upgrade  %dg" % price
		action = _upgrade.bind(slot, parts, price)
	_label(row, note, Vector2(14, 42), 15, Color("7dff8a") if can else Color("8a8f9c"))
	_action(row, label, can, action)


func _refine(slot: String, parts: Dictionary, price: int) -> void:
	if _missing(parts) or battle.gold < price:
		return
	var info: Dictionary = battle.worn.get(slot, {})
	var level: int = info.get("lv", 1)
	var refine: int = info.get("ref", 0)
	if refine >= Gear.max_refine(level):
		return
	_take(parts)
	battle.gold -= price
	var odds := Gear.chance(level, refine)
	if randf() < odds:
		refine += 1
		message = "Success! +%d" % refine
	elif odds < 0.5:  # huling 3: bawas 1, pero hindi bababa sa max ng dating level
		refine = maxi(refine - 1, Gear.max_refine(level - 1))
		message = "Failed. Refine is now +%d" % refine
	else:
		message = "Failed. Refine stays +%d" % refine
	_keep(slot, level, refine)
	_done()


func _upgrade(slot: String, parts: Dictionary, price: int) -> void:
	if _missing(parts) or battle.gold < price:
		return
	var info: Dictionary = battle.worn.get(slot, {})
	var level: int = info.get("lv", 1)
	var refine: int = info.get("ref", 0)
	if level >= Gear.MAX_LEVEL or battle.level < level * Gear.PLAYER_STEP or refine < Gear.max_refine(level):
		return
	if level >= Gear.REFINE_FROM:
		var spare := _spare(slot)
		if spare.is_empty():
			return
		battle.bag.erase(spare)
	_take(parts)
	battle.gold -= price
	_keep(slot, level + 1, refine)
	message = "Upgraded to Lv %d (%s)" % [level + 1, Gear.rarity(level + 1)]
	_done()


# Bagong level at refine; nananatili ang enchants.
func _keep(slot: String, level: int, refine: int) -> void:
	var info: Dictionary = battle.worn.get(slot, {}).duplicate(true)
	info.merge({"lv": level, "ref": refine}, true)
	battle.worn[slot] = info


func _done() -> void:
	battle.refresh_gear()  # bagong stats, at save
	battle._refresh()
	_fill()


# Isang recipe: pangalan, kailangan (mayroon/kailangan), at button.
func _row(list: Control, item: String, parts: Dictionary, fee: int, side := "") -> void:
	var row := Panel.new()
	row.custom_minimum_size = Vector2(920, 74)
	row.mouse_filter = MOUSE_FILTER_PASS  # para ma-swipe
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101a2b")
	style.set_corner_radius_all(10)
	row.add_theme_stylebox_override("panel", style)
	list.add_child(row)
	var needs := PackedStringArray()
	var enough := true
	for part: String in parts:
		var have: int = battle.loot.get(part, 0)
		needs.append("%s %d/%d" % [part, have, parts[part]])
		enough = enough and have >= parts[part]
	var price := 0 if _is_miner() else fee
	_label(row, "%s%s   (x%d owned)" % [item, "  [%s]" % side if side else "", battle.loot.get(item, 0)], Vector2(14, 8), 20, Color.WHITE)
	_label(row, ",  ".join(needs), Vector2(14, 42), 15, Color("7dff8a") if enough else Color("8a8f9c"))
	var can: bool = enough and battle.gold >= price
	var button := _button(row, "Forge" if price == 0 else "Forge  %dg" % price, Rect2(736, 10, 170, 54), Color("2f8a4a") if can else Color("5a6072"))
	button.mouse_filter = MOUSE_FILTER_PASS
	button.disabled = not can
	button.modulate.a = 1.0 if can else 0.5
	button.pressed.connect(_make.bind(item, parts, price))


func _make(item: String, parts: Dictionary, price: int) -> void:
	if battle.gold < price:
		return
	for part: String in parts:
		if battle.loot.get(part, 0) < parts[part]:
			return
	var before: Dictionary = battle.loot.duplicate()
	for part: String in parts:
		battle.loot[part] -= parts[part]
		if battle.loot[part] <= 0:
			battle.loot.erase(part)
	if battle.add_item(item, 1) == 0:  # walang puwesto: ibalik ang materials
		battle.loot = before
		message = "Gem & Ore bag is full!"
	else:
		battle.gold -= price
		message = "You forged 1 %s" % item
		battle._refresh()
		battle._store()
	_fill()


func _label(parent: Control, text: String, at: Vector2, font_size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)


func _button(parent: Control, text: String, rect: Rect2, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	HudStyle.paint(button, tint)
	button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	parent.add_child(button)
	return button

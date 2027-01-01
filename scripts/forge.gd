# FILE: forge.gd
# PURPOSE: Forge window: raw -> Ingot / Prism / Cut Gem, tapos Weapon Core at Armor Core. Libre sa Miner. Dito rin ang Refine at Upgrade ng suot na gear.
# DEPENDS: battle.gd, mine_data.gd, gear.gd, item_data.gd, hud_style.gd
# VERSION: v2 | 2026-12-31 | Refine at Upgrade tab
extends ColorRect

const MineData := preload("res://scripts/mine_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const MobTrinkets := preload("res://scripts/mob_trinkets.gd")
const Gear := preload("res://scripts/gear.gd")
const ItemData := preload("res://scripts/item_data.gd")
const FishData := preload("res://scripts/fish_data.gd")
const HerbData := preload("res://scripts/herb_data.gd")
const Loot := preload("res://scripts/loot.gd")
const TABS := ["Ingot", "Prism", "Cut Gem", "Cores", "Refine", "Upgrade", "Set", "Repair"]
const GearSets := preload("res://scripts/gear_sets.gd")
const CharmData := preload("res://scripts/charm_data.gd")
const SPLIT_BOTTOM := 596.0  # ibabang gilid ng detalye at slots

var battle: Node
var tab := 0
var message := ""
var window := Panel.new()
var scroll_at := 0
var chosen := 0  # napiling slot sa kanan
var grid_at := 0  # scroll ng mga slot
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
		_button(window, TABS[i], Rect2(32 + i * 118, 80, 112, 52), Color("3f6fa8") if i == tab else Color("2b3045")).pressed.connect(func():
			tab = i
			_reset()
			message = ""
			set_slot = ""
			_fill())
	if tab == 7:
		_repair_view()
	elif tab == 6:
		_set_view()
	elif tab >= 4:
		_gear_view(tab == 4)
	else:
		_craft_view()


# Ingot, Prism, Cut Gem, at Cores.
func _craft_view() -> void:
	var recipes := []
	for tier in MineData.TIERS.size():
		var tint := Color(Gear.RARITIES[tier][1])
		if tab < 3:
			var raw: String = MineData.TIERS[tier][tab + 1][0]
			recipes.append({"name": MineData.refined(tier, tab), "parts": {raw: MineData.REFINE},
				"fee": MineData.REFINE_FEE * (tier + 1), "kind": "Refined material", "tint": tint})
		else:
			for side in 2:  # 0 = Weapon Core, 1 = Armor Core
				var parts := {}
				for part in 3:
					parts[MineData.refined(tier, part)] = MineData.CORE_PARTS[side][part]
				recipes.append({"name": MineData.core(tier, side), "parts": parts, "fee": MineData.CORE_FEE * (tier + 1),
					"kind": "Weapon Core" if side == 0 else "Armor Core", "tint": tint})
	var entries := []
	for recipe: Dictionary in recipes:
		entries.append({"name": recipe.name, "badge": "x%d" % battle.loot.get(recipe.name, 0), "can": not _missing(recipe.parts)})
	_split(entries, 146.0, func(n: int) -> Dictionary:
		var recipe: Dictionary = recipes[n]
		var price: int = 0 if _is_miner() else recipe.fee
		var can: bool = not _missing(recipe.parts) and battle.gold >= price
		return {"name": recipe.name, "tint": recipe.tint, "parts": recipe.parts, "gold": price,
			"lines": [[recipe.kind, Color("9fb0c8")], ["Owned: %d" % battle.loot.get(recipe.name, 0), Color.WHITE]],
			"buttons": [["Forge" if price == 0 else "Forge  %dg" % price, can, _make.bind(recipe.name, recipe.parts, price)]]})


# Mga suot na gear bilang slot. "pieces" = puwedeng slot.
func _worn_slots(pieces: Array) -> Array:
	return pieces.filter(func(slot): return battle.equip.has(slot))


func _gear_entry(slot: String) -> Dictionary:
	var info: Dictionary = battle.worn.get(slot, {})
	return {"name": Gear.full_name(battle.equip[slot], info), "art": ItemData.label(battle.equip[slot]),
		"badge": "Lv%d +%d" % [info.get("lv", 1), info.get("ref", 0)]}


# Refine at Upgrade.
func _gear_view(refining: bool) -> void:
	var slots := _worn_slots(Gear.SLOTS)
	if slots.is_empty():
		_notice("Wear a gear first.", 146.0)
		return
	var entries := []
	for slot: String in slots:
		var entry := _gear_entry(slot)
		entry["can"] = _gear_state(slot, refining).buttons[0][1]
		entries.append(entry)
	_split(entries, 146.0, func(n: int) -> Dictionary: return _gear_state(slots[n], refining))


# Repair tab: ayusin ang isa o lahat ng suot (gold).
func _repair_view() -> void:
	var slots := _worn_slots(Gear.SLOTS)
	if slots.is_empty():
		_notice("Wear a gear first.", 146.0)
		return
	var entries := []
	var total := 0
	for slot: String in slots:
		var info: Dictionary = battle.worn.get(slot, {})
		var entry := _gear_entry(slot)
		entry["badge"] = "%d%%" % Gear.durability(info)
		entry["can"] = Gear.durability(info) < Gear.DUR_MAX
		entries.append(entry)
		total += Gear.repair_cost(info)
	_split(entries, 146.0, func(n: int) -> Dictionary:
		var slot: String = slots[n]
		var info: Dictionary = battle.worn.get(slot, {})
		var level: int = info.get("lv", 1)
		var price := Gear.repair_cost(info)
		var lines := [[Gear.rarity(level), Gear.color(level)], ["Durability %d/%d" % [Gear.durability(info), Gear.DUR_MAX], Color.WHITE]]
		if Gear.durability(info) <= 0:
			lines.append(["Broken: this gear gives half stats", Color("ff8a8a")])
		return {"name": Gear.text(slot, battle.equip[slot], info), "art": ItemData.label(battle.equip[slot]), "tint": Gear.color(level),
			"lines": lines, "gold": price,
			"buttons": [["Repair" if price == 0 else "Repair  %dg" % price, price > 0 and battle.gold >= price, _repair.bind([slot])],
				["All" if total == 0 else "All  %dg" % total, total > 0 and battle.gold >= total, _repair.bind(slots)]]})


func _repair(slots: Array) -> void:
	var price := 0
	for slot: String in slots:
		price += Gear.repair_cost(battle.worn.get(slot, {}))
	if price <= 0 or battle.gold < price:
		return
	battle.gold -= price
	for slot: String in slots:
		if battle.worn.has(slot):
			battle.worn[slot].erase("dur")
	message = "Repaired"
	_done()


# Set tab: pumili ng suot na gear, tapos ng bagong set.
func _set_view() -> void:
	if set_slot == "":
		var slots := _worn_slots(GearSets.PIECES)
		if slots.is_empty():
			_notice("Wear a gear first.", 146.0)
			return
		_split(slots.map(_gear_entry), 146.0, func(n: int) -> Dictionary:
			var slot: String = slots[n]
			var info: Dictionary = battle.worn.get(slot, {})
			var level: int = info.get("lv", 1)
			var note := "No set yet"
			if info.has("set"):
				note = "%s Set: %s" % [info["set"], GearSets.focus_of(battle.id, info["set"])]
			return {"name": Gear.text(slot, battle.equip[slot], info), "art": ItemData.label(battle.equip[slot]), "tint": Gear.color(level),
				"lines": [[Gear.rarity(level), Gear.color(level)], [note, Color.WHITE]],
				"buttons": [["Change Set", true, _open_set.bind(slot)]]})
		return
	var current: Dictionary = battle.worn.get(set_slot, {})
	var tier := Gear.tier(current.get("lv", 1))
	var price := 0 if _is_miner() else GearSets.SET_FEE * (tier + 1)
	var entries := []
	for n in GearSets.FOCUS.size():
		entries.append({"name": "%s Set" % GearSets.NAMES[battle.id][n], "can": not _missing(set_parts(n, tier)),
			"badge": "Now" if current.get("set", "") == GearSets.NAMES[battle.id][n] else ""})
	_split(entries, 146.0, func(n: int) -> Dictionary:
		var set_name: String = GearSets.NAMES[battle.id][n]
		var parts := set_parts(n, tier)
		var mine: bool = current.get("set", "") == set_name
		var label := "Current" if mine else ("Choose" if price == 0 else "Choose  %dg" % price)
		return {"name": "%s Set" % set_name, "tint": Color("d9c08a"), "parts": parts, "gold": price,
			"lines": [["Focus: %s" % GearSets.FOCUS[n], Color.WHITE]],
			"buttons": [["Back", true, _open_set.bind(""), Color("3f6fa8")],
				[label, not mine and battle.gold >= price and not _missing(parts), _set_to.bind(set_name, price)]]})


# "" = balik sa listahan ng suot.
func _open_set(slot: String) -> void:
	set_slot = slot
	_reset()
	_fill()


func _level_charm(slot: String) -> void:
	var info: Dictionary = battle.worn.get(slot, {}).duplicate(true)
	var level: int = info.get("lv", 1)
	var parts := CharmData.parts(level)
	var price := CharmData.price(level)
	if not battle.equip.has(slot) or level >= CharmData.MAX_LEVEL or _missing(parts) or battle.gold < price:
		return
	_take(parts)
	battle.gold -= price
	info["lv"] = level + 1
	battle.worn[slot] = info
	message = "%s is now Lv %d" % [battle.equip[slot], level + 1]
	_done()


# Herb ng focus ng set (30 herbs bawat tier = 30 focus) at 1 Ingot ng tier ng gear.
func set_parts(n: int, tier: int) -> Dictionary:
	return {HerbData.HERBS[tier][n]: 2, MineData.refined(tier, MineData.ORE): 1}


func _set_to(set_name: String, price: int) -> void:
	if battle.gold < price or not battle.equip.has(set_slot):
		return
	var info: Dictionary = battle.worn.get(set_slot, {}).duplicate(true)
	var parts := set_parts(GearSets.NAMES[battle.id].find(set_name), Gear.tier(info.get("lv", 1)))
	if _missing(parts):
		return
	_take(parts)
	battle.gold -= price
	info["set"] = set_name
	battle.worn[set_slot] = info
	message = "Now wearing %s" % Gear.full_name(battle.equip[set_slot], info)
	set_slot = ""
	_reset()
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
		if _have(part) < parts[part]:
			return true
	return false


func _needs(parts: Dictionary) -> String:
	var needs := PackedStringArray()
	for part: String in parts:
		needs.append("%s %d/%d" % [part, _have(part), parts[part]])
	return ",  ".join(needs)


func _take(parts: Dictionary) -> void:
	for part: String in parts:
		var left: int = parts[part]
		for item: String in _group(part):
			var used := mini(left, battle.loot.get(item, 0))
			if used <= 0:
				continue
			left -= used
			battle.loot[item] -= used
			if battle.loot[item] <= 0:
				battle.loot.erase(item)


# Mga item na tinatanggap ng isang bahagi ng recipe.
func _group(part: String) -> Array:
	if not part.begins_with("Any "):
		return [part]
	if part == Gear.TRINKET:  # sariling drop ng mob sa Continent 8-33
		var trinkets := []
		for mob: String in MobTrinkets.OWN:
			trinkets.append_array(MobTrinkets.OWN[mob])
		return trinkets
	if part == CharmData.TROPHY:  # hindi kasama ang Essence, Soul Crystal, at Sigil
		var found := []
		for ending in ["Core", "Heart", "Grand Fang", "Grand Hide"]:
			found.append_array(_group("Any Boss " + ending))
		return found
	var words := part.split(" ")  # "Any <rarity> Fish/Herb", o drop ng boss ("Any Boss Soul Crystal", "Any Elemental Sigil")
	if words[1] in ["Boss", "Elemental"]:
		var ending := " Elemental Sigil" if words[1] == "Elemental" else " " + part.trim_prefix("Any Boss ")
		var names := Loot.ITEMS.map(func(item): return item[0])
		# boss lang ang may "<pangalan> Sigil", kaya hindi nasasama ang drop ng karaniwang mob
		return names.filter(func(item): return item.ends_with(ending) and names.has(item.trim_suffix(ending) + " Sigil"))
	for tier in MineData.TIERS.size():
		if MineData.TIERS[tier][0] == words[1]:
			return HerbData.HERBS[tier] if words[2] == "Herb" else [MineData.TIERS[tier][MineData.FISH + 1][0]] + FishData.FISH[tier]
	return []


func _have(part: String) -> int:
	var total := 0
	for item: String in _group(part):
		total += battle.loot.get(item, 0)
	return total


# Extra gear na kapareho ng slot: ang pinakamababa ang gagamitin; {} kung wala.
func _spare(slot: String) -> Dictionary:
	var best := {}
	for entry: Dictionary in battle.bag:
		if entry.slot == slot and (best.is_empty() or _worth(entry) < _worth(best)):
			best = entry
	return best


func _worth(entry: Dictionary) -> int:
	return entry.get("ench", {}).size() * 1000000 + entry.get("lv", 1) * 1000 + entry.get("ref", 0) * 2 + (1 if entry.has("set") else 0)


# Detalye, kailangan, at button ng Refine o Upgrade ng isang suot na gear.
func _gear_state(slot: String, refining: bool) -> Dictionary:
	var item: String = battle.equip[slot]
	var info: Dictionary = battle.worn.get(slot, {})
	var level: int = info.get("lv", 1)
	var refine: int = info.get("ref", 0)
	var most := Gear.max_refine(level)
	var note := ""
	var can := false
	var label := ""
	var action: Callable
	var parts := {}
	var extra := []  # kailangan na hindi galing sa loot: [pangalan, mayroon, kailangan]
	var price := 0
	var lines := [[Gear.rarity(level), Gear.color(level)], ["Refine +%d of +%d" % [refine, most], Color.WHITE]]
	if refining:
		var cost := {"Upgrade Stone": 1, MineData.TIERS[Gear.tier(level)][1][0]: 2}
		price = 0 if _is_miner() else Gear.REFINE_FEE * (Gear.tier(level) + 1)
		if level < Gear.REFINE_FROM:
			note = "Refine opens at gear Lv %d" % Gear.REFINE_FROM
		elif refine >= most:
			note = "Max refine for Lv %d (+%d)" % [level, most]
		else:
			parts = cost
			lines.append(["Success chance: %d%%" % roundi(Gear.chance(level, refine) * 100), Color("7dff8a")])
			can = not _missing(cost) and battle.gold >= price
		label = "Refine" if price == 0 else "Refine  %dg" % price
		action = _refine.bind(slot, cost, price)
	else:
		var side := 0 if Gear.is_weapon(slot, item) else 1
		var cost := {MineData.core(Gear.tier(level), side): 1}
		price = 0 if _is_miner() else Gear.UPGRADE_FEE * (Gear.tier(level) + 1)
		var need := level * Gear.PLAYER_STEP
		if level >= Gear.REFINE_FROM:  # Lv 5 pataas: abot na ng player ang Continent 8
			cost[Gear.TRINKET] = (level - Gear.REFINE_FROM + 1) * Gear.TRINKET_STEP
		if level >= Gear.MAX_LEVEL:
			note = "Max gear level"
		elif battle.level < need:
			note = "Needs player Lv %d" % need
		elif refine < most:
			note = "Refine to +%d first" % most
		else:
			parts = cost
			can = not _missing(cost) and battle.gold >= price
			if level >= Gear.REFINE_FROM:  # kailangan din ng extra gear
				var have := not _spare(slot).is_empty()
				extra.append(["Extra %s" % ItemData.label(item), 1 if have else 0, 1])
				can = can and have
		label = "Upgrade" if price == 0 else "Upgrade  %dg" % price
		action = _upgrade.bind(slot, cost, price)
	if note != "":
		lines.append([note, Color("ffd84a")])
	return {"name": Gear.text(slot, item, info), "art": ItemData.label(item), "tint": Gear.color(level), "lines": lines,
		"parts": parts, "extra": extra, "gold": price if not parts.is_empty() else 0, "buttons": [[label, can, action]]}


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


# ===== Split layout: detalye sa kaliwa, mga slot sa kanan =====
func _reset() -> void:
	chosen = 0
	grid_at = 0
	scroll_at = 0


func _pick_cell(n: int) -> void:
	chosen = n
	message = ""
	_fill()


# "entries" = mga slot; "info_of" = detalye ng napiling slot.
func _split(entries: Array, top: float, info_of: Callable) -> void:
	chosen = clampi(chosen, 0, maxi(entries.size() - 1, 0))
	_detail(window, Rect2(32, top, 340, SPLIT_BOTTOM - top), info_of.call(chosen))
	_grid(window, Rect2(388, top, 580, SPLIT_BOTTOM - top), entries)


func _notice(text: String, top: float) -> void:
	var box := _panel(window, Rect2(32, top, 936, SPLIT_BOTTOM - top), Color("101a2b"))
	_text_in(box, text, Rect2(20, 20, 896, 80), 20, Color("9fb0c8"))


# Larawan sa assets/items (filename = pangalan ng item); null kung wala pa.
func _art(item: String) -> Texture2D:
	var path := "res://assets/items/%s.png" % item.to_snake_case()
	if ResourceLoader.exists(path):
		return HudStyle.art(path)
	for kind: String in ["HP Potion", "SP Potion"]:
		if item.ends_with(kind):
			return HudStyle.art("res://assets/items/%s.png" % kind.to_snake_case())
	return null


func _panel(parent: Control, rect: Rect2, fill: Color, edge := Color.TRANSPARENT, border := 2) -> Panel:
	var box := Panel.new()
	box.position = rect.position
	box.size = rect.size
	box.mouse_filter = MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(10)
	if edge.a > 0:
		style.border_color = edge
		style.set_border_width_all(border)
	box.add_theme_stylebox_override("panel", style)
	parent.add_child(box)
	return box


# Label na may sukat; bumabalot kapag mahaba.
func _text_in(parent: Control, text: String, rect: Rect2, font_size: int, tint: Color, centered := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label


# PNG ng item; kung wala pa, unang letra ng pangalan.
func _picture(parent: Control, rect: Rect2, entry: Dictionary, edge: Color, border := 2) -> void:
	var box := _panel(parent, rect, Color("223352"), edge, border)
	var texture := _art(entry.get("art", entry.name))
	if texture:
		var image := TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = MOUSE_FILTER_IGNORE
		box.add_child(image)
		image.position = Vector2(6, 6)
		image.size = rect.size - Vector2(12, 12)
		return
	var initials := ""
	for word: String in entry.name.split(" ", false).slice(0, 2):
		initials += word.left(1)
	_text_in(box, initials, Rect2(Vector2.ZERO, rect.size), int(rect.size.y / 3.0), Color("c9d3e6"), true)


# Mga slot: {"name", "art"?, "badge"?, "can"?}
func _grid(parent: Control, area: Rect2, entries: Array, columns := 5) -> void:
	var scroll := ScrollContainer.new()
	scroll.position = area.position
	scroll.size = area.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(grid)
	var side := floorf((area.size.x - 10.0 - (columns - 1) * 10.0) / columns)  # 10 = scrollbar
	for n in entries.size():
		var entry: Dictionary = entries[n]
		var cell := Button.new()
		cell.custom_minimum_size = Vector2(side, side + 24)
		cell.focus_mode = Control.FOCUS_NONE
		cell.mouse_filter = MOUSE_FILTER_PASS  # para ma-swipe
		for state in ["normal", "hover", "pressed", "focus"]:
			cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		grid.add_child(cell)
		var on := n == chosen
		_picture(cell, Rect2(0, 0, side, side), entry, Color("d9c08a") if on else Color("3a4866"), 4 if on else 2)
		if entry.get("badge", "") != "":
			var badge := _text_in(cell, entry.badge, Rect2(4, side - 24, side - 10, 20), 13, Color.WHITE)
			badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			badge.add_theme_constant_override("outline_size", 6)
			badge.add_theme_color_override("font_outline_color", Color.BLACK)
		if entry.get("can", false):  # berdeng tuldok = kumpleto ang kailangan
			_panel(cell, Rect2(side - 18, 6, 12, 12), Color("7dff8a"))
		var title := Label.new()
		title.text = entry.name
		title.clip_text = true
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 12)
		cell.add_child(title)
		title.position = Vector2(0, side + 2)
		title.size = Vector2(side, 20)
		cell.pressed.connect(_pick_cell.bind(n))
	scroll.set_deferred("scroll_vertical", grid_at)
	scroll.get_v_scroll_bar().value_changed.connect(func(value): grid_at = int(value))


# {"name", "tint", "art"?, "lines": [[text, kulay]], "parts"?, "extra"?, "gold"?, "buttons"?: [[text, puwede, aksyon, kulay?]]}
func _detail(parent: Control, area: Rect2, info: Dictionary) -> void:
	var box := _panel(parent, area, Color("101a2b"))
	_picture(box, Rect2(14, 12, 92, 92), info, info.tint)
	_text_in(box, info.name, Rect2(118, 12, area.size.x - 130, 92), 20, info.tint)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	scroll.position = Vector2(14, 112)
	scroll.size = Vector2(area.size.x - 28, area.size.y - 112 - 70)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 2)
	scroll.add_child(body)
	var width := area.size.x - 40
	for line: Array in info.get("lines", []):
		_body_line(body, line[0], line[1], width)
	var needs := []
	var parts: Dictionary = info.get("parts", {})
	for part: String in parts:
		needs.append([part, _have(part), parts[part]])
	needs.append_array(info.get("extra", []))
	if info.get("gold", 0) > 0:
		needs.append(["Gold", battle.gold, info.gold])
	if not needs.is_empty():
		_body_line(body, "Requirements", Color("d9c08a"), width)
	for need: Array in needs:
		var row := HBoxContainer.new()
		body.add_child(row)
		_body_line(row, need[0], Color.WHITE, width - 100)
		var count := Label.new()
		count.text = "%d/%d" % [need[1], need[2]]
		count.custom_minimum_size.x = 92
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.add_theme_font_size_override("font_size", 15)
		count.add_theme_color_override("font_color", Color("7dff8a") if need[1] >= need[2] else Color("ff8a8a"))
		row.add_child(count)
	var buttons: Array = info.get("buttons", [])
	for n in buttons.size():
		var spec: Array = buttons[n]
		var wide := (area.size.x - 28 - (buttons.size() - 1) * 10) / buttons.size()
		var tint: Color = spec[3] if spec.size() > 3 else Color("2f8a4a")
		var button := _button(box, spec[0], Rect2(14 + n * (wide + 10), area.size.y - 62, wide, 48), tint if spec[1] else Color("5a6072"))
		button.disabled = not spec[1]
		button.modulate.a = 1.0 if spec[1] else 0.5
		button.pressed.connect(spec[2])


func _body_line(parent: Control, text: String, tint: Color, width: float) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)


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

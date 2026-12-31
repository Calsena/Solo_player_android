# FILE: market.gd
# PURPOSE: Market sa loob ng castle. Players ang magbebenta ng raw materials (kapag may online na); junk lang ang binibili ng NPC.
# DEPENDS: battle.gd, mob_drops.gd, forge.gd
# VERSION: v2 | 2026-12-31 | tinanggal ang tinda ng NPC
extends "res://scripts/forge.gd"

const MobDrops := preload("res://scripts/mob_drops.gd")
const BossDrops := preload("res://scripts/boss_drops.gd")
const JUNK_PRICE := 10  # gold bawat junk

const TABS_HERE := ["Player Market", "Sell Junk"]
const KINDS := ["All", "Ore", "Gem", "Crystal", "Fish", "Herb", "Crop", "Drops"]
const SORTS := ["Cheapest", "Most expensive", "Name A-Z"]

var search := ""
var rarity_at := 0  # 0 = lahat, 1.. = tier + 1
var sort_at := 0
var kind_at := 0
var amount := 1
var results: Control

var goods := 0


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Market", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, "You have %d g" % battle.gold, Vector2(230, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	for i in TABS_HERE.size():
		_button(window, TABS_HERE[i], Rect2(32 + i * 158, 80, 150, 52), Color("3f6fa8") if i == goods else Color("2b3045")).pressed.connect(func():
			goods = i
			_reset()
			message = ""
			_fill())
	if goods == 1:
		_fill_sell(_list(Vector2(32, 146), Vector2(940, 448)))
		return
	_label(window, "Listings open with online mode.", Vector2(360, 96), 15, Color("ff9a9a"))
	_filters()
	results = Control.new()
	results.mouse_filter = MOUSE_FILTER_IGNORE
	window.add_child(results)
	_show_results()


# Search bar, rarity, sort, at uri.
func _filters() -> void:
	var box := LineEdit.new()
	box.placeholder_text = "Search item name..."
	box.text = search
	box.add_theme_font_size_override("font_size", 17)
	window.add_child(box)
	box.position = Vector2(32, 144)
	box.size = Vector2(468, 42)
	box.text_changed.connect(func(value: String):
		search = value
		chosen = 0
		_show_results())  # hindi buong window para hindi mawala ang keyboard
	var rarities := ["Rarity: All"]
	for tier: Array in Gear.RARITIES:
		rarities.append("Rarity: %s" % tier[0])
	_choice(rarities, rarity_at, Rect2(514, 144, 222, 42), func(n: int):
		rarity_at = n
		chosen = 0
		_show_results())
	_choice(SORTS.map(func(order): return "Sort: %s" % order), sort_at, Rect2(746, 144, 222, 42), func(n: int):
		sort_at = n
		chosen = 0
		_show_results())
	for i in KINDS.size():
		var chip := _button(window, KINDS[i], Rect2(32 + i * 117.5, 198, 110, 34), Color("7a5a2a") if i == kind_at else Color("2b3045"))
		chip.add_theme_font_size_override("font_size", 16)
		chip.pressed.connect(func():
			kind_at = i
			_reset()
			_fill())


func _choice(items: Array, at: int, rect: Rect2, action: Callable) -> void:
	var option := OptionButton.new()
	for item: String in items:
		option.add_item(item)
	option.selected = at
	option.focus_mode = Control.FOCUS_NONE
	option.add_theme_font_size_override("font_size", 16)
	HudStyle.paint(option, Color("2b3045"))
	window.add_child(option)
	option.position = rect.position
	option.size = rect.size
	option.item_selected.connect(action)


# Mga tinda ng ibang player: {"item", "kind", "tier", "price", "stock", "seller"}. Dito ikakabit ang online mode.
func listings() -> Array:
	return []


func _matching() -> Array:
	var found := listings().filter(func(entry):
		return (search == "" or entry.item.to_lower().contains(search.strip_edges().to_lower())) \
			and (kind_at == 0 or entry.kind == KINDS[kind_at]) and (rarity_at == 0 or entry.tier == rarity_at - 1))
	found.sort_custom(func(a, b):
		if sort_at == 2:
			return a.item < b.item
		return a.price > b.price if sort_at == 1 else a.price < b.price)
	return found


func _show_results() -> void:
	for node in results.get_children():
		results.remove_child(node)
		node.queue_free()
	var found := _matching()
	var area := Rect2(388, 244, 580, SPLIT_BOTTOM - 244)
	if found.is_empty():
		_detail(results, Rect2(32, 244, 340, SPLIT_BOTTOM - 244), {"name": "No player listings yet", "tint": Color("9fb0c8"),
			"lines": [["Raw materials are sold by other players. This opens with online mode.", Color.WHITE]]})
		for n in 15:  # mga bakanteng slot
			_panel(results, Rect2(area.position + Vector2((n % 5) * 116, (n / 5) * 116), Vector2(106, 106)), Color("223352"), Color("3a4866"))
		return
	chosen = clampi(chosen, 0, found.size() - 1)
	var entry: Dictionary = found[chosen]
	amount = clampi(amount, 1, entry.stock)
	_detail(results, Rect2(32, 244, 340, SPLIT_BOTTOM - 244), {"name": entry.item, "tint": Color(Gear.RARITIES[entry.tier][1]),
		"lines": [["Seller: %s" % entry.seller, Color.WHITE], ["Available: %d" % entry.stock, Color.WHITE],
			["Price: %d g each" % entry.price, Color("ffd84a")], ["Quantity: %d  (%d g)" % [amount, amount * entry.price], Color("7dff8a")]],
		"buttons": [["-", amount > 1, _add.bind(-1), Color("2b3045")], ["+", amount < entry.stock, _add.bind(1), Color("2b3045")],
			["Buy", false, _show_results]]})  # bubuksan sa online mode
	_grid(results, area, found.map(func(item): return {"name": item.item, "badge": "x%d" % item.stock}))


func _add(step: int) -> void:
	amount += step
	_show_results()


func _pick_cell(n: int) -> void:
	chosen = n
	amount = 1
	message = ""
	_fill()


func _owned_junk() -> Array:
	var found := []
	for mob: String in MobDrops.JUNK:
		for item: String in MobDrops.JUNK[mob]:
			if battle.loot.get(item, 0) > 0:
				found.append(item)
	for mob: String in MobTrinkets.OWN:
		for item: String in MobTrinkets.OWN[mob]:
			if battle.loot.get(item, 0) > 0:
				found.append(item)
	for mob: String in MobDrops.JOB_PARTS:  # job drop ng mob: wala pang recipe, kaya pambenta muna
		for item: String in MobDrops.JOB_PARTS[mob]:
			if item != "Truffle" and not item in found and battle.loot.get(item, 0) > 0:  # pananim din ang Truffle
				found.append(item)
	for item: String in battle.loot:  # junk ng boss
		if battle.loot[item] > 0 and BossDrops.JUNK.any(func(end): return item.ends_with(" " + end)):
			found.append(item)
	return found


func _fill_sell(list: Control) -> void:
	var owned := _owned_junk()
	if owned.is_empty():
		_label(_box(list), "No junk to sell. Mobs drop it.", Vector2(14, 24), 20, Color("9fb0c8"))
		return
	var total := 0
	for item: String in owned:
		total += battle.loot[item] * JUNK_PRICE
	var head := _box(list)
	_label(head, "All junk and job materials", Vector2(14, 24), 20, Color.WHITE)
	_action(head, "Sell All  %dg" % total, true, _sell.bind(owned))
	for item: String in owned:
		var row := _box(list)
		_label(row, "%s   (x%d owned)" % [item, battle.loot[item]], Vector2(14, 8), 20, Color.WHITE)
		_label(row, "%dg each" % JUNK_PRICE, Vector2(14, 42), 15, Color("9fb0c8"))
		_action(row, "Sell  %dg" % (battle.loot[item] * JUNK_PRICE), true, _sell.bind([item]))


func _sell(items: Array) -> void:
	var sold := 0
	for item: String in items:
		sold += battle.loot.get(item, 0)
		battle.loot.erase(item)
	battle.gold += sold * JUNK_PRICE
	message = "You sold %d items for %d g" % [sold, sold * JUNK_PRICE]
	battle._refresh()
	battle._store()
	_fill()

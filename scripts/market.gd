# FILE: market.gd
# PURPOSE: Market sa loob ng castle. Players ang magbebenta ng raw materials (kapag may online na); junk lang ang binibili ng NPC.
# DEPENDS: battle.gd, mob_drops.gd, forge.gd
# VERSION: v2 | 2026-12-31 | tinanggal ang tinda ng NPC
extends "res://scripts/forge.gd"

const MobDrops := preload("res://scripts/mob_drops.gd")
const BossDrops := preload("res://scripts/boss_drops.gd")
const JUNK_PRICE := 10  # gold bawat junk

const TABS_HERE := ["Player Market", "Sell Junk"]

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
			scroll_at = 0
			message = ""
			_fill())
	var list := _list(Vector2(32, 146), Vector2(940, 448))
	if goods == 1:
		_fill_sell(list)
		return
	var row := _box(list)
	_label(row, "No player listings yet", Vector2(14, 8), 20, Color.WHITE)
	_label(row, "Raw materials are sold by other players. This opens with online mode.", Vector2(14, 42), 15, Color("9fb0c8"))


func _owned_junk() -> Array:
	var found := []
	for mob: String in MobDrops.JUNK:
		for item: String in MobDrops.JUNK[mob]:
			if battle.loot.get(item, 0) > 0:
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
	_label(head, "All junk in your bag", Vector2(14, 24), 20, Color.WHITE)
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
	message = "You sold %d junk for %d g" % [sold, sold * JUNK_PRICE]
	battle._refresh()
	battle._store()
	_fill()

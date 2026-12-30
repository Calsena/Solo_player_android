# FILE: market.gd
# PURPOSE: Market sa loob ng castle: bumili ng isda, pananim, gem, at crystal (pansamantala habang wala pang trade).
# DEPENDS: battle.gd, mine_data.gd, forge.gd
# VERSION: v1 | 2026-12-31 | bago
extends "res://scripts/forge.gd"

const GOODS := [["Fish", MineData.FISH], ["Crops", MineData.CROP], ["Gems", MineData.GEM], ["Crystals", MineData.CRYSTAL]]
const FOOD_PRICE := 100  # gold x tier (1-10): isda at pananim
const STONE_PRICE := 300  # gem at crystal

var goods := 0


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Market", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, "You have %d g" % battle.gold, Vector2(230, 26), 19, Color("ffd84a"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(queue_free)
	for i in GOODS.size():
		_button(window, GOODS[i][0], Rect2(32 + i * 158, 80, 150, 52), Color("3f6fa8") if i == goods else Color("2b3045")).pressed.connect(func():
			goods = i
			scroll_at = 0
			message = ""
			_fill())
	var list := _list(Vector2(32, 146), Vector2(940, 448))
	var kind: int = GOODS[goods][1]
	var base := FOOD_PRICE if kind in [MineData.FISH, MineData.CROP] else STONE_PRICE
	for tier in MineData.TIERS.size():
		var item: String = MineData.TIERS[tier][kind + 1][0]
		var price: int = base * (tier + 1)
		var row := _box(list)
		_label(row, "%s   (x%d owned)" % [item, battle.loot.get(item, 0)], Vector2(14, 8), 20, Color.WHITE)
		_label(row, "%dg each" % price, Vector2(14, 42), 15, Color("9fb0c8"))
		var five := _button(row, "Buy 5", Rect2(556, 10, 170, 54), Color("2f8a4a") if battle.gold >= price * 5 else Color("5a6072"))
		five.mouse_filter = MOUSE_FILTER_PASS
		five.disabled = battle.gold < price * 5
		five.modulate.a = 0.5 if five.disabled else 1.0
		five.pressed.connect(_buy.bind(item, 5, price))
		_action(row, "Buy 1", battle.gold >= price, _buy.bind(item, 1, price))


func _buy(item: String, count: int, price: int) -> void:
	if battle.gold < price * count:
		return
	var got: int = battle.add_item(item, count)
	if got == 0:
		message = "Your bag is full!"
	else:
		battle.gold -= price * got
		message = "You bought %d %s" % [got, item]
		battle._refresh()
		battle._store()
	_fill()

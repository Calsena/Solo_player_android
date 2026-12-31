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
	var list := _list(Vector2(32, 84), Vector2(940, 510))
	_charm_rows(list, CharmData.SLOTS.keys(), "Wear a Tattoo or Elemental first. They drop from bosses.")

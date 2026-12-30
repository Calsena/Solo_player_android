# FILE: castle_map.gd
# PURPOSE: Mapa ng loob ng castle (kapalit ng tactical map): mga vendor, pinto, at hero. Tap = lalakad doon.
# DEPENDS: battle.gd, castle_hall.gd, hud_style.gd
# VERSION: v1 | 2026-12-31 | bago
extends ColorRect

const Hall := preload("res://scripts/castle_hall.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const SCALE := 22.0  # pixel bawat metro

var battle: Node


func _ready() -> void:
	color = Color(0.08, 0.09, 0.13, 0.97)
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var close := Button.new()
	close.text = "X"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 24)
	HudStyle.paint(close, Color("a8473f"))
	add_child(close)
	close.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	close.offset_left = -96
	close.offset_right = -24
	close.offset_top = 16
	close.offset_bottom = 72
	close.pressed.connect(queue_free)


func _at(spot: Vector3) -> Vector2:
	return size / 2 + Vector2(spot.x, spot.z) * SCALE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var room := Rect2(size / 2 - Hall.HALF * SCALE, Hall.HALF * SCALE * 2)
	draw_rect(room, Color("4a463e"))
	draw_rect(Rect2(size.x / 2 - 2 * SCALE, room.position.y, 4 * SCALE, room.size.y), Color("8a2f2a"))
	draw_rect(room, Color("b9b4ab"), false, 8)
	_write(Vector2(size.x / 2, room.position.y - 24), "CASTLE", 34, Color("d9c08a"))
	var door := _at(Hall.DOOR)
	draw_rect(Rect2(door - Vector2(34, 12), Vector2(68, 24)), Color("5a3a1e"))
	_write(door + Vector2(0, 6), "EXIT", 18, Color("ffd84a"))
	for vendor: Dictionary in Hall.VENDORS:
		var p := _at(vendor.at)
		draw_circle(p, 20, Color("141722"))
		draw_arc(p, 20, 0, TAU, 32, Color(vendor.color), 3, true)
		draw_rect(Rect2(p + Vector2(-10, -8), Vector2(20, 9)), Color(vendor.color))  # palihan
		draw_rect(Rect2(p + Vector2(-4, 1), Vector2(8, 9)), Color(vendor.color))
		_write(p + Vector2(0, 46), vendor.name, 20, Color(vendor.color))
		_write(p + Vector2(0, 66), vendor.about, 14, Color.WHITE)
	var hero := _at(battle.hero.position)
	draw_circle(hero, 9, Color.WHITE)
	_write(hero + Vector2(0, -16), "You", 16, Color.WHITE)


func _write(at: Vector2, text: String, font_size: int, tint: Color) -> void:
	var font := get_theme_default_font()
	draw_string(font, at - Vector2(200, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, tint)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var keys := Hall.VENDORS.map(func(vendor): return vendor.name)
	keys.append("Exit")
	for key: String in keys:
		if event.position.distance_to(_at(battle.hall.spot(key))) < 44.0:
			battle.hall.go(key)
			queue_free()
			return
	var ground: Vector2 = (event.position - size / 2) / SCALE
	if absf(ground.x) <= Hall.HALF.x and absf(ground.y) <= Hall.HALF.y:
		battle._walk_to(Vector3(ground.x, 0, ground.y))
		queue_free()

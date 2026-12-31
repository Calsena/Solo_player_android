# FILE: status_row.gd
# PURPOSE: Hanay ng icon ng buff (berde) at debuff (pula) na may natitirang oras.
# DEPENDS: hud_style.gd, mob_skills.gd, assets/status/*.png (opsyonal)
# VERSION: v1 | 2026-12-31 | bago
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const GAP := 4.0

var side := 28.0
var width := 250.0  # pagkalampas nito ay bagong linya
var source := Callable()  # nagbabalik ng [[id, pangalan, natitirang segundo, debuff], ...]
var entries := []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap
	visible = false


# Mga status sa "fx" ng unit (mob_skills.gd).
static func from_fx(fx: Dictionary) -> Array:
	var found := []
	for kind: String in fx:
		if fx[kind][0] > 0:
			found.append([kind, kind.capitalize(), fx[kind][0], kind in MobSkills.BAD])
	return found


func _process(_delta: float) -> void:
	entries = source.call() if source.is_valid() else []
	visible = not entries.is_empty()
	if not visible:
		return
	var across := maxi(int((width + GAP) / (side + GAP)), 1)
	var lines := ceili(entries.size() / float(across))
	custom_minimum_size.y = lines * (side + GAP) - GAP
	size = Vector2(width, custom_minimum_size.y)
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()


func _draw() -> void:
	var font := HudStyle.theme().default_font
	var across := maxi(int((width + GAP) / (side + GAP)), 1)
	for n in entries.size():
		var entry: Array = entries[n]
		var at := Vector2(n % across, n / across) * (side + GAP)
		var box := StyleBoxFlat.new()
		box.bg_color = Color("7a2a2a") if entry[3] else Color("1f6a3a")
		box.border_color = Color("ff8a7a") if entry[3] else Color("7dff8a")
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		draw_style_box(box, Rect2(at, Vector2(side, side)))
		var path := "res://assets/status/%s.png" % entry[0]
		if ResourceLoader.exists(path):
			draw_texture_rect(HudStyle.art(path), Rect2(at, Vector2(side, side)).grow(-2), false)
		else:  # wala pang PNG: maikling pangalan
			draw_string(font, at + Vector2(0, side * 0.45), entry[1].left(4), HORIZONTAL_ALIGNMENT_CENTER, side, 10, Color.WHITE)
		var seconds: float = entry[2]
		var left := "%dm" % ceili(seconds / 60.0) if seconds >= 60 else "%ds" % ceili(seconds)
		var spot := at + Vector2(0, side - 2)
		draw_string_outline(font, spot, left, HORIZONTAL_ALIGNMENT_CENTER, side, 11, 4, Color.BLACK)
		draw_string(font, spot, left, HORIZONTAL_ALIGNMENT_CENTER, side, 11, Color("ffe9a0"))

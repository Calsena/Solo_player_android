# FILE: player_skills.gd
# PURPOSE: 4 skill slot ng player sa ilalim ng minimap. 1 = skill ng class, 2-4 = bakante pa.
# DEPENDS: battle.gd, controls.gd, hud_style.gd
# VERSION: v1 | 2026-12-30
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const CELL := 76.0
const GAP := 8.0
const SCALE := 0.8  # kapareho ng pet skills
const TOP := 240.0  # ilalim ng minimap at ng pamagat
const COST := 30  # SP ng skill, gaya ng sa player_attack.gd
const NAMES := {"acolyte": "HEAL", "summoner": "SUMMON"}  # ibang class: BLAST

var battle: Node


func _ready() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	var side := CELL * 2 + GAP
	offset_right = -52  # nakagitna sa minimap
	offset_left = offset_right - side
	offset_top = TOP
	offset_bottom = TOP + side
	pivot_offset = Vector2(side, 0)  # lumiit nang nakadikit sa kanan
	scale = Vector2.ONE * SCALE


func _process(_delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal
	queue_redraw()


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i % 2, i / 2) * (CELL + GAP), Vector2(CELL, CELL))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and _cell(0).has_point(event.position):
		battle.controls.skill_pressed = true  # parehong daan ng Skill button
		accept_event()


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(16)
	draw_style_box(back, Rect2(-8, -28, size.x + 16, size.y + 36))
	var font := HudStyle.theme().default_font
	draw_string(font, Vector2(0, -9), "PLAYER SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("d9c08a"))
	var wait: float = battle.controls.skill_wait
	var ready: bool = wait <= 0 and battle.sp >= COST
	for i in 4:
		var style := StyleBoxFlat.new()
		var tint := Color(0, 0, 0, 0.35) if i > 0 else Color("3f6fb5") if ready else Color("5a6072")
		style.bg_color = tint
		style.border_color = tint.darkened(0.45)
		style.border_width_bottom = 6
		style.set_corner_radius_all(14)
		draw_style_box(style, _cell(i))
		var at := _cell(i).position
		var id := "skill" if i == 0 else "lock"
		draw_texture_rect(HudStyle.icon(id), Rect2(at + Vector2(20, 10), Vector2(36, 36)), false, Color(1, 1, 1, 1.0 if i == 0 else 0.3))
		if i == 0:
			_text(at + Vector2(0, 58), NAMES.get(battle.id, "BLAST"), 13)
			_text(at + Vector2(0, 70), "%d SP" % COST, 11)
	if wait > 0:  # cooldown
		draw_rect(_cell(0), Color(0, 0, 0, 0.55))
		_text(_cell(0).position + Vector2(0, 46), str(ceili(wait)), 28)


func _text(at: Vector2, text: String, font_size: int) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, Color.WHITE)

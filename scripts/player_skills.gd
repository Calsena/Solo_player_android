# FILE: player_skills.gd
# PURPOSE: 3 tab x 10 skill slot ng player (5 column) sa ilalim ng View List, lahat may AUTO.
#          Tab 1 slot 1 = skill ng class, ang iba ay bakante pa.
# DEPENDS: battle.gd, controls.gd, hud_style.gd
# VERSION: v2 | 2026-12-30 | 10 slot, 3 tab, AUTO
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const CELL := 76.0
const GAP := 8.0
const SCALE := 0.9  # medyo mas malaki kaysa pet skills
const TOP := 310.0  # ilalim ng View List at ng pamagat
const COLUMNS := 5
const SLOTS := 10  # bawat tab
const TABS := 3
const TAB_H := 26.0
const ON := Color("2f8a4a")
const COST := 30  # SP ng skill, gaya ng sa player_attack.gd
const NAMES := {"acolyte": "HEAL", "summoner": "SUMMON"}  # ibang class: BLAST

var battle: Node
var tab := 0


func _ready() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	var width := CELL * COLUMNS + GAP * (COLUMNS - 1)
	var height := TAB_H + GAP + CELL * 2 + GAP
	offset_right = -12
	offset_left = offset_right - width
	offset_top = TOP
	offset_bottom = TOP + height
	pivot_offset = Vector2(width, 0)  # lumiit nang nakadikit sa kanan
	scale = Vector2.ONE * SCALE


func _process(_delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal
	queue_redraw()


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * (CELL + GAP) + Vector2(0, TAB_H + GAP), Vector2(CELL, CELL))


func _tab(i: int) -> Rect2:
	var width := (size.x - GAP * (TABS - 1)) / TABS
	return Rect2(i * (width + GAP), 0, width, TAB_H)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	accept_event()
	for i in TABS:
		if _tab(i).has_point(event.position):
			tab = i
			return
	for i in SLOTS:
		if not _cell(i).has_point(event.position):
			continue
		if event.position.y - _cell(i).position.y > CELL - 30:  # ibabang bahagi = AUTO
			var n := tab * SLOTS + i
			battle.player_skill_auto[n] = not battle.player_skill_auto[n]
			battle._store()
		elif tab == 0 and i == 0:
			battle.controls.skill_pressed = true


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(16)
	draw_style_box(back, Rect2(-8, -28, size.x + 16, size.y + 36))
	var font := HudStyle.theme().default_font
	draw_string(font, Vector2(0, -9), "PLAYER SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("d9c08a"))
	for i in TABS:
		_box(_tab(i), Color("3f6fb5") if i == tab else Color("5a6072"), 8)
		draw_string(font, _tab(i).position + Vector2(0, 18), "TAB %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, _tab(i).size.x, 13, Color.WHITE)
	var wait: float = battle.controls.skill_wait
	var ready: bool = wait <= 0 and battle.sp >= COST
	for i in SLOTS:
		var skill := tab == 0 and i == 0
		var at := _cell(i).position
		_box(_cell(i), Color(0, 0, 0, 0.35) if not skill else Color("3f6fb5") if ready else Color("5a6072"), 14)
		draw_texture_rect(HudStyle.icon("skill" if skill else "lock"), Rect2(at + Vector2(24, 3), Vector2(28, 28)), false, Color(1, 1, 1, 1.0 if skill else 0.3))
		if skill:
			_text(at + Vector2(0, 43), "%s %d" % [NAMES.get(battle.id, "BLAST"), COST], 11)
		var on: bool = battle.player_skill_auto[tab * SLOTS + i]
		var chip := Rect2(at + Vector2(6, CELL - 28), Vector2(CELL - 12, 20))
		var style := StyleBoxFlat.new()
		style.bg_color = ON if on else Color(0, 0, 0, 0.55)
		style.set_corner_radius_all(8)
		draw_style_box(style, chip)
		draw_string(font, chip.position + Vector2(0, 15), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 13, Color.WHITE)
	if wait > 0 and tab == 0:  # cooldown
		draw_rect(Rect2(_cell(0).position, Vector2(CELL, CELL - 30)), Color(0, 0, 0, 0.55))
		_text(_cell(0).position + Vector2(0, 34), str(ceili(wait)), 28)


func _box(area: Rect2, tint: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = tint.darkened(0.45)
	style.border_width_bottom = 4
	style.set_corner_radius_all(radius)
	draw_style_box(style, area)


func _text(at: Vector2, text: String, font_size: int) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, Color.WHITE)

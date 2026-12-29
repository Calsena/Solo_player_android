# FILE: settings.gd
# PURPOSE: Settings screen habang naglalaro (naka-pause ang laban).
# DEPENDS: hud_style.gd, battle.gd
# VERSION: v2 | 2026-12-29 | Auto Battle at Leave
extends ColorRect

const HudStyle := preload("res://scripts/hud_style.gd")

var battle: Node


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	color = Color(0, 0, 0, 0.65)
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)
	var toggle := _button(box, "", battle.AUTO_ON)
	var show_auto := func():
		toggle.text = "Auto Battle: ON" if battle.auto else "Auto Battle: OFF"
		HudStyle.paint(toggle, battle.AUTO_ON if battle.auto else battle.AUTO_OFF)
	show_auto.call()
	toggle.pressed.connect(func():
		battle.auto = not battle.auto
		show_auto.call()
		battle._store())
	_button(box, "Leave", Color("a8473f")).pressed.connect(func():
		battle._store()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	_button(box, "Close", Color("5a6072")).pressed.connect(func():
		get_tree().paused = false
		queue_free())


func _button(parent: Control, text: String, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 76)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	HudStyle.paint(button, tint)
	parent.add_child(button)
	return button

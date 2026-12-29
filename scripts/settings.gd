# FILE: settings.gd
# PURPOSE: Settings screen habang naglalaro (naka-pause ang laban).
# DEPENDS: hud_style.gd, battle.gd
# VERSION: v1 | 2026-12-29 | bago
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
	var save := _button(box, "Save now", Color("2f8a4a"))
	save.pressed.connect(func():
		battle._store()
		save.text = "Saved")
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

# FILE: settings.gd
# PURPOSE: Settings screen habang naglalaro (naka-pause ang laban).
# DEPENDS: hud_style.gd, battle.gd
# VERSION: v3 | 2026-12-29 | Zoom at Enemy Frame layout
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
	_zoom_row(box)
	var frame := _button(box, "", Color("3f6fa8"))
	var show_frame := func(): frame.text = "Enemy Frame: %s" % battle.enemy_frame.NAMES[battle.enemy_frame.style]
	show_frame.call()
	frame.pressed.connect(func():
		battle.set_enemy_frame((battle.enemy_frame.style + 1) % battle.enemy_frame.NAMES.size())
		show_frame.call())
	_button(box, "Leave", Color("a8473f")).pressed.connect(func():
		battle._flush_loot()
		battle._store()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	_button(box, "Close", Color("5a6072")).pressed.connect(func():
		get_tree().paused = false
		queue_free())


# [-] Zoom: 100% [+]
func _zoom_row(parent: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var out := _button(row, "-", Color("5a6072"))
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	row.add_child(label)
	var into := _button(row, "+", Color("5a6072"))
	out.custom_minimum_size.x = 76
	into.custom_minimum_size.x = 76
	var show_zoom := func():
		label.text = "Zoom: %d%%" % battle.zoom
		out.disabled = battle.zoom <= battle.ZOOM_MIN
		into.disabled = battle.zoom >= battle.ZOOM_MAX
	for button in [out, into]:  # hindi puti/iba ang itsura kapag nasa dulo na
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	show_zoom.call()
	out.pressed.connect(func():
		battle.set_zoom(battle.zoom - battle.ZOOM_STEP)
		show_zoom.call())
	into.pressed.connect(func():
		battle.set_zoom(battle.zoom + battle.ZOOM_STEP)
		show_zoom.call())


func _button(parent: Control, text: String, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(320, 76)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 26)
	HudStyle.paint(button, tint)
	parent.add_child(button)
	return button

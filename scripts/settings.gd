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
	box.add_theme_constant_override("separation", 10)
	center.add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)
	var tabs := TabContainer.new()
	tabs.use_hidden_tabs_for_min_size = true
	box.add_child(tabs)
	var hero_tab := _tab(tabs, "Character")
	_toggle(hero_tab, "Auto Battle", func(): return battle.auto, func(on): battle.auto = on)
	_toggle(hero_tab, "Auto Defend", func(): return battle.defend, func(on): battle.defend = on)
	_toggle(hero_tab, "Auto Add Stats", func(): return battle.auto_stats, battle.set_auto_stats)
	_toggle(_tab(tabs, "Pet"), "Pet Auto Battle", func(): return battle.pet_auto, func(on): battle.pet_auto = on)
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


func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation", 8)
	tabs.add_child(page)
	return page


func _toggle(parent: Control, title: String, read: Callable, write: Callable) -> void:
	var button := _button(parent, "", battle.AUTO_ON)
	button.custom_minimum_size.y = 60
	var refresh := func():
		var on: bool = read.call()
		button.text = "%s: %s" % [title, "ON" if on else "OFF"]
		HudStyle.paint(button, battle.AUTO_ON if on else battle.AUTO_OFF)
	refresh.call()
	button.pressed.connect(func():
		write.call(not read.call())
		refresh.call()
		battle._store())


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

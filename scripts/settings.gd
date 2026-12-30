# FILE: settings.gd
# PURPOSE: Settings screen habang naglalaro (naka-pause ang laban).
# DEPENDS: hud_style.gd, battle.gd
# VERSION: v7 | 2026-12-30 | Necessities tab, Pet Aggro Range; Auto Attack/Defend nasa mga button na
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
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color("232838"), 24, 24, 20))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	box.add_child(title)
	# Kaliwa: mga tab. Kanan: zoom, enemy frame, Leave at Close.
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	box.add_child(columns)
	var tabs := TabContainer.new()
	tabs.use_hidden_tabs_for_min_size = true
	tabs.clip_tabs = false  # kita ang lahat ng tab nang sabay
	_style_tabs(tabs)
	columns.add_child(tabs)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	columns.add_child(side)
	var hero_tab := _tab(tabs, "Character")
	_toggle(hero_tab, "Auto Add Stats", func(): return battle.auto_stats, battle.set_auto_stats)
	var ranges: Array = battle.PET_RANGES.map(func(m): return "%dm" % m)
	_choices(hero_tab, "Pet Aggro Range", ranges, battle.PET_RANGES, func(): return battle.pet_range, battle.set_pet_range)
	var graphics_tab := _tab(tabs, "Graphics")
	_choices(graphics_tab, "Resolution", battle.QUALITY_NAMES, range(battle.QUALITY_NAMES.size()), func(): return battle.quality, battle.set_quality)
	var metres: Array = battle.RADII.map(func(m): return "%dm" % m)
	_choices(graphics_tab, "View Radius", metres, battle.RADII, func(): return battle.view_radius, battle.set_view_radius)
	var potion_tab := _tab(tabs, "Necessities")
	var slot_names := ["HP", "SP", "None"]
	var slot_values := ["HP Potion", "SP Potion", ""]
	for i in 2:
		_choices(potion_tab, "Slot %d" % (i + 1), slot_names, slot_values, func(): return battle.potion_slots[i], func(item): battle.set_potion_slot(i, item))
	for item in ["HP Potion", "SP Potion"]:
		_threshold_row(potion_tab, item)
	_zoom_row(side)
	var frame := _button(side, "", Color("3f6fa8"))
	var show_frame := func(): frame.text = "Enemy Frame: %s" % battle.enemy_frame.NAMES[battle.enemy_frame.style]
	show_frame.call()
	frame.pressed.connect(func():
		battle.set_enemy_frame((battle.enemy_frame.style + 1) % battle.enemy_frame.NAMES.size())
		show_frame.call())
	_button(side, "Leave", Color("a8473f")).pressed.connect(func():
		battle._flush_loot()
		battle._store()
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	_button(side, "Close", Color("5a6072")).pressed.connect(func():
		get_tree().paused = false
		queue_free())


func _box(tint: Color, radius: int, side: float, top: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = top
	style.content_margin_bottom = top
	return style


func _style_tabs(tabs: TabContainer) -> void:
	var selected := _box(Color("3f6fa8"), 12, 44, 12)
	var idle := _box(Color("3a4054"), 12, 44, 12)
	for style in [selected, idle]:  # 3D gaya ng ibang button
		style.border_color = style.bg_color.darkened(0.45)
		style.border_width_bottom = 5
	tabs.add_theme_stylebox_override("tab_selected", selected)
	tabs.add_theme_stylebox_override("tab_hovered", idle)
	tabs.add_theme_stylebox_override("tab_unselected", idle)
	tabs.add_theme_stylebox_override("tab_focus", StyleBoxEmpty.new())
	tabs.add_theme_stylebox_override("tabbar_background", StyleBoxEmpty.new())
	tabs.add_theme_stylebox_override("panel", _box(Color("191d2a"), 16, 12, 12))
	tabs.add_theme_constant_override("tab_separation", 8)
	tabs.add_theme_constant_override("side_margin", 0)
	tabs.add_theme_font_size_override("font_size", 24)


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


# Pamagat at isang hanay ng pagpipilian; berde ang napili.
func _choices(parent: Control, title: String, names: Array, values: Array, read: Callable, write: Callable) -> void:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", 22)
	parent.add_child(label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var buttons: Array[Button] = []
	var refresh := func():
		for i in buttons.size():
			HudStyle.paint(buttons[i], battle.AUTO_ON if values[i] == read.call() else battle.AUTO_OFF)
	for i in names.size():
		var button := _button(row, names[i], battle.AUTO_OFF)
		button.custom_minimum_size = Vector2(80, 60)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buttons.append(button)
		button.pressed.connect(func():
			write.call(values[i])
			refresh.call())
	refresh.call()


# [-] Auto HP sa 30% pababa [+]
func _threshold_row(parent: Control, item: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var less := _button(row, "-", Color("5a6072"))
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	row.add_child(label)
	var more := _button(row, "+", Color("5a6072"))
	for button in [less, more]:
		button.custom_minimum_size = Vector2(76, 60)
	var show_value := func(): label.text = "Auto %s at %d%% or lower" % [item.get_slice(" ", 0), battle.potion_at[item]]
	show_value.call()
	less.pressed.connect(func():
		battle.set_potion_at(item, battle.potion_at[item] - 10)
		show_value.call())
	more.pressed.connect(func():
		battle.set_potion_at(item, battle.potion_at[item] + 10)
		show_value.call())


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

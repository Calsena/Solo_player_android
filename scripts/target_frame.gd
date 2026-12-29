# FILE: target_frame.gd
# PURPOSE: Enemy frame sa gitna sa itaas: pangalan at HP ng tina-target.
# DEPENDS: hud_style.gd
# VERSION: v1 | 2026-12-29 | bago
extends VBoxContainer

const HudStyle := preload("res://scripts/hud_style.gd")

var battle: Node
var title := Label.new()
var bar := ProgressBar.new()
var amount := Label.new()


func _init() -> void:
	theme = HudStyle.theme()
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap sa mapa
	set_anchors_preset(PRESET_CENTER_TOP)
	offset_left = -130
	offset_right = 130
	offset_top = 16
	add_theme_constant_override("separation", 4)
	for label in [title, amount]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("ffd0c8"))
	amount.add_theme_font_size_override("font_size", 13)
	add_child(title)
	bar.show_percentage = false
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	bar.custom_minimum_size.y = 18
	for part in [["background", Color(0, 0, 0, 0.5)], ["fill", Color("c0504d")]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(9)
		bar.add_theme_stylebox_override(part[0], style)
	add_child(bar)
	bar.add_child(amount)
	amount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var mob: Variant = battle.target
	visible = is_instance_valid(mob) and mob.hp > 0
	if not visible:
		return
	title.text = mob.get_meta("title")
	bar.max_value = mob.max_hp
	bar.value = mob.hp
	amount.text = "%d / %d" % [ceili(mob.hp), int(mob.max_hp)]

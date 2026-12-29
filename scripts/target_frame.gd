# FILE: target_frame.gd
# PURPOSE: Enemy frame: pangalan at HP ng tina-target, may ilang layout.
# DEPENDS: hud_style.gd
# VERSION: v2 | 2026-12-29 | Classic, Card, Boss, Side
extends VBoxContainer

const HudStyle := preload("res://scripts/hud_style.gd")
const NAMES := ["Classic", "Card", "Boss", "Side"]

var battle: Node
var title := Label.new()
var bar := ProgressBar.new()
var amount := Label.new()
var style := 0
var panel: StyleBoxFlat  # kahon sa likod; null kung walang kahon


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


# Classic = dating itsura; ang iba ay binabago lang ang puwesto, laki at kahon.
func apply(to: int) -> void:
	style = clampi(to, 0, NAMES.size() - 1)
	var side := style == 3
	set_anchors_preset(PRESET_TOP_RIGHT if side else PRESET_CENTER_TOP)
	var half_width: float = [130.0, 160.0, 230.0, 0.0][style]
	offset_left = -244.0 if side else -half_width
	offset_right = -24.0 if side else half_width
	offset_top = 224.0 if side else 16.0  # Side: sa ilalim ng minimap
	offset_bottom = offset_top
	title.add_theme_font_size_override("font_size", [20, 20, 28, 17][style])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side else HORIZONTAL_ALIGNMENT_CENTER
	amount.add_theme_font_size_override("font_size", [13, 13, 18, 12][style])
	bar.custom_minimum_size.y = [18, 22, 32, 14][style]
	panel = null
	if style == 1 or side:
		panel = StyleBoxFlat.new()
		panel.bg_color = Color(0, 0, 0, 0.55)
		panel.border_color = Color("d9c08a") if style == 1 else Color("c0504d")
		panel.set_border_width_all(2)
		if side:
			panel.border_width_left = 6
		panel.set_corner_radius_all(12)
	queue_redraw()


func _draw() -> void:
	if panel:
		draw_style_box(panel, Rect2(Vector2.ZERO, size).grow_individual(14, 6, 10, 10))


func _process(_delta: float) -> void:
	var mob: Variant = battle.target
	visible = is_instance_valid(mob) and mob.hp > 0
	if not visible:
		return
	title.text = mob.get_meta("title")
	bar.max_value = mob.max_hp
	bar.value = mob.hp
	amount.text = "%d / %d" % [ceili(mob.hp), int(mob.max_hp)]
	if style == 2:  # Boss: may porsiyento
		amount.text += "  (%d%%)" % ceili(mob.hp * 100.0 / mob.max_hp)

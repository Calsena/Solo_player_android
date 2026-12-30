# FILE: target_frame.gd
# PURPOSE: Enemy frame: larawan, pangalan at HP ng tina-target, may ilang layout.
# DEPENDS: hud_style.gd, models.gd
# VERSION: v7 | 2026-12-30 | 1 = target ng player (sa ilalim niya), 2 = target ng pet (sa ilalim ng pet frame)
extends VBoxContainer

const HudStyle := preload("res://scripts/hud_style.gd")
const Models := preload("res://scripts/models.gd")
const NAMES := ["Classic", "Card", "Boss", "Side"]
const PICTURE := Vector2(72, 72)
const TOP := 180.0  # ilalim ng character frame at pet frame
const PLAYER_X := 104.0  # kaliwa ng pangalan at HP; nasa kaliwa nito ang larawan
const PLAYER_WIDTH := 240.0
const PET_WIDTH := 150.0

var battle: Node
var of_pet := false  # true = target ng pet
var title := Label.new()
var bar := ProgressBar.new()
var amount := Label.new()
var style := 0
var panel: StyleBoxFlat  # kahon sa likod; null kung walang kahon
var picture := SubViewportContainer.new()
var stage := SubViewport.new()
var camera := Camera3D.new()
var model: Node3D
var shown := 0  # instance id ng mob na nasa larawan


func _init() -> void:
	theme = HudStyle.theme()
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap sa mapa
	add_theme_constant_override("separation", 6)
	alignment = ALIGNMENT_CENTER
	custom_minimum_size.y = PICTURE.y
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
	_build_picture()


# 3D model ng mob sa sariling viewport, gaya ng character sa player frame.
func _build_picture() -> void:
	picture.top_level = true  # hindi isinasama sa ayos ng VBox
	picture.size = PICTURE
	picture.stretch = true
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	stage.own_world_3d = true
	stage.transparent_bg = true
	picture.add_child(stage)
	camera.fov = 35
	camera.environment = Environment.new()  # dagdag liwanag para kita sa maliit na larawan
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color.WHITE
	camera.environment.ambient_light_energy = 0.35
	stage.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	add_child(picture)
	var back := Control.new()  # bilog na background, nasa likod ng mob
	back.show_behind_parent = true
	back.mouse_filter = MOUSE_FILTER_IGNORE
	back.size = PICTURE
	back.draw.connect(func():
		back.draw_circle(PICTURE / 2, PICTURE.x / 2, Color(1, 1, 1, 0.14))
		back.draw_arc(PICTURE / 2, PICTURE.x / 2 - 1, 0, TAU, 48, Color("c0504d"), 2, true))
	picture.add_child(back)


# Kasya ang buong mob kahit maliit (slime) o malaki (mini boss).
func _show_mob(mob: Node) -> void:
	if model:
		model.free()
	model = Models.make(mob.data.name, mob.data)
	model.rotation.y = 0.4
	stage.add_child(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part: AABB = model.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(part) if bounds.has_volume() else part
	var center := model.transform * bounds.get_center()
	var distance := maxf(bounds.size.length(), 0.5) * 1.45
	camera.look_at_from_position(center + Vector3(0, 0.25, 1).normalized() * distance, center)


# Nasa loob ng kahon, sa kaliwa ng pangalan at HP.
func _place_picture() -> void:
	picture.position = global_position + Vector2(-(PICTURE.x + 10), (size.y - PICTURE.y) / 2)


# Iisang kahon ang lahat; puwesto, laki, at kulay ng gilid ang nagkakaiba.
func apply(to: int) -> void:
	style = clampi(to, 0, NAMES.size() - 1)
	var side := style == 3
	set_anchors_preset(PRESET_TOP_LEFT)
	place(offset_left if of_pet else PLAYER_X)
	title.add_theme_font_size_override("font_size", 17 if of_pet else [20, 20, 26, 17][style])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side else HORIZONTAL_ALIGNMENT_CENTER
	amount.add_theme_font_size_override("font_size", 12 if of_pet else [13, 13, 18, 12][style])
	bar.custom_minimum_size.y = 18 if of_pet else [18, 22, 30, 18][style]
	panel = StyleBoxFlat.new()
	panel.bg_color = Color(0, 0, 0, 0.6)
	panel.border_color = Color("d9c08a") if style in [1, 2] else Color("c0504d")
	panel.set_border_width_all(2)
	if side:
		panel.border_width_left = 6
	panel.set_corner_radius_all(14)
	queue_redraw()


# Puwesto at lapad; "left" = simula ng pangalan at HP.
func place(left: float) -> void:
	offset_left = left
	offset_right = left + (PET_WIDTH if of_pet else PLAYER_WIDTH)
	offset_top = TOP
	offset_bottom = TOP


func _draw() -> void:
	if panel:
		draw_style_box(panel, Rect2(Vector2(-(PICTURE.x + 20), -8), size + Vector2(PICTURE.x + 32, 16)))


func _process(_delta: float) -> void:
	var mob: Variant = battle.target
	if of_pet:
		mob = battle.pet.prey if battle.pet.down <= 0 else null
	visible = is_instance_valid(mob) and mob.hp > 0
	if not visible:
		return
	if mob.get_instance_id() != shown:
		shown = mob.get_instance_id()
		_show_mob(mob)
	_place_picture()
	title.text = mob.get_meta("title")
	title.clip_text = true
	bar.max_value = mob.max_hp
	bar.value = mob.hp
	amount.text = "%d / %d" % [ceili(mob.hp), ceili(mob.max_hp)]
	if style == 2 and not of_pet:  # Boss: may porsiyento
		amount.text += "  (%d%%)" % ceili(mob.hp * 100.0 / mob.max_hp)

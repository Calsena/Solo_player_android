# FILE: pet_frame.gd
# PURPOSE: Frame ng pet sa kanan ng character frame: larawan, HP, SP, EXP. Pindot = bags ng pet.
# DEPENDS: pet.gd, hud_style.gd
# VERSION: v2 | 2026-12-30 | naka-align sa character frame
extends PanelContainer

const HudStyle := preload("res://scripts/hud_style.gd")
const Pet := preload("res://scripts/pet.gd")
const PAD := 8  # loob na margin ng frame; gamit din ni battle.gd sa pag-align

var battle: Node
var title := Label.new()
var bars: Array[ProgressBar] = []  # HP, SP, EXP
var texts: Array[Label] = []
var stage := SubViewport.new()
var model: Node3D
var shown := {}  # anyo na nasa larawan


func _init() -> void:
	theme = HudStyle.theme()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.5)
	style.border_color = Color("8fe0ff")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(PAD)
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(row)
	row.add_child(_picture())
	var box := VBoxContainer.new()
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.custom_minimum_size.x = 140
	box.add_theme_constant_override("separation", 6)  # pareho ng character frame
	row.add_child(box)
	title.add_theme_font_size_override("font_size", 16)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	for tint in [Color("c0504d"), Color("4f81bd"), Color("e0b341")]:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		bar.custom_minimum_size.y = 18
		for part in [["background", Color(0, 0, 0, 0.5)], ["fill", tint]]:
			var fill := StyleBoxFlat.new()
			fill.bg_color = part[1]
			fill.set_corner_radius_all(7)
			bar.add_theme_stylebox_override(part[0], fill)
		box.add_child(bar)
		var text := Label.new()
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 11)
		text.add_theme_constant_override("outline_size", 4)
		text.add_theme_color_override("font_outline_color", Color.BLACK)
		bar.add_child(text)
		text.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		bars.append(bar)
		texts.append(text)


# Sariling viewport, gaya ng character frame.
func _picture() -> SubViewportContainer:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(58, 70)
	holder.stretch = true
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	stage.own_world_3d = true
	stage.transparent_bg = true
	holder.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 35
	stage.add_child(camera)
	camera.ready.connect(func(): camera.look_at_from_position(Vector3(0, 0.6, 1.7), Vector3(0, 0.4, 0)))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	model = Pet.make_model()
	model.rotation.y = 0.35
	stage.add_child(model)
	return holder


func _process(_delta: float) -> void:
	var pet: Pet = battle.pet
	title.text = "%s  Lv %d" % [pet.title(), pet.level]
	if pet.form != shown:  # nag-transform: palitan ang larawan
		shown = pet.form.duplicate()
		model.queue_free()
		model = Pet.make_model(shown)
		model.rotation.y = 0.35
		stage.add_child(model)
	var maxed := pet.level >= Pet.MAX_LEVEL
	var values := [[pet.hp, pet.max_hp()], [pet.sp, 100.0], [1 if maxed else pet.xp, 1 if maxed else pet.need_xp()]]
	for i in 3:
		bars[i].max_value = values[i][1]
		bars[i].value = values[i][0]
	texts[0].text = "%d / %d" % [ceili(pet.hp), ceili(pet.max_hp())]
	texts[1].text = "%d / 100" % int(pet.sp)
	texts[2].text = "XP %d%%" % int(bars[2].ratio * 100)

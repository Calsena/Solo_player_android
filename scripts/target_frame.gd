# FILE: target_frame.gd
# PURPOSE: Enemy frame: larawan, pangalan at HP ng tina-target, may ilang layout.
# DEPENDS: hud_style.gd, models.gd
# VERSION: v7 | 2026-12-30 | 1 = target ng player (sa ilalim niya), 2 = target ng pet (sa ilalim ng pet frame)
extends VBoxContainer

const HudStyle := preload("res://scripts/hud_style.gd")
const Models := preload("res://scripts/models.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const StatusRow := preload("res://scripts/status_row.gd")
const NAMES := ["Classic", "Card", "Boss", "Side"]
const PICTURE := Vector2(72, 72)
const TOP := 206.0  # ilalim ng character frame (kasama ang job at gold) at pet frame
const PLAYER_X := 104.0  # kaliwa ng pangalan at HP; nasa kaliwa nito ang larawan
const PLAYER_WIDTH := 240.0
const PET_WIDTH := 150.0

var battle: Node
var of_pet := false  # true = target ng pet
var title := Label.new()
var bar := ProgressBar.new()
var amount := Label.new()
var sp_bar := ProgressBar.new()
var sp_amount := Label.new()
var skill_row := Control.new()  # skill slot ng kalaban: passive, active, ultimate
var skills := []  # [[id, info, kulay]]
var status_row := StatusRow.new()  # buff at debuff ng kalaban
var watched: Node  # mob na ipinapakita; dito galing ang cooldown ng active
var style := 0
var panel: StyleBoxFlat  # kahon sa likod; null kung walang kahon
var picture := SubViewportContainer.new()
var stage := SubViewport.new()
var camera := Camera3D.new()
var model: Node3D
var icon := TextureRect.new()  # PNG ng mob; kapalit ng 3D model kapag mayroon
var shown := 0  # instance id ng mob na nasa larawan


func _init() -> void:
	theme = HudStyle.theme()
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap sa mapa
	add_theme_constant_override("separation", 6)
	alignment = ALIGNMENT_CENTER
	custom_minimum_size.y = PICTURE.y
	for label in [title, amount, sp_amount]:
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
	sp_bar.show_percentage = false
	sp_bar.mouse_filter = MOUSE_FILTER_IGNORE
	sp_bar.custom_minimum_size.y = 14
	sp_bar.max_value = 100.0
	for part in [["background", Color(0, 0, 0, 0.5)], ["fill", Color("4f81bd")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = part[1]
		box.set_corner_radius_all(7)
		sp_bar.add_theme_stylebox_override(part[0], box)
	add_child(sp_bar)
	sp_amount.add_theme_font_size_override("font_size", 11)
	sp_bar.add_child(sp_amount)
	sp_amount.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	skill_row.mouse_filter = MOUSE_FILTER_IGNORE
	skill_row.draw.connect(_draw_skills)
	add_child(skill_row)
	add_child(status_row)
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
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	icon.size = PICTURE
	picture.add_child(icon)


func _set_skills(mob: Node) -> void:
	var own: Dictionary = mob.skills
	skills = []
	for id: String in own.get("p", []):
		skills.append([id, MobSkills.PASSIVES[id], Color("6a4a8a"), false])
	for id: String in own.get("a", []):
		skills.append([id, MobSkills.ACTIVES[id], Color("3f6fb5"), true])
	var ult: String = own.get("u", "")
	if ult:
		skills.append([ult, MobSkills.ACTIVES[ult], Color("a8473f"), true])
	skill_row.visible = not skills.is_empty()
	skill_row.queue_redraw()


# Isang kahon bawat skill; PNG mula sa assets/skills, o ang pangalan habang wala pa.
func _draw_skills() -> void:
	var gap := 3.0 if of_pet else 5.0
	var side := 27.0 if of_pet else 42.0  # kasya ang 5 sa lapad ng frame
	var wide := skills.size() * (side + gap) - gap
	var at := Vector2(0.0 if style == 3 else (skill_row.size.x - wide) / 2, 0)
	var font := HudStyle.theme().default_font
	for entry: Array in skills:
		var box := StyleBoxFlat.new()
		box.bg_color = entry[2]
		box.border_color = entry[2].lightened(0.35)
		box.set_border_width_all(1)
		box.set_corner_radius_all(7)
		var area := Rect2(at, Vector2(side, side))
		skill_row.draw_style_box(box, area)
		var path := "res://assets/skills/%s.png" % entry[0]
		if ResourceLoader.exists(path):
			skill_row.draw_texture_rect(HudStyle.art(path), area.grow(-2), false)
		else:
			var words: PackedStringArray = entry[1].name.split(" ")
			if of_pet:  # maliit ang kahon: unang titik lang
				var letters := ""
				for word in words:
					letters += word.left(1)
				skill_row.draw_string(font, at + Vector2(0, side / 2 + 5), letters, HORIZONTAL_ALIGNMENT_CENTER, side, 12, Color.WHITE)
			else:
				var top := side / 2 + 4 - (words.size() - 1) * 5.0
				for n in words.size():
					skill_row.draw_string(font, at + Vector2(1, top + n * 10), words[n], HORIZONTAL_ALIGNMENT_CENTER, side - 2, 9, Color.WHITE)
		if entry[3]:
			_mark_active(area, entry[0], font)
		at.x += side + gap


# Active: gintong gilid at bituin (passive ay wala). Habang lumalaban, madilim at may segundo kapag hindi pa handa.
func _mark_active(area: Rect2, id: String, font: Font) -> void:
	var left := 0.0
	if is_instance_valid(watched) and watched.angry:
		left = watched.waits.get(id, 0.0)
	if left > 0:
		skill_row.draw_rect(area.grow(-2), Color(0, 0, 0, 0.6))
		var number := Vector2(area.position.x, area.get_center().y + 5)
		skill_row.draw_string_outline(font, number, str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 14, 4, Color.BLACK)
		skill_row.draw_string(font, number, str(ceili(left)), HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 14, Color.WHITE)
	skill_row.draw_rect(area, Color("ffd84a"), false, 2.0)
	var badge := area.position + Vector2(area.size.x - 3, 3)
	var points := PackedVector2Array()
	for i in 10:  # limang-tulis na bituin
		points.append(badge + Vector2.UP.rotated(TAU * i / 10.0) * (area.size.x * (0.2 if i % 2 == 0 else 0.09)))
	skill_row.draw_colored_polygon(points, Color("ffd84a"))
	points.append(points[0])
	skill_row.draw_polyline(points, Color.BLACK, 1.0, true)


# Kasya ang buong mob kahit maliit (slime) o malaki (mini boss).
func _show_mob(mob: Node) -> void:
	if model:
		model.free()
		model = null
	var path := _icon_path(mob)
	icon.visible = path != ""
	if icon.visible:
		icon.texture = HudStyle.art(path)
		return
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


# Parehong PNG ng tactical map (assets/mobs/icons); "" kung wala pa. Boss: PNG ng mob na pinagbasehan.
func _icon_path(mob: Node) -> String:
	var title: String = mob.data.name
	icon.modulate = Color.WHITE
	# Elemental: sariling PNG (hal. fire_elemental.png) kung meron; kung wala, golem na kinulayan.
	if int(mob.get_meta("tier", -1)) == battle.bosses.ELEMENTAL and not ResourceLoader.exists("res://assets/mobs/icons/%s.png" % title.to_snake_case()):
		var list: Array = battle.bosses.MobRoster.LIST
		title = list[battle.continent % list.size()][battle.bosses.TIERS[battle.bosses.ELEMENTAL].source].DATA.name
		icon.modulate = battle.bosses.element()[1].lightened(0.4)
	for prefix in ["", "Elder ", "Giant ", "Ancient ", "Alpha "]:
		var path := "res://assets/mobs/icons/%s.png" % title.trim_prefix(prefix).to_snake_case()
		if (prefix == "" or title.begins_with(prefix)) and ResourceLoader.exists(path):
			return path
	return ""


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
	skill_row.custom_minimum_size.y = 27.0 if of_pet else 42.0
	skill_row.queue_redraw()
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
		_set_skills(mob)
	watched = mob
	skill_row.queue_redraw()  # gumagalaw ang cooldown
	status_row.side = 28.0 if of_pet else 36.0
	status_row.width = PET_WIDTH if of_pet else PLAYER_WIDTH
	var states: Dictionary = mob.fx
	status_row.source = func(): return StatusRow.from_fx(states)
	size.y = 0.0  # lumiliit ulit kapag mas kaunti ang skill ng bagong target
	# Bumababa kapag may status icons sa ilalim ng character frame.
	position.y = TOP + (34.0 if not of_pet and battle.hero_status.visible else 0.0)
	_place_picture()
	title.text = mob.get_meta("title")
	title.clip_text = true
	bar.max_value = mob.max_hp
	bar.value = mob.hp
	amount.text = "%d / %d" % [ceili(mob.hp), ceili(mob.max_hp)]
	sp_bar.value = mob.sp
	sp_amount.text = "SP %d / 100" % int(mob.sp)
	if style == 2 and not of_pet:  # Boss: may porsiyento
		amount.text += "  (%d%%)" % ceili(mob.hp * 100.0 / mob.max_hp)

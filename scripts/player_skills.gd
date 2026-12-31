# FILE: player_skills.gd
# PURPOSE: 3 tab x 10 skill slot ng player (5 column) sa ilalim ng View List, lahat may AUTO.
#          Ang laman ng slot ay galing sa Skill Book (skills.gd); BOOK sa kanang itaas para buksan.
# DEPENDS: battle.gd, controls.gd, skill_data.gd, hud_style.gd
# VERSION: v3 | 2026-12-30 | 3 ACT.SKILL at 3 PASS.SKILL tab, Skill Book
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const SkillData := preload("res://scripts/skill_data.gd")
const BOOK := Vector2(120, 34)  # button ng Skill Book sa tabi ng pamagat
const CELL := 76.0
const GAP := 8.0
const SCALE := 0.9  # medyo mas malaki kaysa pet skills
const TOP := 332.0  # ilalim ng View List at ng pamagat
const COLUMNS := 5
const SLOTS := 10  # bawat tab
const TABS := 3
const TAB_H := 36.0
const ON := Color("2f8a4a")

var battle: Node
var tab := 0
var passive := -1  # piniling PASS.SKILL tab; -1 = active skill ang nakikita
var info: PanelContainer  # window ng napindot na passive; null kung sarado


func _ready() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	var width := CELL * COLUMNS + GAP * (COLUMNS - 1)
	var height := TAB_H * 2 + GAP * 3 + CELL * 2
	offset_right = -12
	offset_left = offset_right - width
	offset_top = TOP
	offset_bottom = TOP + height
	pivot_offset = Vector2(width, 0)  # lumiit nang nakadikit sa kanan
	scale = Vector2.ONE * SCALE


func _process(_delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal
	if Engine.get_process_frames() % 6 == 0:  # iwas lag
		queue_redraw()


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * (CELL + GAP) + Vector2(0, TAB_H + GAP), Vector2(CELL, CELL))


func _tab(i: int) -> Rect2:
	var width := (size.x - GAP * (TABS - 1)) / TABS
	return Rect2(i * (width + GAP), 0, width, TAB_H)


func _pass_tab(i: int) -> Rect2:
	return Rect2(Vector2(_tab(i).position.x, size.y - TAB_H), _tab(i).size)


func _book() -> Rect2:
	return Rect2(Vector2(size.x - BOOK.x, -BOOK.y - 2), BOOK)


# Kasama sa napipindot ang hanay ng pamagat (nasa itaas ng panel).
func _has_point(point: Vector2) -> bool:
	return Rect2(0, -BOOK.y - 2, size.x, size.y + BOOK.y + 2).has_point(point)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	accept_event()
	if _book().has_point(event.position):
		battle._open_skill_book()
		return
	for i in TABS:
		if _tab(i).has_point(event.position):
			tab = i
			passive = -1
			return
		if _pass_tab(i).has_point(event.position):
			passive = i
			return
	for i in SLOTS:
		if not _cell(i).has_point(event.position):
			continue
		if passive >= 0:
			_show_info(battle.skills.slots.passive[passive * SLOTS + i])
			return
		if event.position.y - _cell(i).position.y > CELL - 30:  # ibabang bahagi = AUTO
			var n := tab * SLOTS + i
			battle.player_skill_auto[n] = not battle.player_skill_auto[n]
			battle._store()
		else:
			var id: String = battle.skills.slots.active[tab * SLOTS + i]
			if id == "class":
				battle.controls.skill_pressed = true
			elif id != "":
				battle.controls.cast = id


# Window na may impormasyon ng passive skill.
func _show_info(id: String) -> void:
	if is_instance_valid(info):
		info.queue_free()
	info = PanelContainer.new()
	info.theme = HudStyle.theme()
	var card := StyleBoxFlat.new()
	card.bg_color = Color(0.06, 0.08, 0.13, 0.97)
	card.border_color = Color("d9c08a")
	card.set_border_width_all(2)
	card.set_corner_radius_all(16)
	card.set_content_margin_all(18)
	info.add_theme_stylebox_override("panel", card)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 360
	column.add_theme_constant_override("separation", 10)
	info.add_child(column)
	var lines := [["EMPTY SLOT", 24, "d9c08a"], ["Equip a passive skill from the Skill Book.", 17, "ffffff"]]
	if id != "":
		var data: Dictionary = SkillData.SKILLS[id]
		lines = [[SkillData.title(id, battle.id), 24, "d9c08a"], [data.desc, 18, "ffffff"],
			["Passive: always active while equipped. No SP cost.", 15, "9fb0c8"], ["Learned at Lv %d" % data.level, 15, "9fb0c8"]]
	for line in lines:
		var label := Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", line[1])
		label.add_theme_color_override("font_color", Color(line[2]))
		column.add_child(label)
	var close := Button.new()
	close.text = "Close"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size.y = 48
	HudStyle.paint(close, Color("5a6072"))
	close.pressed.connect(info.queue_free)
	column.add_child(close)
	battle.ui.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info.grow_vertical = Control.GROW_DIRECTION_BOTH


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(16)
	draw_style_box(back, Rect2(-8, -40, size.x + 16, size.y + 48))
	var font := HudStyle.theme().default_font
	draw_string(font, Vector2(0, -13), "PLAYER SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("d9c08a"))
	var news: int = battle.skills.fresh.size()
	_box(_book(), Color("a8473f") if news else Color("7a5a2a"), 10)
	draw_string(font, _book().position + Vector2(0, 23), "BOOK", HORIZONTAL_ALIGNMENT_CENTER, BOOK.x, 18, Color.WHITE)
	if news:  # may bagong skill
		var mark := _book().position + Vector2(4, 4)
		draw_circle(mark, 12, Color.WHITE)
		draw_circle(mark, 10, Color("e0352b"))
		draw_string(font, mark + Vector2(-10, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 19, Color.WHITE)
	for i in TABS:
		_box(_tab(i), Color("3f6fb5") if passive < 0 and i == tab else Color("5a6072"), 8)
		draw_string(font, _tab(i).position + Vector2(0, 23), "ACT.SKILL %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, _tab(i).size.x, 16, Color.WHITE)
		_box(_pass_tab(i), Color("7a5a9a") if i == passive else Color("5a6072"), 8)
		draw_string(font, _pass_tab(i).position + Vector2(0, 23), "PASS.SKILL %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, _pass_tab(i).size.x, 16, Color.WHITE)
	for i in SLOTS:
		var n := tab * SLOTS + i if passive < 0 else passive * SLOTS + i
		var id: String = battle.skills.slots["active" if passive < 0 else "passive"][n]
		var at := _cell(i).position
		var cost: int = SkillData.SKILLS[id].get("sp", 0) if id != "" else 0
		var tint := Color(0, 0, 0, 0.35)
		if id != "":
			tint = Color("7a5a9a") if passive >= 0 else Color("3f6fb5") if _wait(id) <= 0 and battle.sp >= cost * (1.0 - battle.bonus("thrift")) else Color("5a6072")
		_box(_cell(i), tint, 14)
		var icon_at := at + Vector2(24, 12 if passive >= 0 else 3)
		draw_texture_rect(HudStyle.icon("skill" if id != "" else "lock"), Rect2(icon_at, Vector2(28, 28)), false, Color(1, 1, 1, 1.0 if id != "" else 0.3))
		if passive >= 0:  # passive: kusang gumagana, walang AUTO
			_text(at + Vector2(0, 62), SkillData.title(id, battle.id) if id != "" else "PASSIVE %d" % (i + 1), 11)
		else:
			if id != "":
				_text(at + Vector2(0, 43), "%s %d" % [SkillData.title(id, battle.id), cost], 11)
		if id != "" and battle.skills.fresh.has(id):
			_text(at + Vector2(20, 11), "NEW", 11)
		if passive >= 0:
			continue
		var on: bool = battle.player_skill_auto[tab * SLOTS + i]
		var chip := Rect2(at + Vector2(6, CELL - 28), Vector2(CELL - 12, 20))
		var style := StyleBoxFlat.new()
		style.bg_color = ON if on else Color(0, 0, 0, 0.55)
		style.set_corner_radius_all(8)
		draw_style_box(style, chip)
		draw_string(font, chip.position + Vector2(0, 15), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 13, Color.WHITE)
		var left := _wait(id) if id != "" else 0.0
		if left > 0:  # cooldown
			draw_rect(Rect2(at, Vector2(CELL, CELL - 30)), Color(0, 0, 0, 0.55))
			_text(at + Vector2(0, 34), str(ceili(left)), 28)


# Natitirang cooldown; ang class skill ay nasa controls.
func _wait(id: String) -> float:
	return battle.controls.skill_wait if id == "class" else battle.skills.wait.get(id, 0.0)


func _box(area: Rect2, tint: Color, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = tint.darkened(0.45)
	style.border_width_bottom = 4
	style.set_corner_radius_all(radius)
	draw_style_box(style, area)


func _text(at: Vector2, text: String, font_size: int) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL, font_size, Color.WHITE)

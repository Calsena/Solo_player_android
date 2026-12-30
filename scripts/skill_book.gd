# FILE: skill_book.gd
# PURPOSE: Skill Book (layout B): icon ng mga skill sa kaliwa, detalye sa gitna, mga slot sa kanan. Naka-pause ang laban.
# DEPENDS: equipment.gd (mga helper), skills.gd, skill_data.gd
# VERSION: v2 | 2026-12-31 | layout B: detalye sa gitna
extends "res://scripts/equipment.gd"

const SkillData := preload("res://scripts/skill_data.gd")
const KINDS := ["active", "passive", "pet"]
const PICKED := Color("3f6fa8")
const GOLD := Color("d9c08a")
const DARK := Color("141722")
const SOFT := Color("c3cde0")
const LEFT := Rect2(32, 86, 340, 610)
const MIDDLE := Rect2(392, 86, 536, 610)
const RIGHT := Rect2(948, 86, 300, 610)
# Hugis ng icon ng skill, sa 24 x 24 na guhit: [kulay, mga punto].
const SHAPES := {
	"class": ["ffb13b", [12, 1, 14.6, 7.2, 21, 5, 18.2, 10.9, 23, 14, 16.6, 15.2, 17, 22, 12, 17.6, 7, 22, 7.4, 15.2, 1, 14, 5.8, 10.9, 3, 5, 9.4, 7.2]],
	"power_strike": ["8fe0ff", [13, 2, 4, 14, 10, 14, 9, 22, 18, 10, 12, 10]],
	"first_aid": ["7dff8a", [9, 3, 15, 3, 15, 9, 21, 9, 21, 15, 15, 15, 15, 21, 9, 21, 9, 15, 3, 15, 3, 9, 9, 9]],
	"toughness": ["c58bff", [12, 2, 21, 5, 20, 14, 12, 22, 4, 14, 3, 5]],
	"might": ["ff7a6b", [12, 1, 16, 6, 14, 6, 14, 15, 19, 15, 19, 18, 14, 18, 14, 23, 10, 23, 10, 18, 5, 18, 5, 15, 10, 15, 10, 6, 8, 6]],
}

var kind := "active"
var page := 0  # ACT/PASS.SKILL 1-3
var picked := ""  # skill na nasa detalye
var armed := false  # pinili sa listahan: ang susunod na pindot sa slot ay ilalagay ito


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	color = Color(0.11, 0.12, 0.17, 0.97)
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -BOARD.x / 2
	board.offset_right = BOARD.x / 2
	board.offset_top = -BOARD.y / 2
	board.offset_bottom = BOARD.y / 2
	_text(board, "%s's Skill Book" % battle.hero_name, Vector2(32, 18), 32, Color.WHITE)
	_button(board, "X", Rect2(1176, 14, 72, 56), Color("a8473f")).pressed.connect(func():
		battle.skills.fresh.clear()  # nakita na
		battle._store()
		get_tree().paused = false
		queue_free())
	board.add_child(content)
	_fill()


func _fill() -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()
	var mine := _mine()
	if not mine.has(picked):  # may laman agad ang detalye
		picked = mine[0] if mine else ""
		armed = false
	_box(LEFT, DARK)
	_box(MIDDLE, SLOT_COLOR)
	_box(RIGHT, DARK)
	_fill_list(mine)
	if kind == "pet":
		_centered("No pet skills yet.", 250, 24, SOFT)
		return
	_fill_detail()
	_fill_slots()


# Natutunang skill ng napiling uri.
func _mine() -> Array:
	return battle.skills.learned.filter(func(skill): return SkillData.SKILLS[skill].type == kind)


# Kaliwa: ACTIVE / PASSIVE / PET at mga icon.
func _fill_list(mine: Array) -> void:
	for i in KINDS.size():
		var tab_button := _button(content, KINDS[i].to_upper(), Rect2(48 + i * 105, 102, 98, 52), PICKED if KINDS[i] == kind else SLOT_COLOR)
		tab_button.add_theme_font_size_override("font_size", 16)
		tab_button.pressed.connect(func():
			kind = KINDS[i]
			page = 0
			picked = ""
			_fill())
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(48, 170)
	scroll.size = Vector2(308, 510)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for skill in mine:
		var button := _button(grid, "", Rect2(0, 0, 94, 94), PICKED if skill == picked else SLOT_COLOR)
		button.custom_minimum_size = Vector2(94, 94)
		button.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
		if skill == picked:
			HudStyle.paint(button, PICKED, GOLD)
		_icon(button, skill, Rect2(21, 16, 52, 52))
		if battle.skills.fresh.has(skill):
			_text(button, "NEW", Vector2(52, 2), 14, Color("ffd84a"))
		button.pressed.connect(func():
			picked = skill
			armed = true
			var at: int = battle.skills.slot_of(skill)
			if at >= 0:
				page = at / 10
			_fill.call_deferred())


# Gitna: malaking icon, paliwanag, numero, at mga button.
func _fill_detail() -> void:
	if picked == "":
		_centered("No %s skills yet." % kind, 250, 24, SOFT)
		return
	var info: Dictionary = SkillData.SKILLS[picked]
	var at: int = battle.skills.slot_of(picked)
	_icon(content, picked, Rect2(MIDDLE.get_center().x - 70, 116, 140, 140))
	_centered(SkillData.title(picked, battle.id), 270, 44, Color.WHITE)
	_centered(info.desc, 334, 20, SOFT)
	var chips := []
	if info.has("sp"):
		chips.append("SP %d" % info.sp)
		chips.append("CD %ds" % info.get("cd", 6))  # class skill: 6s (player_attack.gd)
	chips.append("Lv %d" % info.level)
	var x := MIDDLE.get_center().x - (chips.size() * 108 - 12) / 2.0
	for chip in chips:
		_box(Rect2(x, 378, 96, 46), DARK)
		_line(chip, Rect2(x, 378, 96, 46), 18, Color.WHITE)
		x += 108
	var short := "ACT" if kind == "active" else "PASS"
	var where := "In %s.SKILL %d, slot %d" % [short, at / 10 + 1, at % 10 + 1] if at >= 0 else "Not in a slot yet"
	_centered(where, 446, 18, GOLD)
	var empty := _free_slot()
	if at < 0 and empty < 0:
		_centered("This page is full: tap the slot to replace.", 550, 18, SOFT)
		armed = true
	elif armed:
		_centered("Or tap a slot on the right.", 550, 18, SOFT)
	var put := _button(content, "Put in slot", Rect2(454, 604, 200, 64), Color("2f8a4a"))
	put.disabled = at >= 0 or empty < 0
	put.pressed.connect(func():
		battle.skills.equip(picked, empty)
		armed = false
		_saved())
	var remove := _button(content, "Remove", Rect2(666, 604, 200, 64), Color("5a6072"))
	remove.disabled = at < 0
	for button in [put, remove]:
		button.modulate.a = 0.4 if button.disabled else 1.0  # kita na hindi puwede
	remove.pressed.connect(func():
		battle.skills.unequip(picked)
		armed = false
		_saved())


# Unang bakanteng slot sa nakabukas na page; -1 kung puno.
func _free_slot() -> int:
	for i in 10:
		if battle.skills.slots[kind][page * 10 + i] == "":
			return page * 10 + i
	return -1


# Kanan: 3 tab at 10 slot (2 column).
func _fill_slots() -> void:
	var short := "ACT" if kind == "active" else "PASS"
	for i in 3:
		var tab_button := _button(content, "%s %d" % [short, i + 1], Rect2(962 + i * 93, 102, 86, 52), PICKED if i == page else SLOT_COLOR)
		tab_button.add_theme_font_size_override("font_size", 16)
		tab_button.pressed.connect(func():
			page = i
			_fill())
	for i in 10:
		var n := page * 10 + i
		var skill: String = battle.skills.slots[kind][n]
		var text: String = SkillData.title(skill, battle.id) if skill != "" else str(i + 1)
		var tint: Color = SLOT_COLOR if skill == "" else WORN_COLOR
		var slot := _button(content, text, Rect2(962 + (i % 2) * 138, 170 + (i / 2) * 103, 134, 92), tint)
		slot.add_theme_font_size_override("font_size", 17)
		if skill != "" and skill == picked:
			HudStyle.paint(slot, tint, GOLD)
		slot.pressed.connect(_tap_slot.bind(n))


# May piniling skill sa listahan = ilagay dito; kung wala = ipakita ang laman ng slot.
func _tap_slot(n: int) -> void:
	var there: String = battle.skills.slots[kind][n]
	if armed and picked != "" and there != picked:
		battle.skills.equip(picked, n)
		armed = false
		_saved()
		return
	if there != "":
		picked = there
	armed = false
	_fill.call_deferred()


func _saved() -> void:
	if kind == "passive":
		battle._stats_changed()  # bagong Max HP at Attack; nagse-save na rin
	else:
		battle._store()
	_fill.call_deferred()  # huwag burahin ang button habang pinipindot pa


func _box(area: Rect2, tint: Color) -> void:
	var panel := Panel.new()
	panel.position = area.position
	panel.size = area.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(20 if area.size.y > 100 else 12)
	panel.add_theme_stylebox_override("panel", style)
	content.add_child(panel)


# Isang linya na nakagitna sa loob ng "area".
func _line(text: String, area: Rect2, font_size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = area.position
	label.size = area.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	content.add_child(label)


func _centered(text: String, y: float, font_size: int, tint: Color) -> void:
	_line(text, Rect2(MIDDLE.position.x, y, MIDDLE.size.x, font_size * 1.6), font_size, tint)


# Iginuguhit ang hugis ng skill sa loob ng "area".
func _icon(parent: Control, skill: String, area: Rect2) -> void:
	var shape := Polygon2D.new()
	var raw: Array = SHAPES.get(skill, SHAPES["class"])[1]
	var points := PackedVector2Array()
	for i in range(0, raw.size(), 2):
		points.append(Vector2(raw[i], raw[i + 1]) * area.size / 24.0)
	shape.polygon = points
	shape.color = Color(SHAPES.get(skill, SHAPES["class"])[0])
	shape.position = area.position
	shape.antialiased = true
	parent.add_child(shape)

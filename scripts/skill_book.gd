# FILE: skill_book.gd
# PURPOSE: Skill Book: listahan ng natutunang skill at paglalagay sa mga slot. Naka-pause ang laban.
# DEPENDS: equipment.gd (mga helper), skills.gd, skill_data.gd
# VERSION: v1 | 2026-12-30 | bago
extends "res://scripts/equipment.gd"

const SkillData := preload("res://scripts/skill_data.gd")
const KINDS := ["active", "passive", "pet"]
const PICKED := Color("3f6fa8")

var kind := "active"
var page := 0  # ACT/PASS.SKILL 1-3
var picked := ""  # napiling skill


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
	_button(board, "X", Rect2(1180, 14, 72, 56), Color("a8473f")).pressed.connect(func():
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
	for i in KINDS.size():
		var tab_button := _button(content, KINDS[i].to_upper(), Rect2(64 + i * 196, 84, 184, 56), PICKED if KINDS[i] == kind else SLOT_COLOR)
		tab_button.pressed.connect(func():
			kind = KINDS[i]
			page = 0
			picked = ""
			_fill())
	if kind == "pet":
		_text(content, "Wala pang pet skill.", Vector2(64, 180), 24, Color("9fb0c8"))
		return
	_fill_list()
	_fill_slots()


# Kaliwa: lahat ng natutunan ng napiling uri.
func _fill_list() -> void:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(64, 160)
	scroll.size = Vector2(580, 530)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	var short := "ACT" if kind == "active" else "PASS"
	for skill in battle.skills.learned:
		var info: Dictionary = SkillData.SKILLS[skill]
		if info.type != kind:
			continue
		var at: int = battle.skills.slot_of(skill)
		var where := "%s.SKILL %d, slot %d" % [short, at / 10 + 1, at % 10 + 1] if at >= 0 else "wala sa slot"
		var note := "  NEW" if battle.skills.fresh.has(skill) else ""
		var button := _button(list, "%s%s\n%s  |  %s" % [SkillData.title(skill, battle.id), note, info.desc, where], Rect2(0, 0, 570, 72), PICKED if skill == picked else SLOT_COLOR)
		button.custom_minimum_size = Vector2(570, 72)
		button.add_theme_font_size_override("font_size", 18)
		button.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
		button.pressed.connect(func():
			picked = skill
			if at >= 0:
				page = at / 10
			_fill.call_deferred())


# Kanan: 10 slot ng napiling page.
func _fill_slots() -> void:
	var short := "ACT" if kind == "active" else "PASS"
	for i in 3:
		var tab_button := _button(content, "%s.SKILL %d" % [short, i + 1], Rect2(672 + i * 184, 160, 172, 56), PICKED if i == page else SLOT_COLOR)
		tab_button.pressed.connect(func():
			page = i
			_fill())
	for i in 10:
		var n := page * 10 + i
		var skill: String = battle.skills.slots[kind][n]
		var text: String = SkillData.title(skill, battle.id) if skill != "" else str(i + 1)
		var tint: Color = SLOT_COLOR if skill == "" else PICKED if skill == picked else WORN_COLOR
		var slot := _button(content, text, Rect2(672 + (i % 5) * 110, 232 + (i / 5) * 100, 100, 88), tint)
		slot.add_theme_font_size_override("font_size", 15)
		slot.pressed.connect(_tap_slot.bind(n))
	var help := "Pindutin ang skill, tapos ang slot na paglalagyan." if picked == "" else "Napili: %s. Pindutin ang slot." % SkillData.title(picked, battle.id)
	_text(content, help, Vector2(672, 444), 20, Color("d9c08a"))
	if picked != "" and battle.skills.slot_of(picked) >= 0:
		_button(content, "Alisin sa slot", Rect2(672, 486, 220, 56), Color("5a6072")).pressed.connect(func():
			battle.skills.unequip(picked)
			_saved())


func _tap_slot(n: int) -> void:
	if picked == "":
		picked = battle.skills.slots[kind][n]
		_fill.call_deferred()
		return
	battle.skills.equip(picked, n)
	picked = ""
	_saved()


func _saved() -> void:
	if kind == "passive":
		battle._stats_changed()  # bagong Max HP at Attack; nagse-save na rin
	else:
		battle._store()
	_fill.call_deferred()  # huwag burahin ang button habang pinipindot pa

# FILE: pet_skills.gd
# PURPOSE: 8 skill slot ng pet (2 column) sa ilalim ng character frame.
#          1 = Pet (summon), 2 = bakante, 3 = Pet Attack, 4 = Pet Follow, 5-6 = passive, 7-8 = active + AUTO.
# DEPENDS: battle.gd, pet.gd, hud_style.gd, respawn_clock.gd
# VERSION: v2 | 2026-12-30 | 8 slots
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const RespawnClock := preload("res://scripts/respawn_clock.gd")
const CELL := 50.0  # hanggang dito lang para hindi sumagi sa joystick
const GAP := 4.0
const COLUMNS := 2
const SLOTS := 8
const TOP := 170.0  # ilalim ng character frame at ng pamagat
const DIM := Color(0, 0, 0, 0.35)
const IDLE := Color("5a6072")
const ON := Color("2f8a4a")

var battle: Node
var picker: PanelContainer  # listahan ng pet sa bag; null kung sarado
var rows: Array[Button] = []


func _ready() -> void:
	position = Vector2(12, TOP)
	size = Vector2(CELL * COLUMNS + GAP, (CELL + GAP) * 4 - GAP)


func _process(_delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal
	_refresh_picker()
	queue_redraw()


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * (CELL + GAP), Vector2(CELL, CELL))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	for i in SLOTS:
		if _cell(i).has_point(event.position):
			_press(i, event.position.y - _cell(i).position.y)
			accept_event()


func _press(slot: int, y: float) -> void:
	var pet: RefCounted = battle.pet
	match slot:
		0:
			_toggle_picker()
		2:  # Pet Attack: itutok ang pet sa target
			battle.pet_follow = false
			pet.toggle_lock(battle)
			battle._store()
		3:  # Pet Follow
			battle.pet_follow = not battle.pet_follow
			if battle.pet_follow:
				pet.prey = null
				pet.locked = null
			battle._store()
		6, 7:
			if y > CELL - 20:  # ibabang bahagi = AUTO
				battle.pet_skill_auto[slot - 6] = not battle.pet_skill_auto[slot - 6]
				battle._store()
			else:
				battle._popup(battle.hero.position, "No pet skill yet", Color("9fb0c8"))


func _toggle_picker() -> void:
	if picker:
		picker.queue_free()
		picker = null
		return
	if battle.pet.resting.is_empty():
		battle._popup(battle.hero.position, "No pet in your bag", Color("9fb0c8"))
		return
	picker = PanelContainer.new()
	picker.theme = HudStyle.theme()
	picker.position = Vector2(size.x + 8, 0)
	add_child(picker)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(250, minf(battle.pet.resting.size() * 52.0, 208.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	picker.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	rows = []
	for i in battle.pet.resting.size():
		var button := Button.new()
		button.custom_minimum_size.y = 48
		button.focus_mode = Control.FOCUS_NONE
		HudStyle.paint(button, ON)
		button.pressed.connect(_summon.bind(i))
		list.add_child(button)
		rows.append(button)
	_refresh_picker()


func _refresh_picker() -> void:
	if not picker:
		return
	var resting: Array = battle.pet.resting
	if resting.size() != rows.size():  # may bagong namatay o na-summon: isara
		_toggle_picker()
		return
	for i in rows.size():
		var left: int = battle.pet.rest_left(resting[i])
		var note := "Lv %d" % resting[i].level if left == 0 else "CD " + RespawnClock.format(left)
		rows[i].text = "%s  %s" % [resting[i].form.name, note]
		rows[i].disabled = left > 0


func _summon(index: int) -> void:
	if battle.hero.hp <= 0:
		return
	if not battle.is_clear():
		battle._popup(battle.hero.position, "In battle: get clear first", Color("ff6b5e"))
		return
	battle.pet.summon(battle, index)
	_toggle_picker()


func _draw() -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, Vector2(0, -5), "PET SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, 5, Color.BLACK)
	draw_string(font, Vector2(0, -5), "PET SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("d9c08a"))
	var pet: RefCounted = battle.pet
	_slot(0, ON if not pet.form.is_empty() else IDLE, pet.title().get_slice(" ", 0), "Lv %d" % pet.level)
	_slot(1, DIM, "", "")
	_slot(2, ON if is_instance_valid(pet.locked) else IDLE, "PET", "ATTACK")
	_slot(3, ON if battle.pet_follow else IDLE, "PET", "FOLLOW")
	for i in [4, 5]:
		_slot(i, DIM, "PASSIVE", "-")
	for i in [6, 7]:
		_slot(i, IDLE, "SKILL %d" % (i - 5), "")
		var chip := Rect2(_cell(i).position + Vector2(4, CELL - 19), Vector2(CELL - 8, 15))
		draw_rect(chip, ON if battle.pet_skill_auto[i - 6] else Color(0, 0, 0, 0.5))
		draw_string(font, chip.position + Vector2(0, 12), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 11, Color.WHITE)


func _slot(i: int, tint: Color, top: String, bottom: String) -> void:
	var font := HudStyle.theme().default_font
	var rect := _cell(i)
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color("8fe0ff")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	draw_style_box(style, rect)
	draw_string(font, rect.position + Vector2(2, 21), top, HORIZONTAL_ALIGNMENT_CENTER, CELL - 4, 11, Color.WHITE)
	draw_string(font, rect.position + Vector2(2, 38), bottom, HORIZONTAL_ALIGNMENT_CENTER, CELL - 4, 11, Color.WHITE)

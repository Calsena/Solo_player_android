# FILE: pet_skills.gd
# PURPOSE: 8 skill slot ng pet (4 column) sa ilalim ng character frame.
#          1 = Pet (summon), 2 = Pet Attack + AUTO, 3 = Protect + AUTO,
#          4 = Follow + AUTO, 5-6 = passive, 7-8 = active + AUTO.
# DEPENDS: battle.gd, pet.gd, hud_style.gd, respawn_clock.gd
# VERSION: v7 | 2026-12-30 | listahan ng pet CD: 7 s tapos dahan-dahang nawawala
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const RespawnClock := preload("res://scripts/respawn_clock.gd")
const CELL := 76.0
const GAP := 8.0
const COLUMNS := 4  # 2 hanay lang para lumaki nang hindi sumasagi sa joystick
const SLOTS := 8
const TOP := 176.0
const SCALE := 0.8  # liit o laki ng buong panel  # ilalim ng character frame at ng pamagat
const PICKER_SHOW := 7.0  # segundo na kita ang listahan ng pet at CD
const PICKER_FADE := 1.5  # segundo ng dahan-dahang pagkawala
const DIM := Color(0, 0, 0, 0.35)
const IDLE := Color("5a6072")
const ON := Color("2f8a4a")
const SKILL := Color("3f6fb5")

var battle: Node
var home := Vector2(12, TOP)  # puwesto kapag nakalabas; galing sa battle
var slide := 1.0  # 0 = nakatago (slide_handle.gd)
var picker: PanelContainer  # listahan ng pet sa bag; null kung sarado
var rows: Array[Button] = []


func _ready() -> void:
	position = Vector2(12, TOP)
	scale = Vector2.ONE * SCALE
	size = Vector2(CELL * COLUMNS + GAP * (COLUMNS - 1), (CELL + GAP) * 2 - GAP)


func _process(_delta: float) -> void:
	visible = battle.controls.visible and slide > 0.0  # nakatago habang may ritwal o naka-slide
	position = home - Vector2((1.0 - slide) * 60.0, 0)
	modulate.a = slide
	if picker and slide < 1.0:
		_toggle_picker()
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
		1:  # Pet Attack: itutok ang pet sa target; ibabang bahagi = Auto Attack
			if y > CELL - 30:
				battle.pet_auto = not battle.pet_auto
				if battle.pet_auto:
					battle.pet_follow = false
			else:
				battle.pet_follow = false
				pet.toggle_lock(battle)
			battle._store()
		3:  # Pet Follow
			battle.pet_follow = not battle.pet_follow
			if battle.pet_follow:
				pet.prey = null
				pet.locked = null
			battle._store()
		2:  # Auto Protect
			battle.pet_protect = not battle.pet_protect
			if battle.pet_protect:
				battle.pet_follow = false
			battle._store()
		6, 7:
			if y > CELL - 30:  # ibabang bahagi = AUTO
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
	picker.z_index = 1  # nasa ibabaw ng enemy frame
	picker.scale = Vector2.ONE / SCALE  # normal ang laki ng listahan
	picker.position = Vector2(0, size.y + 16)  # sa ilalim; nasa kanan na ng pet frame ang panel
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
	var fade := picker.create_tween()
	fade.tween_interval(PICKER_SHOW)
	fade.tween_property(picker, "modulate:a", 0.0, PICKER_FADE)
	fade.tween_callback(_toggle_picker)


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
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(16)
	draw_style_box(back, Rect2(-8, -28, size.x + 16, size.y + 36))
	var font := HudStyle.theme().default_font
	draw_string_outline(font, Vector2(0, -9), "PET SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 5, Color.BLACK)
	draw_string(font, Vector2(0, -9), "PET SKILLS", HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color("d9c08a"))
	var pet: RefCounted = battle.pet
	var locked := is_instance_valid(pet.locked)
	var tamed: bool = not pet.form.is_empty()
	_slot(0, ON if tamed else IDLE, tamed)
	_paw(0)
	_label(0, pet.title().get_slice(" ", 0), 56)
	_label(0, "Lv %d" % pet.level, 70)
	_slot(1, ON if locked else IDLE, locked)
	_icon(1, "attack", 30, 4, 1.0)
	_label(1, "ATTACK", 44)
	_auto_chip(1, battle.pet_auto)
	_slot(2, ON if battle.pet_protect else IDLE, battle.pet_protect)
	_paw(2, 18, 0.7)
	_label(2, "PROTECT", 44)
	_auto_chip(2, battle.pet_protect)
	_slot(3, ON if battle.pet_follow else IDLE, battle.pet_follow)
	_paw(3, 18, 0.7)
	_label(3, "FOLLOW", 44)
	_auto_chip(3, battle.pet_follow)
	for i in [4, 5]:
		_slot(i, DIM, false)
		_icon(i, "lock", 36, 12, 0.35)
		_label(i, "PASSIVE %d" % (i - 3), 66)
	for i in [6, 7]:
		var on: bool = battle.pet_skill_auto[i - 6]
		_slot(i, SKILL, on)
		_icon(i, "skill", 30, 4, 1.0)
		_label(i, "SKILL %d" % (i - 5), 44)
		_auto_chip(i, on)


func _auto_chip(i: int, on: bool) -> void:
	var chip := StyleBoxFlat.new()
	chip.bg_color = ON if on else Color(0, 0, 0, 0.55)
	chip.set_corner_radius_all(8)
	var area := Rect2(_cell(i).position + Vector2(6, CELL - 28), Vector2(CELL - 12, 20))
	draw_style_box(chip, area)
	draw_string(HudStyle.theme().default_font, area.position + Vector2(0, 15), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 13, Color.WHITE)


# 3D na kahon gaya ng ibang button; gintong gilid kapag naka-ON.
func _slot(i: int, tint: Color, active: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.border_color = Color("ffd84a") if active else tint.darkened(0.45)
	style.set_border_width_all(3 if active else 1)
	style.border_width_bottom = 6
	style.set_corner_radius_all(14)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	draw_style_box(style, _cell(i))


func _icon(i: int, id: String, side: float, top: float, alpha: float) -> void:
	var at := _cell(i).position + Vector2((CELL - side) / 2, top)
	draw_texture_rect(HudStyle.icon(id), Rect2(at, Vector2(side, side)), false, Color(1, 1, 1, alpha))


# Bakas ng paa: icon ng pet, Follow, at Protect.
func _paw(i: int, y := 28.0, grow := 1.0) -> void:
	var at := _cell(i).position + Vector2(CELL / 2, y)
	draw_circle(at + Vector2(0, 5) * grow, 10 * grow, Color.WHITE)
	for toe: Vector2 in [Vector2(-14, -4), Vector2(-6, -13), Vector2(6, -13), Vector2(14, -4)]:
		draw_circle(at + toe * grow, 5 * grow, Color.WHITE)


func _label(i: int, text: String, y: float) -> void:
	var font := HudStyle.theme().default_font
	var at := _cell(i).position + Vector2(3, y)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL - 6, 13, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, CELL - 6, 13, Color.WHITE)

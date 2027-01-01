# FILE: pet_skills.gd
# PURPOSE: 8 skill slot ng pet (4 column) sa ilalim ng character frame.
#          1 = Pet (summon), 2 = Pet Attack + AUTO, 3 = Protect + AUTO,
#          4 = Follow + AUTO, 5-6 = passive, 7-8 = active + AUTO.
# DEPENDS: battle.gd, pet.gd, hud_style.gd, respawn_clock.gd
# VERSION: v9 | 2026-12-31 | "PET SUMMONING" card: 4 s tapos dahan-dahang nawawala
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const RespawnClock := preload("res://scripts/respawn_clock.gd")
const CELL := 76.0
const GAP := 8.0
const COLUMNS := 4  # 2 hanay lang para lumaki nang hindi sumasagi sa joystick
const SLOTS := 8  # +1 (ika-9) kapag may ultimate ang pet
const TOP := 176.0
const SCALE := 0.95  # pinakamalaking laki ng buong panel; lumiliit lang kung aabot sa Settings
const SETTINGS_GAP := 320.0  # pixel mula sa kanan ng screen: hanggang dito lang ang panel
const PICKER_SHOW := 4.0  # segundo na kita ang listahan ng pet at CD
const ROW := Vector2(284, 60)  # laki ng bawat pet sa listahan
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
	size.x = (CELL + GAP) * (5 if _has_ult() else COLUMNS) - GAP
	var room := get_viewport_rect().size.x - SETTINGS_GAP - home.x
	scale = Vector2.ONE * clampf(room / (size.x + 8), 0.75, SCALE)
	position = home - Vector2((1.0 - slide) * 60.0, 0)
	modulate.a = slide
	if picker and slide < 1.0:
		_toggle_picker()
	_refresh_picker()
	if Engine.get_process_frames() % 6 == 0:  # iwas lag
		queue_redraw()


func _has_ult() -> bool:
	return battle.pet.skills().u != ""


func _cell(i: int) -> Rect2:
	if i == SLOTS:  # ultimate: ikalimang column, ibabang hanay
		return Rect2(Vector2(COLUMNS, 1) * (CELL + GAP), Vector2(CELL, CELL))
	return Rect2(Vector2(i % COLUMNS, i / COLUMNS) * (CELL + GAP), Vector2(CELL, CELL))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	for i in SLOTS + (1 if _has_ult() else 0):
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
		4, 5:  # passive: paliwanag
			var own: Array = pet.skills().p
			var text := "No passive"
			if slot - 4 < own.size():
				var info: Dictionary = MobSkills.PASSIVES[own[slot - 4]]
				var at: int = pet.rank(own[slot - 4])
				text = "%s: %s" % [pet.ranked(own[slot - 4], info.name), info.desc]
				if at > 0:
					text += " (+%d%%)" % (at * 3)
			battle._popup(battle.hero.position, text, Color("d9c08a"))
		6, 7, 8:
			if y > CELL - 30:  # ibabang bahagi = AUTO
				battle.pet_skill_auto[slot - 6] = not battle.pet_skill_auto[slot - 6]
				battle._store()
			elif pet.skill_at(slot - 6) == "":
				battle._popup(battle.hero.position, "No skill in this slot", Color("9fb0c8"))
			else:
				pet.use_skill(battle, slot - 6, true)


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
	picker.scale = Vector2.ONE / scale  # normal ang laki ng listahan
	picker.position = Vector2(0, size.y + 16)  # sa ilalim; nasa kanan na ng pet frame ang panel
	var card := _box(Color(0.06, 0.08, 0.13, 0.95), Color("d9c08a"), 2, 16)
	card.set_content_margin_all(10)
	card.shadow_color = Color(0, 0, 0, 0.45)
	card.shadow_size = 8
	picker.add_theme_stylebox_override("panel", card)
	add_child(picker)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	picker.add_child(column)
	var title := Label.new()
	title.text = "PET SUMMONING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color("d9c08a"))
	column.add_child(title)
	var scroll := ScrollContainer.new()
	var shown := mini(battle.pet.resting.size(), 3)
	scroll.custom_minimum_size = Vector2(ROW.x, shown * (ROW.y + 6) - 6)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	rows = []
	for i in battle.pet.resting.size():
		var button := Button.new()
		button.custom_minimum_size = ROW
		button.focus_mode = Control.FOCUS_NONE
		var ready := _box(Color("1f4a35"), Color("5ee07f"), 2, 12)
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, ready)
		button.add_theme_stylebox_override("disabled", _box(Color("222838"), Color("4a5270"), 1, 12))
		button.pressed.connect(_summon.bind(i))
		button.draw.connect(_draw_row.bind(button, i))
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
		rows[i].disabled = battle.pet.rest_left(resting[i]) > 0
		rows[i].queue_redraw()


func _box(fill: Color, edge: Color, width: int, round_by: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(round_by)
	return style


# Isang hanay: paw, pangalan at Lv, tapos SUMMON kung handa o orasan + bar kung naka-CD.
func _draw_row(button: Button, i: int) -> void:
	if i >= battle.pet.resting.size():
		return
	var entry: Dictionary = battle.pet.resting[i]
	var left: int = battle.pet.rest_left(entry)
	var font := HudStyle.theme().default_font
	var faded := Color(1, 1, 1, 0.55) if left > 0 else Color.WHITE
	var paw := Vector2(27, 31)
	button.draw_circle(Vector2(27, 29), 20, Color(0, 0, 0, 0.35))
	button.draw_circle(paw + Vector2(0, 3), 7, faded)
	for toe: Vector2 in [Vector2(-10, -4), Vector2(-4, -10), Vector2(4, -10), Vector2(10, -4)]:
		button.draw_circle(paw + toe, 3.5, faded)
	button.draw_string(font, Vector2(56, 26), entry.form.name, HORIZONTAL_ALIGNMENT_LEFT, 118, 16, faded)
	button.draw_string(font, Vector2(56, 46), "Lv %d" % entry.level, HORIZONTAL_ALIGNMENT_LEFT, 118, 13, Color("9fb0c8"))
	if left == 0:
		button.draw_style_box(_box(Color("2f8a4a"), Color("ffd84a"), 1, 9), Rect2(180, 16, 92, 28))
		button.draw_string(font, Vector2(180, 35), "SUMMON", HORIZONTAL_ALIGNMENT_CENTER, 92, 14, Color.WHITE)
		return
	button.draw_texture_rect(HudStyle.icon("clock"), Rect2(182, 12, 22, 22), false)
	button.draw_string(font, Vector2(206, 30), RespawnClock.format(left), HORIZONTAL_ALIGNMENT_CENTER, 68, 16, Color("ffd84a"))
	var bar := Rect2(182, 42, 90, 7)  # napupuno habang papalapit na
	button.draw_style_box(_box(Color(0, 0, 0, 0.55), Color.BLACK, 0, 3), bar)
	var done := clampf(1.0 - float(left) / battle.pet.REST, 0.0, 1.0)
	if done > 0.0:
		button.draw_style_box(_box(Color("e8a33d"), Color.BLACK, 0, 3), Rect2(bar.position, Vector2(maxf(bar.size.x * done, 6), bar.size.y)))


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
	var own: Array = pet.skills().p
	for i in [4, 5]:
		var id: String = own[i - 4] if i - 4 < own.size() else ""
		_slot(i, Color("6a4a8a") if id else DIM, false)
		if id:
			_art(i, id, "skill", 30, 4)
			_name(i, MobSkills.PASSIVES[id].name, 50)
			_rank_chip(i, pet.rank(id))
		else:
			_icon(i, "lock", 36, 12, 0.35)
			_label(i, "PASSIVE %d" % (i - 3), 66)
	for i in [6, 7] + ([8] if _has_ult() else []):
		var id: String = pet.skill_at(i - 6)
		var on: bool = battle.pet_skill_auto[i - 6]
		_slot(i, (Color("a8473f") if i == 8 else SKILL) if id else DIM, on)
		if id:
			_art(i, id, "skill", 22, 3)
			_name(i, MobSkills.ACTIVES[id].name, 34)
			_rank_chip(i, pet.rank(id))
			var left: float = pet.waits.get(id, 0.0)
			if left > 0:
				draw_rect(Rect2(_cell(i).position, Vector2(CELL, CELL - 30)), Color(0, 0, 0, 0.65))
				_label(i, str(ceili(left)), 30)
		else:
			_icon(i, "lock", 30, 6, 0.35)
			_label(i, "SKILL %d" % (i - 5), 44)
		_auto_chip(i, on)


# Rank ng skill sa kaliwang-itaas ng button.
func _rank_chip(i: int, at: int) -> void:
	if at == 0:
		return
	var font := HudStyle.theme().default_font
	var spot := _cell(i).position + Vector2(5, 14)
	draw_string_outline(font, spot, MobSkills.roman(at), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color.BLACK)
	draw_string(font, spot, MobSkills.roman(at), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffd84a"))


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


# Sariling PNG sa assets/skills/<pangalan>.png; kung wala pa, ang karaniwang icon.
func _art(i: int, id: String, other: String, side: float, top: float) -> void:
	var path := "res://assets/skills/%s.png" % id
	if ResourceLoader.exists(path):
		draw_texture_rect(HudStyle.art(path), Rect2(_cell(i).position + Vector2((CELL - side) / 2, top), Vector2(side, side)), false)
	else:
		_icon(i, other, side, top, 1.0)


# Pangalan ng skill: isang salita bawat hanay.
func _name(i: int, text: String, y: float) -> void:
	var words := text.split(" ")
	for n in words.size():
		_label(i, words[n], y + n * 13)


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

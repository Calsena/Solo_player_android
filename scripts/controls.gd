extends Control
# Joystick (kaliwa), Tamer at Atake (kanan); ang skill ay nasa PLAYER SKILLS panel. Gumagana nang sabay ang dalawang daliri.

const HudStyle := preload("res://scripts/hud_style.gd")
const STICK_R := 80.0
const KNOB_R := 36.0
const ATTACK_R := 72.0
const TAMER_R := 54.0

var direction := Vector2.ZERO
var attacking := false
var skill_pressed := false
var lock_pressed := false
var pet_lock_pressed := false
var tamer_pressed := false
var tame_offer := {}  # galing sa battle; may laman kapag may puwedeng i-tame
var tame_chance := 0.0
var locked := false  # galing sa battle, para sa itsura
var pet_locked := false
var skill_wait := 0.0
var stick_finger := -1
var attack_finger := -1
var knob := Vector2.ZERO


func _ready() -> void:
	Input.emulate_touch_from_mouse = true  # para ma-test sa PC gamit ang mouse
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _stick() -> Vector2:
	return Vector2(190, size.y - 170)


func _attack() -> Vector2:
	return size - Vector2(110, 110)


func _tamer() -> Vector2:
	return _attack() + Vector2(-146, 16)  # katabi ng Atake, pantay ang ilalim


func covers(at: Vector2) -> bool:
	return at.distance_to(_stick()) < STICK_R * 1.6 or at.distance_to(_attack()) < ATTACK_R or at.distance_to(_tamer()) < TAMER_R


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == stick_finger:
				stick_finger = -1
				direction = Vector2.ZERO
				knob = Vector2.ZERO
			if event.index == attack_finger:
				attack_finger = -1
				attacking = false
		elif event.position.distance_to(_stick()) < STICK_R * 1.6:
			stick_finger = event.index
			_drag(event.position)
		elif event.position.distance_to(_attack()) < ATTACK_R:
			attack_finger = event.index
			attacking = true
		elif visible and event.position.distance_to(_tamer()) < TAMER_R:
			tamer_pressed = true
	elif event is InputEventScreenDrag and event.index == stick_finger:
		_drag(event.position)


func _drag(at: Vector2) -> void:
	knob = (at - _stick()).limit_length(STICK_R)
	direction = knob / STICK_R


func _process(delta: float) -> void:
	skill_wait = maxf(skill_wait - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_circle(_stick(), STICK_R, Color(0, 0, 0, 0.3))
	draw_circle(_stick() + knob, KNOB_R, Color(1, 1, 1, 0.7))
	HudStyle.round_button(self, _attack(), ATTACK_R, Color("c0504d"), "attack", "ATTACK", attacking, 18)
	var offered := not tame_offer.is_empty()
	HudStyle.round_button(self, _tamer(), TAMER_R, Color("3f6fb5") if offered else Color("5a6072"), "skill", "TAMER", false, 16)
	if offered:  # sino at gaano kalaki ang tsansa
		var note := "%s Lv %d  %d%%" % [tame_offer.name, tame_offer.level, roundi(tame_chance * 100)]
		var at := _tamer() + Vector2(-110, -TAMER_R - 10)
		var font := HudStyle.theme().default_font
		draw_string_outline(font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, 5, Color.BLACK)
		draw_string(font, at, note, HORIZONTAL_ALIGNMENT_CENTER, 220, 15, Color.WHITE)

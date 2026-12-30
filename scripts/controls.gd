extends Control
# Joystick (kaliwa), Atake at Skill (kanan). Gumagana nang sabay ang dalawang daliri.

const HudStyle := preload("res://scripts/hud_style.gd")
const STICK_R := 110.0

var direction := Vector2.ZERO
var attacking := false
var skill_pressed := false
var lock_pressed := false
var pet_lock_pressed := false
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
	return size - Vector2(140, 140)


func _skill() -> Vector2:
	return size - Vector2(320, 110)


func covers(at: Vector2) -> bool:
	return at.distance_to(_stick()) < STICK_R * 1.6 or at.distance_to(_attack()) < 100 or at.distance_to(_skill()) < 75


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
		elif event.position.distance_to(_attack()) < 100:
			attack_finger = event.index
			attacking = true
		elif event.position.distance_to(_skill()) < 75:
			skill_pressed = true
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
	draw_circle(_stick() + knob, 50, Color(1, 1, 1, 0.7))
	HudStyle.round_button(self, _attack(), 100, Color("c0504d"), "attack", "ATTACK", attacking)
	var usable := skill_wait <= 0
	HudStyle.round_button(self, _skill(), 75, Color("4f81bd") if usable else Color("5a5a5a"), "skill", "SKILL" if usable else str(ceili(skill_wait)), not usable)

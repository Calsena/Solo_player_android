extends Control
# Joystick (kaliwa), Atake at Skill (kanan). Gumagana nang sabay ang dalawang daliri.

const STICK_R := 110.0

var direction := Vector2.ZERO
var attacking := false
var skill_pressed := false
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
	_round(_attack(), 100, Color("c0504d", 0.95 if attacking else 0.75), "ATTACK")
	var usable := skill_wait <= 0
	_round(_skill(), 75, Color("4f81bd", 0.85) if usable else Color(0.3, 0.3, 0.3, 0.75), "SKILL" if usable else str(ceili(skill_wait)))


func _round(at: Vector2, radius: float, color: Color, text: String) -> void:
	draw_circle(at, radius, color)
	draw_string(get_theme_default_font(), at + Vector2(-radius, 11), text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 32)

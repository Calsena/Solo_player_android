extends Control
# Joystick (kaliwa), Tamer, Defend, at Atake (kanan) na may AUTO ang Defend at Atake (double tap o pindot sa AUTO); ang skill ay nasa PLAYER SKILLS panel.
# Gumagana nang sabay ang dalawang daliri.

const HudStyle := preload("res://scripts/hud_style.gd")
const STICK_R := 80.0
const KNOB_R := 36.0
const ATTACK_R := 46.0  # kasing laki ng Defend
const DEFEND_R := 46.0
const TAMER_R := 46.0
const CHIP := Vector2(72, 26)  # AUTO sa ilalim ng Atake at Defend
const DOUBLE_TAP := 350  # ms sa pagitan ng dalawang pindot

var direction := Vector2.ZERO
var attacking := false
var defending := false  # hawak ang Defend
var auto_attack := false  # galing sa battle, para sa itsura
var auto_defend := false
var auto_attack_pressed := false
var auto_defend_pressed := false
var skill_pressed := false
var cast := ""  # pinindot na natutunang skill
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
var defend_finger := -1
var knob := Vector2.ZERO
var last_tap := {}  # "attack"/"defend" -> oras ng huling pindot (ms)


func _ready() -> void:
	Input.emulate_touch_from_mouse = true  # para ma-test sa PC gamit ang mouse
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


var blocked := false  # may bukas na window: walang bagong pindot


func _stick() -> Vector2:
	return Vector2(120, size.y - 120)


func _attack() -> Vector2:
	return size - Vector2(100, 98)


func _defend() -> Vector2:
	return _attack() + Vector2(-110, 0)  # katabi ng Atake


func _tamer() -> Vector2:
	return _attack() + Vector2(-220, 0)  # katabi ng Defend


func _chip(center: Vector2, radius: float) -> Rect2:
	return Rect2(center + Vector2(-CHIP.x / 2, radius + 12), CHIP)


func covers(at: Vector2) -> bool:
	return at.distance_to(_stick()) < STICK_R * 1.6 or at.distance_to(_attack()) < ATTACK_R or at.distance_to(_tamer()) < TAMER_R \
		or at.distance_to(_defend()) < DEFEND_R or _chip(_attack(), ATTACK_R).has_point(at) or _chip(_defend(), DEFEND_R).has_point(at)


func _input(event: InputEvent) -> void:
	if blocked and event is InputEventScreenTouch and event.pressed:
		return
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == stick_finger:
				stick_finger = -1
				direction = Vector2.ZERO
				knob = Vector2.ZERO
			if event.index == attack_finger:
				attack_finger = -1
				attacking = false
			if event.index == defend_finger:
				defend_finger = -1
				defending = false
		elif event.position.distance_to(_stick()) < STICK_R * 1.6:
			stick_finger = event.index
			_drag(event.position)
		elif _chip(_attack(), ATTACK_R).has_point(event.position):
			auto_attack_pressed = true
		elif _chip(_defend(), DEFEND_R).has_point(event.position):
			auto_defend_pressed = true
		elif event.position.distance_to(_attack()) < ATTACK_R:
			attack_finger = event.index
			attacking = true
			if _double("attack"):
				auto_attack_pressed = true
		elif event.position.distance_to(_defend()) < DEFEND_R:
			defend_finger = event.index
			defending = true
			if _double("defend"):
				auto_defend_pressed = true
		elif visible and event.position.distance_to(_tamer()) < TAMER_R:
			tamer_pressed = true
	elif event is InputEventScreenDrag and event.index == stick_finger:
		_drag(event.position)


# True sa ikalawang pindot; nire-reset para hindi mabilang ang ikatlo.
func _double(button: String) -> bool:
	var now := Time.get_ticks_msec()
	var again: bool = now - last_tap.get(button, -DOUBLE_TAP * 2) <= DOUBLE_TAP
	last_tap[button] = -DOUBLE_TAP * 2 if again else now
	return again


func _drag(at: Vector2) -> void:
	knob = (at - _stick()).limit_length(STICK_R)
	direction = knob / STICK_R


func _process(delta: float) -> void:
	skill_wait = maxf(skill_wait - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	draw_circle(_stick(), STICK_R, Color(0, 0, 0, 0.3))
	draw_circle(_stick() + knob, KNOB_R, Color(1, 1, 1, 0.7))
	HudStyle.round_button(self, _attack(), ATTACK_R, Color("c0504d"), "attack", "ATTACK", attacking, 16)
	HudStyle.round_button(self, _defend(), DEFEND_R, Color("3f8a6a"), "", "DEFEND", defending, 14)
	_shield(_defend() + Vector2(0, 7 if defending else 0))
	_draw_chip(_chip(_attack(), ATTACK_R), auto_attack)
	_draw_chip(_chip(_defend(), DEFEND_R), auto_defend)
	var offered := not tame_offer.is_empty()
	HudStyle.round_button(self, _tamer(), TAMER_R, Color("2fae4e") if offered else Color("5a6072"), "skill", "TAMER", false, 16)  # berde = may puwedeng i-tame


func _shield(at: Vector2) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in [Vector2(0, -28), Vector2(17, -21), Vector2(14, -3), Vector2(0, 8), Vector2(-14, -3), Vector2(-17, -21)]:
		points.append(at + point)
	draw_colored_polygon(points, Color.WHITE)


func _draw_chip(area: Rect2, on: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2f8a4a") if on else Color(0, 0, 0, 0.6)
	style.border_color = Color("ffd84a") if on else Color("5a6072")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	draw_style_box(style, area)
	draw_string(HudStyle.theme().default_font, area.position + Vector2(0, 18), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 14, Color.WHITE)

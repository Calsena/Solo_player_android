# FILE: slide_handle.gd
# PURPOSE: Maliit na button na nagtatago at naglalabas ng isang panel (slide pakaliwa, pakanan, o pababa).
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v1 | 2026-12-30 | bago
extends Button

const HudStyle := preload("res://scripts/hud_style.gd")
const SPEED := 5.0  # 1 / segundo ng slide
const SIZE := Vector2(22, 70)

var battle: Node
var key := ""  # pangalan sa save
var panel: Control
var shown_mark := ""  # arrow habang nakalabas
var hidden_mark := ""  # arrow habang nakatago
var place := Callable()  # place(t): 0 = nakatago, 1 = nakalabas
var amount := 1.0
var dims := SIZE  # pahiga para sa View List
var alert := Callable()  # true = may "!" sa button


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	size = dims
	add_theme_font_size_override("font_size", 16 if dims.x > dims.y else 20)
	HudStyle.paint(self, Color("5a6072"))
	for state in ["normal", "hover", "pressed", "disabled"]:  # kasya sa makitid na button
		var style := get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.set_corner_radius_all(8)
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		add_theme_stylebox_override(state, style)
	amount = 0.0 if battle.panel_hidden.get(key, false) else 1.0
	pressed.connect(func(): battle.set_panel_hidden(key, not battle.panel_hidden.get(key, false)))


func _process(delta: float) -> void:
	var closed: bool = battle.panel_hidden.get(key, false)
	amount = move_toward(amount, 0.0 if closed else 1.0, SPEED * delta)
	text = hidden_mark if closed else shown_mark
	visible = battle.controls.visible  # nakatago habang may ritwal
	place.call(smoothstep(0.0, 1.0, amount))
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()


func _draw() -> void:
	if not alert.is_valid() or not alert.call():
		return
	var at := Vector2(0, 0)
	draw_circle(at, 13, Color.WHITE)
	draw_circle(at, 11, Color("e0352b"))
	var font := HudStyle.theme().default_font
	draw_string(font, at + Vector2(-11, 7), "!", HORIZONTAL_ALIGNMENT_CENTER, 22, 20, Color.WHITE)

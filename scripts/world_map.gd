extends ColorRect
# Full screen na mapa ng Earth. I-tap ang isla para makita ang buong kontinente.

const HudStyle := preload("res://scripts/hud_style.gd")
const WorldData := preload("res://scripts/world_data.gd")
const MAP := preload("res://assets/maps/earth.png")
const SPOTS := [  # gitna ng bawat isla sa earth.png
	Vector2(117, 121), Vector2(302, 120), Vector2(479, 117), Vector2(656, 115), Vector2(794, 123), Vector2(984, 129), Vector2(1163, 125),
	Vector2(1073, 242), Vector2(877, 247), Vector2(738, 245), Vector2(543, 241), Vector2(375, 238), Vector2(221, 255),
	Vector2(139, 351), Vector2(317, 369), Vector2(484, 348), Vector2(634, 351), Vector2(807, 364), Vector2(976, 368), Vector2(1134, 365),
	Vector2(1052, 475), Vector2(899, 476), Vector2(718, 490), Vector2(553, 484), Vector2(389, 472), Vector2(222, 480),
	Vector2(131, 600), Vector2(315, 600), Vector2(459, 609), Vector2(656, 601), Vector2(824, 611), Vector2(972, 610), Vector2(1132, 612),
]

# Hanay ng mga isla, kaliwa pakanan (index sa SPOTS).
const ROWS := [[0, 1, 2, 3, 4, 5, 6], [12, 11, 10, 9, 8, 7], [13, 14, 15, 16, 17, 18, 19], [25, 24, 23, 22, 21, 20], [26, 27, 28, 29, 30, 31, 32]]
const SHIFT := [1, 0, 1, 0]  # aling isla sa mahabang hanay ang katapat (para tuloy ang 7-8, 20-21, atbp.)
const WAYS := {"N": Vector2(0, -1), "S": Vector2(0, 1), "W": Vector2(-1, 0), "E": Vector2(1, 0)}
const STUB := 46.0  # daan papunta sa dagat kapag walang katabi

var battle: Node
var picked := -1
var board := Control.new()
var info: Label


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color("194a7e")  # kulay ng dagat, para sa sobrang gilid ng screen
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -640
	board.offset_right = 640
	board.offset_top = -360
	board.offset_bottom = 360
	board.draw.connect(_draw_board)
	board.gui_input.connect(_on_input)

	var back := _button("Worlds", Vector2(16, 12), 220)
	back.pressed.connect(func():
		_close()
		battle._world_menu())

	info = Label.new()
	info.text = "World 1: Earth"
	info.position = Vector2(256, 12)
	info.size = Vector2(764, 60)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 28)
	info.add_theme_constant_override("outline_size", 8)
	info.add_theme_color_override("font_outline_color", Color("14202e"))
	info.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(info)



func _button(text: String, at: Vector2, width: int) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 60)
	button.add_theme_font_size_override("font_size", 28)
	HudStyle.paint(button, Color("5a6072"))
	board.add_child(button)
	return button


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _draw_board() -> void:
	board.draw_texture(MAP, Vector2.ZERO)
	_draw_roads()
	var font := get_theme_default_font()
	for i in SPOTS.size():
		var here: bool = battle.world == 0 and battle.continent == i
		var open: bool = battle.level >= WorldData.continent_level(i)
		var tint := Color("ffbe28") if here else Color("2e8c5a") if open else Color("46423c")
		var radius := 26.0 if here else 22.0
		if i == picked:
			board.draw_circle(SPOTS[i], radius + 8, Color.WHITE)
		board.draw_circle(SPOTS[i], radius + 3, Color.WHITE)
		board.draw_circle(SPOTS[i], radius, tint)
		board.draw_string(font, SPOTS[i] + Vector2(-radius, 7), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, radius * 2, 20)
		var label := WorldData.continent_name(i)
		var below: Vector2 = SPOTS[i] + Vector2(-70, radius + 20)
		board.draw_string_outline(font, below, label, HORIZONTAL_ALIGNMENT_CENTER, 140, 18, 6, Color("14202e"))
		board.draw_string(font, below, label, HORIZONTAL_ALIGNMENT_CENTER, 140, 18, Color.WHITE)
		if WorldData.has_castle(i):
			_draw_castle(SPOTS[i] + Vector2(radius + 6, -8))


# Katabi ng isang kontinente sa 4 na direksiyon; -1 = wala.
static func neighbours(at: int) -> Dictionary:
	var found := {"N": -1, "S": -1, "W": -1, "E": -1}
	for r in ROWS.size():
		var k: int = ROWS[r].find(at)
		if k < 0:
			continue
		if k > 0:
			found.W = ROWS[r][k - 1]
		if k < ROWS[r].size() - 1:
			found.E = ROWS[r][k + 1]
		for other in [r - 1, r + 1]:
			if other < 0 or other >= ROWS.size():
				continue
			var shift: int = SHIFT[mini(r, other)]
			var n := k + (shift if ROWS[other].size() > ROWS[r].size() else -shift)
			if n >= 0 and n < ROWS[other].size():
				found["N" if other < r else "S"] = ROWS[other][n]
	return found


# 4 na daan bawat isla, tugtong sa katabi (gaya ng 4-way na daan sa tactical map).
func _draw_roads() -> void:
	var lines := []
	for i in SPOTS.size():
		var near := neighbours(i)
		for way: String in WAYS:
			if near[way] < 0:
				lines.append([SPOTS[i], SPOTS[i] + WAYS[way] * (STUB + 14)])
			elif way in ["E", "S"]:
				lines.append([SPOTS[i], SPOTS[near[way]]])
	for line in lines:  # gilid muna sa lahat, saka laman, para magkadugtong sa mga kanto
		board.draw_line(line[0], line[1], Color("8a7048"), 9, true)
	for line in lines:
		board.draw_line(line[0], line[1], Color("e2c48c"), 5, true)


# Maliit na kastilyo sa kanang-itaas ng numero; "at" = gitna ng ibaba nito.
func _draw_castle(at: Vector2) -> void:
	var ink := Color("14202e")
	var stone := Color("e8e4dc")
	var roof := Color("a8473f")
	board.draw_rect(Rect2(at + Vector2(-16, -16), Vector2(32, 18)), ink)
	board.draw_rect(Rect2(at + Vector2(-14, -14), Vector2(28, 14)), Color("b9b4ab"))
	for x in [-12.0, 12.0, 0.0]:  # huli ang gitnang tore para nasa harap
		var height := 28.0 if x == 0.0 else 22.0
		board.draw_rect(Rect2(at + Vector2(x - 7, -height - 2), Vector2(14, height + 4)), ink)
		board.draw_rect(Rect2(at + Vector2(x - 5, -height), Vector2(10, height)), stone)
		var tip := PackedVector2Array([at + Vector2(x - 9, -height), at + Vector2(x, -height - 13), at + Vector2(x + 9, -height)])
		board.draw_colored_polygon(tip, roof)
		tip.append(tip[0])
		board.draw_polyline(tip, ink, 2, true)
	board.draw_rect(Rect2(at + Vector2(-4, -10), Vector2(8, 10)), Color("5a3a1e"))


# Kahit saang parte ng isla pindutin, ang pinakamalapit ang pipiliin.
func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for i in SPOTS.size():
		if event.position.distance_to(SPOTS[i]) <= 60:
			_pick(i)
			return


func _pick(i: int) -> void:
	picked = i
	var need := WorldData.continent_level(i)
	var here: bool = battle.world == 0 and battle.continent == i
	var note := "you are here" if here else "Lv %d" % need
	info.text = "%d. %s  (%s)" % [i + 1, WorldData.continent_name(i), note]
	board.queue_redraw()
	queue_free()  # walang lock: puwedeng pasukin kahit kulang pa ang level
	battle._area_menu(i)

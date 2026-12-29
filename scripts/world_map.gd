extends ColorRect
# Full screen na mapa ng Earth. I-tap ang isla, tapos "Pumunta".

const WorldData := preload("res://scripts/world_data.gd")
const MAP := preload("res://assets/maps/earth.png")
const SPOTS := [  # gitna ng bawat isla sa earth.png
	Vector2(117, 121), Vector2(302, 120), Vector2(479, 117), Vector2(656, 115), Vector2(794, 123), Vector2(984, 129), Vector2(1163, 125),
	Vector2(1073, 242), Vector2(877, 247), Vector2(738, 245), Vector2(543, 241), Vector2(375, 238), Vector2(221, 255),
	Vector2(139, 351), Vector2(317, 369), Vector2(484, 348), Vector2(634, 351), Vector2(807, 364), Vector2(976, 368), Vector2(1134, 365),
	Vector2(1052, 475), Vector2(899, 476), Vector2(718, 490), Vector2(553, 484), Vector2(389, 472), Vector2(222, 480),
	Vector2(131, 600), Vector2(315, 600), Vector2(459, 609), Vector2(656, 601), Vector2(824, 611), Vector2(972, 610), Vector2(1132, 612),
]

var battle: Node
var picked := -1
var board := Control.new()
var info: Label
var go: Button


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

	var back := _button("Mga mundo", Vector2(16, 12), 220)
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

	go = _button("Pumunta", Vector2(1044, 12), 220)
	go.disabled = true
	go.pressed.connect(func():
		get_tree().paused = false
		battle._travel(0, picked))


func _button(text: String, at: Vector2, width: int) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 60)
	button.add_theme_font_size_override("font_size", 28)
	board.add_child(button)
	return button


func _close() -> void:
	get_tree().paused = false
	queue_free()


func _draw_board() -> void:
	board.draw_texture(MAP, Vector2.ZERO)
	for i in SPOTS.size() - 1:
		var steps := int(SPOTS[i].distance_to(SPOTS[i + 1]) / 16)
		for step in range(2, steps - 1):
			board.draw_circle(SPOTS[i].lerp(SPOTS[i + 1], float(step) / steps), 3, Color("fff4d6"))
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
	var note := "nandito ka" if here else "Lv %d" % need if battle.level >= need else "naka-lock, Lv %d" % need
	info.text = "Kontinente %d  (%s)" % [i + 1, note]
	go.disabled = here or battle.level < need
	board.queue_redraw()

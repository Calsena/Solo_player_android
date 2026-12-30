extends ColorRect
# Buong kontinente mula sa itaas, hati sa mga area ng mob. I-tap ang area para pumunta agad.

const HudStyle := preload("res://scripts/hud_style.gd")
const MobData := preload("res://scripts/mob_data.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const WorldData := preload("res://scripts/world_data.gd")

const MAX_SIZE := Vector2(1000, 610)  # pinakamalaking sukat ng mapa sa screen
const TINTS := [Color("5e8c4a"), Color("8a5a7a"), Color("7a6a55")]  # Slime, Mushroom, Wolf

var battle: Node
var continent := 0
var half := Vector2.ZERO
var map := Rect2()
var board := Control.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color("14202e")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	half = battle.BIG_HALF
	var fit := half * minf(MAX_SIZE.x / half.x, MAX_SIZE.y / half.y)
	map = Rect2(Vector2(640, 396) - fit / 2, fit)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -640
	board.offset_right = 640
	board.offset_top = -360
	board.offset_bottom = 360
	board.draw.connect(_draw_board)
	board.gui_input.connect(_on_input)

	# < > = naunang/susunod na kontinente, X = isara, Worlds = listahan ng mundo.
	var prev := _nav("<", Vector2(16, 12), 70)
	prev.disabled = continent == 0
	prev.pressed.connect(_show_continent.bind(continent - 1))
	var next := _nav(">", Vector2(94, 12), 70)
	next.disabled = continent + 1 >= WorldData.CONTINENTS
	next.pressed.connect(_show_continent.bind(continent + 1))
	_nav("Worlds", Vector2(172, 12), 160).pressed.connect(func():
		queue_free()
		battle._world_menu())
	_nav("X", Vector2(1194, 12), 70).pressed.connect(func():
		get_tree().paused = false
		queue_free())


func _nav(text: String, at: Vector2, width: int) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(width, 60)
	button.add_theme_font_size_override("font_size", 28)
	HudStyle.paint(button, Color("a8473f") if text == "X" else Color("5a6072"))
	board.add_child(button)
	return button


func _show_continent(i: int) -> void:
	queue_free()
	battle._area_menu(i)


# Posisyon sa mundo (x, z) papunta sa posisyon sa mapa.
func _to_map(at: Vector2) -> Vector2:
	return map.get_center() + at / half * map.size / 2


func _text(at: Vector2, text: String, font_size: int) -> void:
	var font := get_theme_default_font()
	var from := at - Vector2(200, 0)
	board.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size, 8, Color("14202e"))
	board.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_CENTER, 400, font_size)


func _draw_board() -> void:
	var middle := map.get_center()
	board.draw_rect(Rect2(map.position, Vector2(map.size.x / 2, map.size.y)), TINTS[1])
	board.draw_rect(Rect2(Vector2(middle.x, map.position.y), Vector2(map.size.x / 2, map.size.y)), TINTS[2])
	var core := Rect2(middle - map.size * MobData.CORE / 2, map.size * MobData.CORE)
	board.draw_rect(core, TINTS[0])
	board.draw_line(Vector2(map.position.x, middle.y), Vector2(map.end.x, middle.y), Color("c2a675"), 6)
	board.draw_line(Vector2(middle.x, map.position.y), Vector2(middle.x, map.end.y), Color("c2a675"), 6)
	board.draw_rect(core, Color.WHITE, false, 2)
	board.draw_rect(map, Color("d9c08a"), false, 4)

	var spots := [Vector2(middle.x, middle.y + 24), Vector2((map.position.x + core.position.x) / 2, middle.y - 90), Vector2((map.end.x + core.end.x) / 2, middle.y - 90)]
	for i in 3:
		var found := MobRoster.area(continent, i)
		var levels := WorldData.area_levels(continent, i)
		for n in 3:
			var at: Vector2 = spots[i] + Vector2(0, n * 34)
			_text(at + Vector2(16, 0), "%s  Lv %d" % [found[n].name, levels[n]], 20)
			board.draw_texture_rect(found[n].sprite, Rect2(at + Vector2(-110, -22), Vector2(30, 30)), false, found[n].tint)

	if WorldData.has_castle(continent):  # markang kastilyo sa hilaga ng gitna
		var at := middle - Vector2(0, 40)
		board.draw_rect(Rect2(at - Vector2(16, 8), Vector2(32, 18)), Color("e8e4dc"))
		for x in [-16.0, 16.0]:
			board.draw_colored_polygon(PackedVector2Array([at + Vector2(x - 9, -8), at + Vector2(x, -24), at + Vector2(x + 9, -8)]), Color("a8473f"))
	if battle.world == 0 and battle.continent == continent:
		var here := _to_map(Vector2(battle.hero.position.x, battle.hero.position.z))
		board.draw_circle(here, 10, Color.WHITE)
		board.draw_circle(here, 7, Color("3f6fa8"))

	var km := "%.0f x %.0f km" % [half.x / 500, half.y / 500] if half.x >= 500 else "%.0f x %.0f m" % [half.x * 2, half.y * 2]
	_text(Vector2(640, 44), "%d. %s  (%s)" % [continent + 1, WorldData.continent_name(continent), km], 30)
	_text(Vector2(640, 76), "Tap an area to go there", 20)


func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if not map.has_point(event.position):
		return
	var area := MobData.area_of((event.position - map.get_center()) / (map.size / 2))
	get_tree().paused = false
	battle._enter(continent, area)

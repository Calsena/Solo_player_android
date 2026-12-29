extends ColorRect
# 7 mundo na nakaayos na gulong: Earth sa gitna. I-tap ang planeta, tapos "Pumunta".
# Meshy model: ilagay sa assets/planets/. Kung wala pa, gawa sa code ang planeta.

const WorldData := preload("res://scripts/world_data.gd")
const Models := preload("res://scripts/models.gd")

# [file, gitna sa screen, radius, kulay, hati ng kulay]; kasunod ng WorldData.WORLDS
const PLANETS := [
	["earth", Vector2(640, 360), 105, ["1e5696", "469cbe", "dec88c", "5c9646", "826e54", "ebeef2"], [-0.05, 0.03, 0.08, 0.3, 0.45]],
	["earth_elemental", Vector2(350, 360), 52, ["4a3626", "7a5a3a", "b08a58", "6e8c46"], [-0.15, 0.1, 0.3]],
	["water_elemental", Vector2(640, 575), 52, ["163c78", "2878b4", "5fc6c0", "e6f8fa"], [-0.1, 0.12, 0.35]],
	["fire_elemental", Vector2(930, 360), 52, ["5a1810", "b4321c", "eb6428", "ffc446"], [-0.15, 0.1, 0.3]],
	["wind_elemental", Vector2(640, 135), 52, ["5aa082", "96d2b4", "d2f0e1", "ffffff"], [-0.15, 0.08, 0.3]],
	["hells_gates", Vector2(1130, 575), 52, ["140a0c", "3c1216", "8a1c1c", "ff5a28"], [-0.05, 0.2, 0.34]],
	["heavens", Vector2(1130, 150), 62, ["96c8f0", "f4f0ff", "ffd66e"], [-0.08, 0.25]],
]

var battle: Node
var picked := -1
var board := Control.new()
var balls := []
var info: Label
var go: Button


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color("0e1224")
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -640
	board.offset_right = 640
	board.offset_top = -360
	board.offset_bottom = 360
	board.draw.connect(_draw_board)
	board.gui_input.connect(_on_input)

	_build_planets()
	for i in PLANETS.size():
		var at: Vector2 = PLANETS[i][1]
		var note := "" if WorldData.is_open(i) else "  (%s)" % _when(i)
		var tag := _label("%d. %s%s" % [i + 1, WorldData.WORLDS[i].name, note], 22)
		tag.position = at + Vector2(-200, PLANETS[i][2] + 6)
		tag.size = Vector2(400, 34)

	var close := _button("Isara", Vector2(16, 12))
	close.pressed.connect(func():
		get_tree().paused = false
		queue_free())
	info = _label("Pumili ng mundo", 26)
	info.position = Vector2(16, 596)
	info.size = Vector2(380, 40)
	go = _button("Pumunta", Vector2(96, 644))
	go.disabled = true
	go.pressed.connect(_go)


# Petsa ng susunod na event, para sa mga saradong mundo.
func _when(i: int) -> String:
	var date := WorldData.next_open(i)
	return "Tapos na" if date.is_empty() else "%04d-%02d-%02d" % [date.year, date.month, date.day]


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color("0e1224"))
	label.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(label)
	return label


func _button(text: String, at: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = at
	button.size = Vector2(220, 60)
	button.add_theme_font_size_override("font_size", 28)
	board.add_child(button)
	return button


# 100 pixels = 1 unit, kaya tugma ang 3D sa posisyon sa screen.
func _build_planets() -> void:
	var view := SubViewportContainer.new()
	view.size = Vector2(1280, 720)
	view.mouse_filter = MOUSE_FILTER_IGNORE
	board.add_child(view)
	var stage := SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.2
	camera.position = Vector3(0, 0, 10)
	stage.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, -35, 0)
	stage.add_child(sun)
	for i in PLANETS.size():
		var planet := _planet(i)
		planet.position = Vector3(PLANETS[i][1].x - 640, 360 - PLANETS[i][1].y, 0) / 100.0
		stage.add_child(planet)
		balls.append(planet)


func _planet(i: int) -> Node3D:
	var data: Array = PLANETS[i]
	var radius: float = data[2] / 100.0
	var shade := Color.WHITE if WorldData.is_open(i) else Color(0.35, 0.35, 0.35)
	var pivot := Node3D.new()
	var path := "res://assets/planets/%s.glb" % data[0]
	if ResourceLoader.exists(path):
		var mesh: Node3D = load(path).instantiate()
		var area := Models.bounds(mesh, mesh.transform)
		var size := radius * 2 / maxf(area.get_longest_axis_size(), 0.001)
		var holder := Node3D.new()
		holder.scale = Vector3.ONE * size
		holder.position = -area.get_center() * size
		holder.add_child(mesh)
		pivot.add_child(holder)
		if shade != Color.WHITE:  # padilimin ang naka-lock
			var veil := StandardMaterial3D.new()
			veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			veil.albedo_color = Color(0, 0, 0, 0.6)
			for node in mesh.find_children("*", "MeshInstance3D", true, false):
				node.material_overlay = veil
		return pivot
	var ball := Models.part(pivot, Models.ball(radius), shade, Vector3.ZERO)
	ball.mesh.material.albedo_texture = _surface(data[3], data[4], i)
	return pivot


# Texture ng planeta mula sa noise, walang tahi dahil 3D ang pinagkukunan.
func _surface(colors: Array, cuts: Array, seed_value: int) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value + 11
	noise.frequency = 1.3
	var image := Image.create(192, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		var lat := PI * (y + 0.5) / 96
		for x in 192:
			var lon := TAU * x / 192
			var h := noise.get_noise_3d(sin(lat) * sin(lon), cos(lat), sin(lat) * cos(lon))
			var band := 0
			while band < cuts.size() and h > cuts[band]:
				band += 1
			image.set_pixel(x, y, Color(colors[band]))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	for ball in balls:
		ball.rotation.y += delta * 0.3


# Mga bituin, gulong, at linya sa likod ng mga planeta.
func _draw_board() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 220:
		board.draw_circle(Vector2(rng.randf() * 1280, rng.randf() * 720), rng.randf_range(0.6, 1.8), Color(1, 1, 1, 0.6))
	var line := Color("46548250")
	var center: Vector2 = PLANETS[0][1]
	board.draw_arc(center, center.distance_to(PLANETS[1][1]), 0, TAU, 96, line, 3, true)
	for i in range(1, PLANETS.size()):
		board.draw_line(center, PLANETS[i][1], line, 3, true)
	for i in [battle.world, picked]:
		if i >= 0:
			var ring := Color("ffbe28") if i == battle.world else Color.WHITE
			board.draw_arc(PLANETS[i][1], PLANETS[i][2] + 6, 0, TAU, 64, ring, 4, true)


func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	for i in PLANETS.size():
		if event.position.distance_to(PLANETS[i][1]) <= PLANETS[i][2] + 16:
			_pick(i)
			return


func _pick(i: int) -> void:
	picked = i
	var open := WorldData.is_open(i)
	info.text = WorldData.WORLDS[i].name if open else "Sarado: %s" % _when(i)
	go.disabled = not open or (i == battle.world and i != 0)  # Earth: bukas para sa mapa
	board.queue_redraw()


func _go() -> void:
	get_tree().paused = false
	if picked == 0:
		queue_free()
		battle._continent_menu()
	else:
		battle._travel(picked, battle.continent)

extends "res://scripts/area_map.gd"
# Isometric na tactical map ng mga kontinente ng Earth: hunting areas at quest zone.
# Kapag nasa kontinenteng iyon na, lalakad ang hero sa tinap na punto; kung galing sa iba, diretso sa area.


const CENTER := Vector2(640, 372)
const ISO := Vector2(712, 436)  # lapad at taas ng diamond
const DEPTH := 24.0  # kapal ng lupa
var REACH := 300.0  # metro mula sa hero hanggang gilid kapag naka-zoom; ayon sa View Radius
const INK := Color("101a2b")
const PANEL := Color("18263d")
const GOLD := Color("d9c08a")
const MUTED := Color("9fb0c8")
const ZONES := ["Slime Meadow", "Wolf Ridge", "Goblin Woods"]  # Continent 1
const SIDES := ["Central Grounds", "West Grounds", "East Grounds"]
# Pwesto ng mga kawan sa mapa, hinati sa kalahati ng mapa (-1 hanggang 1).
const PACKS := [  # isang kawan bawat mob, nasa loob ng sarili niyang zone
	[Vector2(0.0, 0.17), Vector2(-0.2, 0.11), Vector2(0.2, -0.08)],
	[Vector2(-0.66, 0.14), Vector2(-0.7, -0.62), Vector2(-0.25, 0.75)],
	[Vector2(0.66, 0.14), Vector2(0.45, -0.66), Vector2(0.7, 0.62)],
]
const NAMES_AT := [Vector2(0.45, 0.45), Vector2(-0.82, 0.82), Vector2(0.84, -0.42)]  # pangalan ng area
# Palabas lang muna: wala pang quest system (walang bilang at pabuya).
const Mob := preload("res://scripts/mobs/mob.gd")
const MapLayout := preload("res://scripts/map_layout.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const MineData := preload("res://scripts/mine_data.gd")
const Terrain := preload("res://scripts/map_terrain.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const Decor := preload("res://scripts/decor.gd")
const SCALE_MAX := 6.0  # pinakamalapit na pinch zoom
const DRAG_START := 16.0  # pixel bago ituring na drag ang pindot
const QUEST := {"name": "Spore Cleanup", "at": Vector2(0.2, 0.18), "area": 0}  # zone ng Mushroom: silangang bahagi ng gitna

const BOSS_CARD := Rect2(16, 270, 240, 208)  # listahan ng 5 boss
const BOSS_ROW := 34.0
const JOB_CARD := Rect2(264, 96, 190, 150)  # katabi ng quest zone, sa labas ng diamond ng mapa

const ROW_TOP := 40.0  # unang mob sa card
const ROW_STEP := 34.0
var cards: Array[Rect2] = [Rect2(1000, 84, 272, 158), Rect2(1000, 248, 272, 158), Rect2(1000, 412, 272, 158)]
var quest_card := Rect2(16, 96, 240, 164)
var scenery := []  # [pwesto, area], nakaayos mula likod papuntang harap
var woods: Array[Vector2] = []  # puno ng Elder Forest (metro), nakaayos mula likod papuntang harap
var time := 0.0
var zoomed := false  # malapitan sa paligid ng hero
var view_scale := 1.0  # pinch / wheel
var view_offset := Vector2.ZERO  # drag
var press_at := Vector2.INF
var dragging := false
var fingers := {}  # index -> puwesto, para sa pinch
var patches := Terrain.patches()
var reset_button: Button
var bosses: Array = []  # mga boss ng kontinenteng nakikita
var cancel_button: Button
var clear_button: Button  # burahin ang TP location
var grave := Vector3.ZERO  # graveyard ng kontinenteng nakikita
var layout := {}  # anyong-lupa ayon sa pangalan ng kontinente
# Ang lupa at palamuti ay hiwalay na layer: habang nagzu-zoom o drag, inililipat at pinalalaki lang;
# iginuguhit ulit kapag huminto na.
var baked_scale := 1.0  # view noong huling guhit ng land
var baked_offset := Vector2.ZERO
var still := 0.0  # segundo na walang galaw ang view
var land := Control.new()
var painter: Control  # pinagguguhitan ng _draw_land atbp. (board o land)
var spots_cache := PackedVector2Array()
var spots_key := []
var redraw_wait := 0.0
var last_view := []


func _ready() -> void:
	theme = HudStyle.theme()
	painter = board
	super()
	land.show_behind_parent = true
	land.mouse_filter = Control.MOUSE_FILTER_IGNORE
	land.size = Vector2(1280, 720)
	land.draw.connect(_draw_ground)
	board.add_child(land)
	board.move_child(land, 0)
	REACH = battle.view_radius
	color = INK
	layout = MapLayout.of(WorldData.continent_name(continent))
	grave = Graveyard.spot(battle, continent)
	bosses = battle.bosses.peek(continent)
	# Live ang laro habang bukas ang map para makita ang lakad.
	add_to_group("tactical_map")
	get_tree().paused = false
	_cover(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # pareho ang itsura tuwing bubuksan
	for i in 260:
		var at := Vector2(rng.randf_range(-0.95, 0.95), rng.randf_range(-0.95, 0.95))
		if _clear(at):
			scenery.append([at, MobData.area_of(at)])
	scenery.sort_custom(func(a, b): return a[0].x + a[0].y < b[0].x + b[0].y)
	_plant_woods()
	reset_button = _nav("Reset", Vector2(920, 12), 96)
	reset_button.pressed.connect(_reset_view)
	# - + : zoom sa gitna ng mapa (bukod sa pinch at scroll wheel).
	_nav("-", Vector2(1024, 578), 115).pressed.connect(func(): _zoom_at(CENTER, 1 / 1.3))
	_nav("+", Vector2(1149, 578), 115).pressed.connect(func(): _zoom_at(CENTER, 1.3))
	cancel_button = _nav("", Vector2(1024, 644), 240)
	cancel_button.add_theme_font_size_override("font_size", 18)
	HudStyle.paint(cancel_button, Color("5a6072"))
	cancel_button.pressed.connect(func(): battle.hunt.cancel())
	clear_button = _nav("Clear TP", Vector2(264, 644), 180)
	clear_button.add_theme_font_size_override("font_size", 18)
	HudStyle.paint(clear_button, Color("5a6072"))
	clear_button.pressed.connect(func(): battle.set_tp(Vector3.INF))
	if _here():
		var button := _nav("Zoom", Vector2(1024, 12), 160)
		button.pressed.connect(func():
			zoomed = not zoomed
			_reset_view()
			button.text = "Full map" if zoomed else "Zoom")


func _exit_tree() -> void:
	# Kapag lumipat lang ng kontinente, may bagong map na kaya huwag munang ibalik.
	for screen in get_tree().get_nodes_in_group("tactical_map"):
		if screen != self and not screen.is_queued_for_deletion():
			return
	_cover(false)


# Habang natatakpan ang laro: huwag i-render ang 3D (para iwas lag) at patayin ang joystick at Attack.
func _cover(on: bool) -> void:
	get_viewport().disable_3d = on
	var pad: Control = battle.controls
	pad.process_mode = PROCESS_MODE_DISABLED if on else PROCESS_MODE_INHERIT
	pad.stick_finger = -1
	pad.attack_finger = -1
	pad.direction = Vector2.ZERO
	pad.knob = Vector2.ZERO
	pad.attacking = false
	pad.defend_finger = -1
	pad.defending = false


# Walang puno o bato sa daan, kastilyo, kawan, at quest zone.
func _clear(at: Vector2) -> bool:
	if absf(at.x) < 0.05 or absf(at.y) < 0.05 or (WorldData.has_castle(continent) and at.distance_to(_castle_icon()) < 0.14):
		return false
	if continent == 0 and Decor.FOREST.has_point(at * half):  # sariling guhit ang gubat
		return false
	if at.distance_to(QUEST.at) < 0.16 or at.distance_to(Vector2(grave.x, grave.z) / half) < 0.07:
		return false
	for shape in layout.shapes:  # walang puno o bato sa tubig, lava, atbp.
		if Geometry2D.is_point_in_polygon(at, shape.points):
			return false
	for peak in layout.peaks:
		if at.distance_to(peak[0]) < 0.06 * peak[1]:
			return false
	for site in MineData.SITES:
		for key: String in ["at", "home"]:
			if site.has(key) and at.distance_to(site[key]) < 0.07:
				return false
	for pack in PACKS:
		for spot in pack:
			if at.distance_to(spot) < 0.13:
				return false
	return true


func _process(delta: float) -> void:
	time += delta
	reset_button.visible = view_scale > 1.0 or view_offset != Vector2.ZERO
	cancel_button.visible = battle.hunt.kind != ""
	cancel_button.text = "Cancel target: %s" % battle.hunt.kind
	clear_button.visible = _here() and battle.tp_spot != Vector3.INF
	var view := [view_scale, view_offset, zoomed]
	var moved := view != last_view
	last_view = view
	still = 0.0 if moved else still + delta
	if still > 0.15 and not zoomed and (baked_scale != view_scale or baked_offset != view_offset):
		land.queue_redraw()  # malinaw ulit ang guhit at normal ang laki ng palamuti
		baked_scale = view_scale
		baked_offset = view_offset
	land.visible = not zoomed
	var grow := view_scale / baked_scale
	land.scale = Vector2.ONE * grow
	land.position = CENTER + view_offset - (CENTER + baked_offset) * grow
	# Habang gumagalaw ang view: bawat frame; kung hindi, 10 beses kada segundo lang.
	redraw_wait -= delta
	if moved or redraw_wait <= 0:
		redraw_wait = 0.1  # iwas lag
		board.queue_redraw()


# Iginuguhit ayon sa view na "baked".
func _draw_ground() -> void:
	var scale_now := view_scale
	var offset_now := view_offset
	var zoom_now := zoomed
	view_scale = baked_scale
	view_offset = baked_offset
	zoomed = false
	painter = land
	_draw_land()
	_draw_woods_ground()
	for item in scenery:
		_draw_scenery(item[0], item[1])
	_draw_peaks()
	if WorldData.has_castle(continent):
		_draw_castle()
	painter = board
	view_scale = scale_now
	view_offset = offset_now
	zoomed = zoom_now


func _iso(at: Vector2) -> Vector2:
	return CENTER + view_offset + Vector2((at.x - at.y) * ISO.x, (at.x + at.y) * ISO.y) / 4 * view_scale


func _from_iso(point: Vector2) -> Vector2:
	var d := (point - CENTER - view_offset) * 4 / ISO / view_scale
	return Vector2(d.x + d.y, d.y - d.x) / 2


func _reset_view() -> void:
	view_scale = 1.0
	view_offset = Vector2.ZERO


# Zoom na nakapako sa puntong "around" ng screen.
func _zoom_at(around: Vector2, factor: float) -> void:
	var to := clampf(view_scale * factor, 1.0, SCALE_MAX)
	_pan_to(around - CENTER - (around - CENTER - view_offset) * (to / view_scale), to)


func _pan_to(offset: Vector2, to := view_scale) -> void:
	view_scale = to
	var limit := ISO / 2 * (to - 1.0) + Vector2(200, 120)
	view_offset = offset.clamp(-limit, limit)
	if to == 1.0 and offset.length() < 1.0:
		view_offset = Vector2.ZERO


# Dalawang daliri = pinch zoom.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index] = event.position
		else:
			fingers.erase(event.index)
		if fingers.size() > 1:  # hindi tap ang pinch
			press_at = Vector2.INF
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var before: Array = fingers.values()
		fingers[event.index] = event.position
		if fingers.size() != 2:
			return
		var after: Array = fingers.values()
		var to_board := board.get_global_transform_with_canvas().affine_inverse()
		var old_gap: float = before[0].distance_to(before[1])
		if old_gap > 1.0:
			_zoom_at(to_board * ((after[0] + after[1]) / 2), after[0].distance_to(after[1]) / old_gap)


func _tile(from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([_iso(from), _iso(Vector2(to.x, from.y)), _iso(to), _iso(Vector2(from.x, to.y))])


func _write(at: Vector2, text: String, font_size: int, tint := Color.WHITE, width := 0.0) -> void:
	var font := theme.default_font
	var align := HORIZONTAL_ALIGNMENT_LEFT
	if width == 0.0:  # walang lapad = nakagitna sa "at"
		width = 520.0  # kasya ang "31. Glacierfang  Tactical Map"
		at.x -= 260
		align = HORIZONTAL_ALIGNMENT_CENTER
	board.draw_string_outline(font, at, text, align, width, font_size, 6, INK)
	board.draw_string(font, at, text, align, width, font_size, tint)


func _panel(rect: Rect2, edge: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.border_color = edge
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 6
	board.draw_style_box(style, rect)


# Kulay ng lupa at daan: ayon sa tema ng kontinente.
func _ground(i: int) -> Color:
	return Terrain.ground(Color(WorldData.place(0, continent).ground), i)


func _road() -> Color:
	return Terrain.road_color(continent)


func _draw_board() -> void:
	if zoomed:
		_draw_zoom()
		_draw_compass()
		_draw_panels()
		_draw_status()
		return
	_draw_forest()
	_draw_names()
	_draw_exits()
	_draw_quest_zone()
	_draw_grave()
	_draw_packs()
	_draw_mines()
	_draw_route()
	_draw_tp()
	_draw_hero()
	_draw_compass()
	_draw_panels()
	_draw_status()


# Tumatakbo ang laban sa likod ng map, kaya ipakita ang HP.
func _draw_status() -> void:
	if not _here():
		return
	var low: bool = battle.hero.hp < battle.hero.max_hp * 0.35
	var text := "HP %d / %d" % [ceili(battle.hero.hp), roundi(battle.hero.max_hp)]
	_write(Vector2(640, 660), "You are down" if battle.hero.hp <= 0 else text, 22, Color("ff6b5e") if low else Color.WHITE)


func _hero_at() -> Vector2:
	return Vector2(battle.hero.position.x, battle.hero.position.z)


# Metro sa mundo papunta sa naka-zoom na diamond.
func _near(at: Vector2) -> Vector2:
	return _iso((at - _hero_at()) / REACH)


# Bahagi lang ng parihaba (metro) na abot ng zoom.
func _patch(area: Rect2, tint: Color, lift := 0.0) -> void:
	var seen := area.intersection(Rect2(_hero_at() - Vector2.ONE * REACH, Vector2.ONE * REACH * 2))
	if not seen.has_area():
		return
	var points := _tile((seen.position - _hero_at()) / REACH, (seen.end - _hero_at()) / REACH)
	for i in points.size():
		points[i].y -= lift
	board.draw_colored_polygon(points, tint)


func _draw_zoom() -> void:
	var here := _hero_at()
	var core: Vector2 = half * MobData.CORE
	_patch(Rect2(-half.x, -half.y, half.x, half.y * 2), _ground(1))
	_patch(Rect2(0, -half.y, half.x, half.y * 2), _ground(2))
	_patch(Rect2(-core, core * 2), _ground(0))
	_draw_features()
	_draw_woods_near()
	_draw_zones()
	for axis in 2:  # sumasabay sa lakad ang detalye ng daan
		var along := here.x if axis == 0 else here.y
		var across := here.y if axis == 0 else here.x
		var limit := half.x if axis == 0 else half.y
		var ends := _road_ends(axis)  # -1..1: saan lang may daan
		Terrain.road(self, axis, -across / REACH, clampf((ends.x * limit - along) / REACH, -1, 1), clampf((ends.y * limit - along) / REACH, -1, 1), 1.25 / REACH, 3.0 / REACH, -along / REACH)
	for i in range(-3, 4):  # guhit kada 100 m, sumasabay sa lakad
		var x := (snappedf(here.x, 100) + i * 100 - here.x) / REACH
		var z := (snappedf(here.y, 100) + i * 100 - here.y) / REACH
		if absf(x) <= 1:
			board.draw_line(_iso(Vector2(x, -1)), _iso(Vector2(x, 1)), Color(1, 1, 1, 0.12), 1, true)
		if absf(z) <= 1:
			board.draw_line(_iso(Vector2(-1, z)), _iso(Vector2(1, z)), Color(1, 1, 1, 0.12), 1, true)
	var edge := _tile(-Vector2.ONE, Vector2.ONE)
	edge.append(edge[0])
	board.draw_polyline(edge, GOLD, 4, true)
	var box: Rect2 = battle.castle
	var gate := Vector2(box.get_center().x, box.end.y)
	if box.has_area() and ((gate - here) / REACH).abs() <= Vector2.ONE:  # portal ng castle
		_portal_mark(board, _near(gate) + Vector2(0, -18), 16.0)


func _draw_land() -> void:
	# Gilid ng lupa sa harap.
	var drop := Vector2(0, DEPTH)
	var left := _iso(Vector2(-1, 1))
	var front := _iso(Vector2(1, 1))
	var right := _iso(Vector2(1, -1))
	painter.draw_colored_polygon(PackedVector2Array([left, front, front + drop, left + drop]), Color("5a4330"))
	painter.draw_colored_polygon(PackedVector2Array([front, right, right + drop, front + drop]), Color("45331f"))

	var core := MobData.CORE
	painter.draw_colored_polygon(_tile(Vector2(-1, -1), Vector2(0, 1)), _ground(1))
	painter.draw_colored_polygon(_tile(Vector2(0, -1), Vector2(1, 1)), _ground(2))
	painter.draw_colored_polygon(_tile(Vector2(-core, -core), Vector2(core, core)), _ground(0))
	for spot in patches:
		Terrain.patch(self, spot[0], spot[1], spot[2])
	_draw_features()
	for i in range(-4, 5):  # tactical grid
		var t := i / 5.0
		painter.draw_line(_iso(Vector2(t, -1)), _iso(Vector2(t, 1)), Color(1, 1, 1, 0.1), 1, true)
		painter.draw_line(_iso(Vector2(-1, t)), _iso(Vector2(1, t)), Color(1, 1, 1, 0.1), 1, true)
	_draw_zones()
	for axis in 2:
		var ends := _road_ends(axis)
		Terrain.road(self, axis, 0.0, ends.x, ends.y, 0.018, 0.07 / sqrt(view_scale), 0.0)
	var safe := _tile(Vector2(-core, -core), Vector2(core, core))
	safe.append(safe[0])
	painter.draw_polyline(safe, Color.WHITE, 2, true)
	var edge := _tile(-Vector2.ONE, Vector2.ONE)
	edge.append(edge[0])
	painter.draw_polyline(edge, GOLD, 4, true)


# Hangganan ng zone ng bawat mob (tugma sa MobData.zone_of).
func _draw_zones() -> void:
	var core := MobData.CORE
	var lines := []
	for side in [-1.0, 1.0]:
		lines.append([Vector2(-1, side / 3), Vector2(1, side / 3)])
		lines.append([Vector2(side * core / 3, -core), Vector2(side * core / 3, core)])
	for line in lines:
		var from: Vector2 = line[0]
		var to: Vector2 = line[1]
		if zoomed:  # putulin sa abot ng tanaw
			from = ((from * half - _hero_at()) / REACH).clamp(-Vector2.ONE, Vector2.ONE)
			to = ((to * half - _hero_at()) / REACH).clamp(-Vector2.ONE, Vector2.ONE)
			var fixed := 1 if line[0].y == line[1].y else 0
			if absf(from[fixed]) >= 1 or from.is_equal_approx(to):
				continue
		painter.draw_dashed_line(_iso(from), _iso(to), Color(1, 1, 1, 0.55), 2, 8)


# Tubig, lava, yelo, atbp. ng kontinente; sa zoom, pinuputol sa abot ng tanaw.
func _draw_features() -> void:
	var view := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	for shape in layout.shapes:
		var local := PackedVector2Array()
		for point in shape.points:
			local.append((point * half - _hero_at()) / REACH if zoomed else point)
		for part in Geometry2D.intersect_polygons(local, view):
			for i in part.size():
				part[i] = _iso(part[i])
			if not Geometry2D.triangulate_polygon(part).is_empty():  # laktawan ang sobrang nipis
				painter.draw_colored_polygon(part, shape.color)


func _draw_peaks() -> void:
	for peak in layout.peaks:
		var local: Vector2 = (peak[0] * half - _hero_at()) / REACH if zoomed else peak[0]
		if absf(local.x) > 1 or absf(local.y) > 1:
			continue
		var p := _iso(local)
		var size: float = peak[1]
		var top := p + Vector2(0, -22 * size)
		var left := p + Vector2(-13 * size, 0)
		var right := p + Vector2(13 * size, 0)
		painter.draw_colored_polygon(PackedVector2Array([left, top, p]), peak[2].lightened(0.15))
		painter.draw_colored_polygon(PackedVector2Array([p, top, right]), peak[2].darkened(0.2))
		if peak[3]:  # niyebe sa tuktok
			painter.draw_colored_polygon(PackedVector2Array([top.lerp(left, 0.35), top, top.lerp(right, 0.35), top.lerp(p, 0.25)]), Color.WHITE)


# Palamuti ayon sa tema ng kontinente.
func _draw_scenery(at: Vector2, area: int) -> void:
	Terrain.scenery(self, at, area)


# Puwesto ng kastilyo sa mapa: kapareho ng tunay na puwesto nito sa mundo.
func _castle_icon() -> Vector2:
	return battle._castle_of(continent).get_center() / half


func _draw_castle() -> void:
	_portal_mark(painter, _iso(_castle_icon()) + Vector2(0, -20), 20.0)


func _portal_mark(canvas: CanvasItem, at: Vector2, radius: float) -> void:
	canvas.draw_circle(at, radius, Color("2b1650"))
	canvas.draw_circle(at, radius * 0.65, Color("8a4ae0"))
	canvas.draw_circle(at, radius * 0.3, Color("e6c8ff"))
	canvas.draw_arc(at, radius, 0, TAU, 32, GOLD, 3, true)


func _draw_quest_zone() -> void:
	var points := PackedVector2Array()
	for i in 33:
		points.append(_iso(QUEST.at + Vector2.from_angle(TAU * i / 32) * 0.09))
	var glow := 0.18 + 0.1 * sin(time * 3)
	board.draw_colored_polygon(points.slice(0, 32), Color(1, 0.82, 0.2, glow))
	for i in range(0, 32, 2):  # putol-putol na gilid
		board.draw_line(points[i], points[i + 1], Color("ffd84a"), 3, true)
	var pin := _iso(QUEST.at) + Vector2(0, -26 + sin(time * 3) * 3)
	board.draw_colored_polygon(PackedVector2Array([pin + Vector2(-9, 7), pin + Vector2(9, 7), pin + Vector2(0, 24)]), Color("ffd84a"))
	board.draw_circle(pin, 13, Color("ffd84a"))
	_write(pin + Vector2(0, 8), "!", 22)


# Inilalayo sa isa't isa (at sa marker) ang mga icon para hindi magpatong; 9 na puwesto sa screen.
func _pack_spots() -> PackedVector2Array:
	var hero := _hero_at().snapped(Vector2(20, 20)) if _here() else Vector2.ZERO
	var key := [view_scale, view_offset, hero]
	if key != spots_key:
		spots_key = key
		spots_cache = _place_packs()
	return spots_cache


func _place_packs() -> PackedVector2Array:
	var spots := PackedVector2Array()
	for area in PACKS.size():
		for n in PACKS[area].size():
			spots.append(_iso(PACKS[area][n]))
	var blocks := [[_iso(Vector2(grave.x, grave.z) / half), 50.0], [_iso(QUEST.at) + Vector2(0, -14), 46.0]]
	if WorldData.has_castle(continent):
		blocks.append([_iso(_castle_icon()) + Vector2(0, -20), 60.0])
	for site in _mine_sites():
		blocks.append([_iso(Vector2(site.at.x, site.at.z) / half) + Vector2(0, -10), 44.0])
	if _here():
		blocks.append([_spot(_hero_at()), 46.0])
	if continent == 0:  # huwag takpan ng icon ng mob ang gubat
		blocks.append([_iso(Decor.FOREST.get_center() / half), 14.0 + 22.0 * view_scale])
	for spot in NAMES_AT:
		for x in [-58.0, 0.0, 58.0]:  # mahaba ang pangalan
			blocks.append([_iso(spot) + Vector2(x, 8), 44.0])
	var squash := Vector2(0.75, 1.0)  # mas malapad kaysa mataas ang icon at pangalan
	for round in 20:
		for i in spots.size():
			for j in range(i + 1, spots.size()):
				var apart := (spots[i] - spots[j]) * squash
				if apart.length() < 60.0:
					var push := (apart.normalized() if apart.length() > 0.1 else Vector2.RIGHT) * (60.0 - apart.length()) / 2
					spots[i] += push / squash
					spots[j] -= push / squash
			for block in blocks:
				var apart: Vector2 = (spots[i] - block[0]) * squash
				if apart.length() < block[1]:
					spots[i] += (apart.normalized() if apart.length() > 0.1 else Vector2.DOWN) * (block[1] - apart.length()) / squash
	return spots


# Pulang singsing at "TARGET" sa piniling mob.
func _mark_target(p: Vector2) -> void:
	var size := 25.0 + sin(time * 6) * 3
	board.draw_arc(p + Vector2(0, -12), size, 0, TAU, 32, INK, 7, true)
	board.draw_arc(p + Vector2(0, -12), size, 0, TAU, 32, Color("ff4d3d"), 4, true)
	_write(p + Vector2(0, -42), "TARGET", 14, Color("ff8a7a"))


# Sariling PNG ng mob sa assets/mobs/icons; kung wala pa, ang dating hugis na may kulay.
func _draw_mob_icon(mob_name: String, sprite: Texture2D, tint: Color, area: Rect2, shade := Color.WHITE) -> void:
	var picture := "res://assets/mobs/icons/%s.png" % mob_name.to_snake_case()
	if ResourceLoader.exists(picture):
		board.draw_texture_rect(HudStyle.art(picture), area.grow(area.size.x * 0.15), false, shade)
	else:
		board.draw_texture_rect(sprite, area, false, tint)


func _draw_packs() -> void:
	var spots := _pack_spots()
	for area in PACKS.size():
		var found := MobRoster.area(continent, area)
		for n in PACKS[area].size():
			var p := spots[area * 3 + n]
			var real := _iso(PACKS[area][n])
			if real.distance_to(p) > 8:  # guhit pabalik sa totoong puwesto
				board.draw_line(real, p, Color(1, 1, 1, 0.6), 2, true)
				board.draw_circle(real, 4, Color("ff6b5e"))
			var pulse := fmod(time * 0.7 + n * 0.33, 1.0)
			board.draw_arc(p, 8 + pulse * 18, 0, TAU, 32, Color(1, 0.42, 0.37, 1.0 - pulse), 2, true)
			board.draw_circle(p, 8, Color(0.85, 0.2, 0.2, 0.55))
			_draw_mob_icon(found[n].name, found[n].sprite, found[n].tint, Rect2(p + Vector2(-18, -32), Vector2(36, 36)))
			_write(p + Vector2(0, 22), found[n].name, 13)
			if _here() and found[n].name == battle.hunt.kind:
				_mark_target(p)
	_draw_bosses()


func _mine_sites() -> Array:
	return MineData.sites(half, battle._castle_of(continent), grave, continent, 0)  # lahat: 3 job ang player


# Job, level, at mga skill sa mapa.
func _draw_job_card() -> void:
	_panel(JOB_CARD, GOLD)
	var top := JOB_CARD.position
	var y := 20.0
	for job: String in MineData.JOBS:
		var level: int = battle.mining.levels[job]
		var next := "All skills open"
		for skill: Array in MineData.SKILLS[job]:
			if level < skill[0]:
				next = "%s (Lv %d)" % [skill[1], skill[0]]
				break
		_write(top + Vector2(12, y), "%s  Lv %d" % [MineData.JOBS[job].title.to_upper(), level], 15, GOLD, 180)
		_write(top + Vector2(12, y + 14), "XP %d / %d" % [battle.mining.xps[job], MineData.need_xp(level)], 11, MUTED, 180)
		_write(top + Vector2(12, y + 27), next, 11, Color("7dff8a"), 180)
		y += 45


# Puwesto ng site sa mapa (hinati sa kalahati), o sa paligid ng hero kapag naka-zoom.
func _mine_local(site: Dictionary) -> Vector2:
	if zoomed:
		return (Vector2(site.at.x, site.at.z) - _hero_at()) / REACH
	return Vector2(site.at.x, site.at.z) / half


# Job site: diyamanteng marka, pangalan, at kung may NPC. Pindot = pupunta.
func _draw_mines() -> void:
	for site: Dictionary in _mine_sites():
		var local := _mine_local(site)
		if zoomed and (absf(local.x) > 1 or absf(local.y) > 1):
			continue
		var p := _iso(local) + Vector2(0, -14)
		var picture := "res://assets/sites/%s.png" % String(site.name).to_snake_case()
		if ResourceLoader.exists(picture):
			board.draw_texture_rect(HudStyle.art(picture), Rect2(p + Vector2(-32, -36), Vector2(64, 64)), false)
			_write(p + Vector2(0, 34), site.name, 14, site.color)
			if site.job:
				_write(p + Vector2(0, 49), "%s NPC" % MineData.JOBS[site.job].title, 12, Color.WHITE)
			continue
		var shape := PackedVector2Array([p + Vector2(0, -18), p + Vector2(18, 0), p + Vector2(0, 18), p + Vector2(-18, 0)])
		board.draw_colored_polygon(shape, INK)
		shape.append(shape[0])
		board.draw_polyline(shape, site.color, 3, true)
		if site.kind == MineData.FISH:  # isda
			board.draw_circle(p + Vector2(-2, 0), 6, site.color)
			board.draw_colored_polygon(PackedVector2Array([p + Vector2(2, 0), p + Vector2(11, -6), p + Vector2(11, 6)]), site.color)
		elif site.kind == MineData.CROP:  # halaman
			board.draw_line(p + Vector2(0, 9), p + Vector2(0, -4), site.color, 3, true)
			board.draw_circle(p + Vector2(-5, -3), 5, site.color)
			board.draw_circle(p + Vector2(5, -6), 5, site.color)
		else:  # piko
			board.draw_line(p + Vector2(-6, 8), p + Vector2(5, -3), Color("d9c08a"), 3, true)
			board.draw_arc(p + Vector2(1, 1), 9, -PI * 0.8, PI * 0.15, 12, site.color, 4, true)
		_write(p + Vector2(0, 34), site.name, 14, site.color)
		if site.job:
			_write(p + Vector2(0, 49), "%s NPC" % MineData.JOBS[site.job].title, 12, Color.WHITE)


# Pinindot ba ang job site? Lalakad doon (sa NPC kung meron), o lilipat ng kontinente.
func _tap_mine(at_screen: Vector2) -> bool:
	for site: Dictionary in _mine_sites():
		var local := _mine_local(site)
		if zoomed and (absf(local.x) > 1 or absf(local.y) > 1):
			continue
		if at_screen.distance_to(_iso(local) + Vector2(0, -14)) > 28.0:
			continue
		var to: Vector3 = site.npc if site.job else site.at
		if _here():
			battle._walk_to(to)
			battle.set_tp(to)
		else:
			battle._enter(continent, battle._area_of(to))
		return true
	return false


# Buhay na boss: kung nasaan sila ngayon. Patay: abo, may count-down.
func _draw_bosses() -> void:
	for boss in bosses:
		var local := Vector2(boss.pos.x, boss.pos.z) / half
		if zoomed:
			local = (Vector2(boss.pos.x, boss.pos.z) - _hero_at()) / REACH
			if absf(local.x) > 1 or absf(local.y) > 1:
				continue
		var p := _iso(local)
		var tint: Color = battle.bosses.TIERS[boss.tier].color
		_boss_icon(boss.tier, Rect2(p + Vector2(-18, -44), Vector2(36, 36)))
		board.draw_circle(p, 11, INK)
		var title: String = battle.bosses.title_of(boss.tier, continent)
		if not battle.bosses.alive(boss):
			tint = Color("8a8f9c")
			title += "  " + battle.RespawnClock.format(battle.bosses.seconds_left(boss))
		board.draw_circle(p, 8, tint)
		_write(p + Vector2(0, 22), title, 13, tint)


# Itsura ng mob na pinagbasehan ng boss; kakulay ng elemento ang Elemental.
func _boss_icon(tier: int, area: Rect2) -> void:
	var source: Dictionary = MobRoster.LIST[continent % MobRoster.LIST.size()][battle.bosses.TIERS[tier].source].DATA
	var tint: Color = battle.bosses.element(continent)[1] if tier == battle.bosses.ELEMENTAL else source.get("tint", Color.WHITE)
	var shade: Color = tint.lightened(0.4) if tier == battle.bosses.ELEMENTAL else Color.WHITE
	# Sariling PNG ng boss kung meron (hal. elder_wolf.png); kung wala, ang sa pinagbasehang mob.
	var picture: String = battle.bosses.title_of(tier, continent)
	if not ResourceLoader.exists("res://assets/mobs/icons/%s.png" % picture.to_snake_case()):
		picture = source.name
	else:
		shade = Color.WHITE  # sariling kulay na ang PNG
	_draw_mob_icon(picture, source.sprite, tint, area, shade)


# 5 boss ng kontinente: itsura, uri, pangalan, level o count-down. Pindot = pupunta.
func _draw_boss_card() -> void:
	_panel(BOSS_CARD, GOLD)
	var top := BOSS_CARD.position
	_write(top + Vector2(14, 24), "BOSSES", 16, GOLD, 200)
	for i in bosses.size():
		var boss: Dictionary = bosses[i]
		var at := top + Vector2(10, 34 + i * BOSS_ROW)
		var up: bool = battle.bosses.alive(boss)
		var info: Dictionary = battle.bosses.TIERS[boss.tier]
		_boss_icon(boss.tier, Rect2(at, Vector2(30, 30)))
		_write(at + Vector2(36, 13), info.title, 13, info.color, 120)
		var note: String = "Lv %d" % battle.bosses.level_of(boss.tier, continent) if up else battle.RespawnClock.format(battle.bosses.seconds_left(boss))
		_write(at + Vector2(146, 13), note, 13, Color.WHITE if up else MUTED, 80)
		_write(at + Vector2(36, 29), battle.bosses.title_of(boss.tier, continent), 13, Color.WHITE if up else MUTED, 190)


# Lapida at pangalan ng graveyard; sa zoom, kita rin ang safe zone na walang mob.
func _draw_grave() -> void:
	var at := Vector2(grave.x, grave.z)
	var local := (at - _hero_at()) / REACH if zoomed else at / half
	var radius := Graveyard.SAFE / REACH
	if zoomed:
		var ring := PackedVector2Array()
		for i in 33:  # putulin sa abot ng tanaw
			ring.append(_iso((local + Vector2.from_angle(TAU * i / 32) * radius).clamp(-Vector2.ONE, Vector2.ONE)))
		if absf(local.x) < 1 + radius and absf(local.y) < 1 + radius:
			board.draw_polyline(ring, Color("7dff8a"), 3, true)
		if absf(local.x) > 1 or absf(local.y) > 1:
			return
	var p := _iso(local)
	for slab in [Vector2(-13, 3), Vector2(13, 3), Vector2(0, 0)]:  # tatlong lapida
		var base: Vector2 = p + slab
		board.draw_rect(Rect2(base + Vector2(-6, -15), Vector2(12, 15)), Color("c9ced8"))
		board.draw_circle(base + Vector2(0, -15), 6, Color("c9ced8"))
		board.draw_line(base + Vector2(0, -18), base + Vector2(0, -8), INK, 2)
		board.draw_line(base + Vector2(-3, -15), base + Vector2(3, -15), INK, 2)
	var covered := _here() and _spot(_hero_at()).distance_to(p) < 45  # nasa ibabaw ang "You"
	_write(p + Vector2(0, -38 if covered else 20), "Graveyard", 15, Color("e4e8f0"))


# Nasa continent na ito ba ang hero? Kung oo, puwedeng lakarin.
func _here() -> bool:
	return battle.world == 0 and battle.continent == continent


# Metro sa mundo papunta sa screen; sa zoom, ang malayo ay nasa gilid sa tamang direksyon.
func _spot(at: Vector2) -> Vector2:
	if not zoomed:
		return _iso(at / half)
	var local := (at - _hero_at()) / REACH
	return _iso(local / maxf(1.0, maxf(absf(local.x), absf(local.y))))


# Marka ng Teleport Scroll location.
func _draw_tp() -> void:
	if not _here() or battle.tp_spot == Vector3.INF:
		return
	var p := _spot(Vector2(battle.tp_spot.x, battle.tp_spot.z))
	var points := PackedVector2Array([p, p + Vector2(-11, -16), p + Vector2(0, -32), p + Vector2(11, -16)])
	board.draw_colored_polygon(points, Color("c58bff"))
	points.append(p)
	board.draw_polyline(points, INK, 2, true)
	_write(p + Vector2(0, -38), "TP", 16, Color("e0c4ff"))


# Linya mula sa hero papunta sa pupuntahan.
func _draw_route() -> void:
	if not _here() or battle.move_to == Vector3.INF:
		return
	var from := _spot(_hero_at())
	var to := _spot(Vector2(battle.move_to.x, battle.move_to.z))
	board.draw_dashed_line(from, to, Color("8fe0ff"), 3, 10)
	board.draw_circle(to, 6, Color("ffd84a"))
	board.draw_arc(to, 11, 0, TAU, 24, Color("ffd84a"), 2, true)


func _draw_hero() -> void:
	if not _here():
		return
	var p := _spot(_hero_at())
	board.draw_arc(p, 14 + sin(time * 4) * 2, 0, TAU, 32, Color("8fe0ff"), 3, true)
	board.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -16), p + Vector2(8, -16), p]), Color("8fe0ff"))
	board.draw_circle(p + Vector2(0, -20), 9, Color("8fe0ff"))
	_write(p + Vector2(0, 32), "You", 18, Color("8fe0ff"))


func _draw_names() -> void:
	for i in NAMES_AT.size():
		_write(_iso(NAMES_AT[i]) + Vector2(0, 12), (ZONES if continent == 0 else SIDES)[i], 20, Color(1, 1, 1, 0.8))


# Dulo ng daan (-1..1): hanggang gilid lang kung may katabing kontinente.
func _road_ends(axis: int) -> Vector2:
	var near := WorldMap.neighbours(continent)
	var ends := Vector2(-1.0 if near["W" if axis == 0 else "N"] >= 0 else -0.02, 1.0 if near["E" if axis == 0 else "S"] >= 0 else 0.02)
	if axis == 1 and near.N < 0 and WorldData.has_castle(continent):
		ends.x = -0.05  # maikling daan papunta sa pinto ng castle
	return ends


# Kaparehong mga puwesto ng puno sa laro (Decor.forest_spots), may hawan sa job site at graveyard.
func _plant_woods() -> void:
	if continent != 0:
		return
	var size: float = battle.CHUNK
	var first := Vector2i((Decor.FOREST.position / size).floor())
	var last := Vector2i((Decor.FOREST.end / size).ceil())
	var clearings := _mine_sites()
	for x in range(first.x, last.x):
		for y in range(first.y, last.y):
			for spot: Vector3 in Decor.forest_spots(Vector2i(x, y), size):
				if spot.distance_to(grave) < Graveyard.CLEAR + 2.0:
					continue
				if clearings.any(func(site): return spot.distance_to(site.at) < site.radius + 2.0):
					continue
				woods.append(Vector2(spot.x, spot.z))
	woods.sort_custom(func(a, b): return a.x + a.y < b.x + b.y)


func _tree_icon(at: Vector2, tall: float, shade: bool) -> void:
	var points := PackedVector2Array([at + Vector2(-0.4 * tall, 0), at + Vector2(0, -tall), at + Vector2(0.4 * tall, 0)])
	painter.draw_colored_polygon(points, Color("2f8a3c") if shade else Color("1f6b2c"))


# Buong mapa: ang eksaktong sakop ng gubat; mas dumarami ang puno habang nagzu-zoom.
func _draw_woods_ground() -> void:
	if woods.is_empty():
		return
	var area: Rect2 = Decor.FOREST
	painter.draw_colored_polygon(_tile(area.position / half, area.end / half), Color(0.06, 0.28, 0.1, 0.85))
	var step := maxi(1, int(8.0 / (view_scale * view_scale)))
	for i in range(0, woods.size(), step):
		_tree_icon(_iso(woods[i] / half), clampf(3.0 + 2.0 * view_scale, 5.0, 14.0), i % 3 == 0)


# Naka-zoom: ang bahaging abot ng tanaw lang.
func _draw_woods_near() -> void:
	if woods.is_empty():
		return
	_patch(Decor.FOREST, Color(0.06, 0.28, 0.1, 0.85))
	var here := _hero_at()
	var seen: Array[Vector2] = []
	for spot in woods:
		var local := (spot - here) / REACH
		if absf(local.x) <= 1.0 and absf(local.y) <= 1.0:
			seen.append(local)
	var step := maxi(1, seen.size() / 250)
	var tall := clampf(4200.0 / REACH, 7.0, 22.0)
	for i in range(0, seen.size(), step):
		_tree_icon(_iso(seen[i]), tall, i % 3 == 0)


func _draw_forest() -> void:
	if woods.is_empty():
		return
	_write(_iso(Decor.FOREST.end / half) + Vector2(0, 16), "Elder Forest", 16, Color("b8f0a0"))


# Saan papunta ang 4 na dulo ng daan.
func _draw_exits() -> void:
	var near := WorldMap.neighbours(continent)
	for way: String in WorldMap.WAYS:
		if near[way] >= 0:
			var at := _iso(WorldMap.WAYS[way] * 1.07)
			_write(at + Vector2(0, 6), "to %d. %s" % [near[way] + 1, WorldData.continent_name(near[way])], 15, GOLD)


func _draw_compass() -> void:
	var north := Vector2(880, 170)  # pahilaga = -z, pataas-pakanan sa isometric
	var way := Vector2(ISO.x, -ISO.y).normalized()
	board.draw_circle(north, 22, PANEL)
	board.draw_arc(north, 22, 0, TAU, 32, GOLD, 2, true)
	board.draw_line(north - way * 14, north + way * 14, Color("ff6b5e"), 4, true)
	board.draw_circle(north + way * 14, 5, Color("ff6b5e"))
	_write(north + Vector2(0, -28), "N", 18, GOLD)


func _draw_panels() -> void:
	_panel(Rect2(370, 10, 540, 70), GOLD)
	_write(Vector2(640, 42), "%d. %s  Tactical Map" % [continent + 1, WorldData.continent_name(continent)], 28, GOLD)
	_write(Vector2(640, 68), "%s  |  Tap map or card to %s" % ["%.0f x %.0f km" % [half.x / 500, half.y / 500] if half.x >= 500 else "%.0f x %.0f m" % [half.x * 2, half.y * 2], "walk" if _here() else "travel"], 16, MUTED)

	var hero_area: int = battle._area_of(battle.hero.position) if _here() else -1
	for i in cards.size():
		var card := cards[i]
		_panel(card, Color("8fe0ff") if i == hero_area else _ground(i).lightened(0.2))
		var at := card.position
		board.draw_rect(Rect2(at + Vector2(10, 10), Vector2(6, 22)), _ground(i))
		_write(at + Vector2(24, 29), (ZONES if continent == 0 else SIDES)[i], 20, Color.WHITE, 210)
		var found := MobRoster.area(continent, i)
		var levels := WorldData.area_levels(continent, i)
		for n in 3:
			_draw_mob_icon(found[n].name, found[n].sprite, found[n].tint, Rect2(at + Vector2(12, ROW_TOP + n * ROW_STEP), Vector2(30, 30)))
			if _here() and found[n].name == battle.hunt.kind:
				board.draw_rect(Rect2(at + Vector2(8, ROW_TOP + n * ROW_STEP), Vector2(card.size.x - 16, 32)), Color(1, 0.3, 0.24, 0.45))
			_write(at + Vector2(50, ROW_TOP + 22 + n * ROW_STEP), "%s  Lv %d" % [found[n].name, levels[n]], 19, Color.WHITE, 214)
		if i == hero_area:
			_write(at + Vector2(10, 152), "You are here", 14, Color("8fe0ff"), 250)

	_panel(quest_card, Color("ffd84a"))
	var top := quest_card.position
	_write(top + Vector2(14, 28), "QUEST ZONE", 16, Color("ffd84a"), 220)
	_write(top + Vector2(14, 56), QUEST.name, 22, Color.WHITE, 220)
	_write(top + Vector2(14, 84), "Hunt %s in the" % MobRoster.area(continent, 0)[2].name, 16, MUTED, 220)
	_write(top + Vector2(14, 104), "marked ring at the center.", 16, MUTED, 220)
	_write(top + Vector2(14, 144), "Tap to walk there" if _here() else "Tap to travel", 18, Color("ffd84a"), 220)

	_draw_boss_card()
	_draw_job_card()

	_panel(Rect2(16, 488, 240, 216), GOLD)
	_write(Vector2(30, 516), "LEGEND", 16, GOLD, 200)
	var rows := [["You", Color("8fe0ff")], ["Mob pack", Color("ff6b5e")], ["Quest zone", Color("ffd84a")], ["Road", _road()], ["Center border", Color.WHITE], ["Graveyard", Color("c9ced8")]]
	for i in rows.size():
		var y := 542.0 + i * 28
		board.draw_circle(Vector2(32, y - 6), 6, rows[i][1])
		_write(Vector2(44, y), rows[i][0], 14, Color.WHITE, 96)
	for i in battle.bosses.TIERS.size():  # ikalawang hanay: mga boss
		var y: float = 542.0 + i * 28
		var info: Dictionary = battle.bosses.TIERS[i]
		board.draw_circle(Vector2(150, y - 6), 6, info.color)
		_write(Vector2(162, y), info.title, 14, Color.WHITE, 92)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMagnifyGesture:
		_zoom_at(event.position, event.factor)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom_at(event.position, 1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.15)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_at = event.position
			dragging = false
		else:
			if press_at != Vector2.INF and not dragging:  # sa pagbitaw ang tap, para hindi mapagkamalang drag
				_tap(event.position)
			press_at = Vector2.INF
	elif event is InputEventMouseMotion and press_at != Vector2.INF and fingers.size() < 2:
		if not dragging and event.position.distance_to(press_at) > DRAG_START:
			dragging = true
			_pan_to(view_offset + event.position - press_at)
		elif dragging:
			_pan_to(view_offset + event.relative)


func _tap(at_screen: Vector2) -> void:
	for panel in [Rect2(370, 10, 540, 70), Rect2(16, 488, 240, 216), JOB_CARD]:  # header, legend, at job
		if panel.has_point(at_screen):
			return
	if BOSS_CARD.has_point(at_screen):
		_tap_boss(floori((at_screen.y - BOSS_CARD.position.y - 34) / BOSS_ROW))
		return
	if _tap_mine(at_screen):
		return
	if _tap_place(at_screen):
		return
	if _tap_mob(at_screen):
		return
	var area := -1
	var at := Vector2.INF  # hinati sa kalahati ng mapa
	for i in cards.size():
		if cards[i].has_point(at_screen):
			area = i
			var spot: Vector3 = battle._area_spot(i) if _here() else Vector3.ZERO
			at = Vector2(spot.x, spot.z) / half
	if quest_card.has_point(at_screen):
		area = QUEST.area
		at = QUEST.at
	if area < 0:
		var point := _from_iso(at_screen)
		if absf(point.x) > 1 or absf(point.y) > 1:
			return
		if zoomed:  # galing sa paligid ng hero papunta sa hati ng buong mapa
			point = ((_hero_at() + point * REACH) / half).clamp(-Vector2.ONE, Vector2.ONE)
		area = MobData.area_of(point)
		at = point
	if _here():
		var goal := Vector3(at.x * half.x, 0, at.y * half.y)
		battle._walk_to(goal)  # bukas pa rin; X ang pangsara
		battle.set_tp(goal)
	else:
		battle._enter(continent, area)


# Parehong kontinente = lalakad papunta sa boss; iba = lilipat sa area niya.
func _tap_boss(row: int) -> void:
	if row < 0 or row >= bosses.size():
		return
	var at: Vector3 = bosses[row].pos
	if _here():
		battle._walk_to(at)
		battle.set_tp(at)
	else:
		battle._enter(continent, battle._area_of(at))


# Pinindot ang icon ng kastilyo o graveyard: doon mismo pupunta, hindi sa katabi ng icon.
func _tap_place(at: Vector2) -> bool:
	if not _here():
		return false
	var places := [[grave, Vector2(0, -10)]]
	var box: Rect2 = battle._castle_of(continent)
	if box.has_area():
		places.append([Vector3(0, 0, box.end.y + 1.2), Vector2(0, -24)])  # harap ng pinto
	for place: Array in places:
		var spot: Vector3 = place[0]
		if at.distance_to(_spot(Vector2(spot.x, spot.z)) + place[1]) < 28.0:
			battle._walk_to(spot)
			battle.set_tp(spot)
			return true
	return false


# Pinindot ba ang isang mob? Sa card (hanay), sa kawan sa mapa, o sa mob mismo kapag naka-zoom.
func _tap_mob(at: Vector2) -> bool:
	for i in cards.size():
		var row := floori((at.y - cards[i].position.y - ROW_TOP) / ROW_STEP)
		if cards[i].has_point(at) and row >= 0 and row < 3:
			_hunt(i * 3 + row)
			return true
	var best := 30.0
	var zone := -1
	var found: Variant = null
	if zoomed:
		for mob in battle.mobs:
			var gap := at.distance_to(_near(Vector2(mob.position.x, mob.position.z)) + Vector2(0, -18))
			if gap < best:
				best = gap
				found = mob
				zone = battle.hunt.zone_named(continent, mob.data.name)
	else:
		var spots := _pack_spots()
		for i in spots.size():
			var gap := at.distance_to(spots[i] + Vector2(0, -10))
			if gap < best:
				best = gap
				zone = i
	if zone < 0:
		return false
	_hunt(zone, found)
	return true


# Piliin ang mob; sa parehong kontinente, doon din ang TP location.
func _hunt(zone: int, mob: Variant = null) -> void:
	var here := _here()
	battle.hunt.from_map(continent, zone, mob)
	if not here:
		return
	var goal: Vector3 = battle.target.position if is_instance_valid(battle.target) else battle.move_to
	if goal != Vector3.INF:
		battle.set_tp(goal)

extends "res://scripts/area_map.gd"
# Isometric na tactical map ng mga kontinente ng Earth: hunting areas at quest zone.
# Kapag nasa kontinenteng iyon na, lalakad ang hero sa tinap na punto; kung galing sa iba, diretso sa area.

const HudStyle := preload("res://scripts/hud_style.gd")

const CENTER := Vector2(640, 372)
const ISO := Vector2(712, 436)  # lapad at taas ng diamond
const DEPTH := 24.0  # kapal ng lupa
const REACH := 30.0  # metro mula sa hero hanggang gilid kapag naka-zoom
const INK := Color("101a2b")
const PANEL := Color("18263d")
const GOLD := Color("d9c08a")
const MUTED := Color("9fb0c8")
const GROUND := [Color("6fa552"), Color("7d5a86"), Color("8a7357")]  # gitna, kanluran, silangan
const ZONES := ["Slime Meadow", "Wolf Ridge", "Goblin Woods"]  # Continent 1
const SIDES := ["Central Grounds", "West Grounds", "East Grounds"]
# Pwesto ng mga kawan sa mapa, hinati sa kalahati ng mapa (-1 hanggang 1).
const PACKS := [  # isang kawan bawat mob, nasa loob ng sarili niyang zone
	[Vector2(0.0, 0.17), Vector2(-0.2, 0.11), Vector2(0.2, -0.08)],
	[Vector2(-0.66, 0.14), Vector2(-0.7, -0.62), Vector2(-0.25, 0.75)],
	[Vector2(0.66, 0.14), Vector2(0.45, -0.66), Vector2(0.7, 0.62)],
]
# Palabas lang muna: wala pang quest system (walang bilang at pabuya).
const Mob := preload("res://scripts/mobs/mob.gd")
const MapLayout := preload("res://scripts/map_layout.gd")
const QUEST := {"name": "Spore Cleanup", "at": Vector2(0.2, 0.18), "area": 0}  # zone ng Mushroom: silangang bahagi ng gitna

var cards: Array[Rect2] = [Rect2(1024, 96, 240, 132), Rect2(1024, 240, 240, 132), Rect2(1024, 384, 240, 132)]
var quest_card := Rect2(16, 96, 240, 164)
var scenery := []  # [pwesto, area], nakaayos mula likod papuntang harap
var time := 0.0
var zoomed := false  # malapitan sa paligid ng hero
var layout := {}  # anyong-lupa ayon sa pangalan ng kontinente


func _ready() -> void:
	theme = HudStyle.theme()
	super()
	color = INK
	layout = MapLayout.of(WorldData.continent_name(continent))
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
	if _here():
		var button := _nav("Zoom", Vector2(1024, 12), 160)
		button.pressed.connect(func():
			zoomed = not zoomed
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


# Walang puno o bato sa daan, kastilyo, kawan, at quest zone.
func _clear(at: Vector2) -> bool:
	if absf(at.x) < 0.05 or absf(at.y) < 0.05 or (WorldData.has_castle(continent) and at.distance_to(_castle_icon()) < 0.14):
		return false
	if at.distance_to(QUEST.at) < 0.16:
		return false
	for shape in layout.shapes:  # walang puno o bato sa tubig, lava, atbp.
		if Geometry2D.is_point_in_polygon(at, shape.points):
			return false
	for peak in layout.peaks:
		if at.distance_to(peak[0]) < 0.06 * peak[1]:
			return false
	for pack in PACKS:
		for spot in pack:
			if at.distance_to(spot) < 0.13:
				return false
	return true


func _process(delta: float) -> void:
	time += delta
	board.queue_redraw()


func _iso(at: Vector2) -> Vector2:
	return CENTER + Vector2((at.x - at.y) * ISO.x, (at.x + at.y) * ISO.y) / 4


func _from_iso(point: Vector2) -> Vector2:
	var d := (point - CENTER) * 4 / ISO
	return Vector2(d.x + d.y, d.y - d.x) / 2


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


# Kulay ng gitna at daan: ang Continent 1 ay dati, ang iba ay ayon sa tema nila sa laro.
func _ground(i: int) -> Color:
	return Color(WorldData.place(0, continent).ground) if i == 0 and continent > 0 else GROUND[i]


func _road() -> Color:
	return Color(WorldData.place(0, continent).path) if continent > 0 else Color("c2a675")


func _draw_board() -> void:
	if zoomed:
		_draw_zoom()
		_draw_compass()
		_draw_panels()
		_draw_status()
		return
	_draw_land()
	for item in scenery:
		_draw_scenery(item[0], item[1])
	_draw_peaks()
	if WorldData.has_castle(continent):
		_draw_castle()
	_draw_quest_zone()
	_draw_packs()
	_draw_route()
	_draw_hero()
	_draw_names()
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
	_patch(Rect2(-half.x, -half.y, half.x, half.y * 2), GROUND[1])
	_patch(Rect2(0, -half.y, half.x, half.y * 2), GROUND[2])
	_patch(Rect2(-core, core * 2), _ground(0))
	_draw_features()
	_draw_zones()
	_patch(Rect2(-half.x, -1.25, half.x * 2, 2.5), _road())
	_patch(Rect2(-1.25, -half.y, 2.5, half.y * 2), _road())
	for i in range(-3, 4):  # guhit kada 10 m, sumasabay sa lakad
		var x := (snappedf(here.x, 10) + i * 10 - here.x) / REACH
		var z := (snappedf(here.y, 10) + i * 10 - here.y) / REACH
		if absf(x) <= 1:
			board.draw_line(_iso(Vector2(x, -1)), _iso(Vector2(x, 1)), Color(1, 1, 1, 0.12), 1, true)
		if absf(z) <= 1:
			board.draw_line(_iso(Vector2(-1, z)), _iso(Vector2(1, z)), Color(1, 1, 1, 0.12), 1, true)
	var edge := _tile(-Vector2.ONE, Vector2.ONE)
	edge.append(edge[0])
	board.draw_polyline(edge, GOLD, 4, true)
	for height in range(0, 33, 4):  # pinatong na patong = pader ng kastilyo
		_patch(battle.castle, Color("e8e4dc") if height == 32 else Color("8f8a82"), height)
	var box: Rect2 = battle.castle
	for corner in [box.position, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), box.end]:
		if box.has_area() and ((corner - here) / REACH).abs() <= Vector2.ONE:  # tore sa kanto
			var base := _near(corner)
			board.draw_rect(Rect2(base + Vector2(-11, -52), Vector2(11, 52)), Color("e8e4dc"))
			board.draw_rect(Rect2(base + Vector2(0, -52), Vector2(11, 52)), Color("b9b4ab"))
			board.draw_colored_polygon(PackedVector2Array([base + Vector2(-15, -52), base + Vector2(0, -74), base + Vector2(15, -52)]), Color("a8473f"))
	var gate := Vector2(box.get_center().x, box.end.y)
	if box.has_area() and ((gate - here) / REACH).abs() <= Vector2.ONE:
		board.draw_rect(Rect2(_near(gate) + Vector2(-7, -20), Vector2(14, 20)), Color("5a3a1e"))

	var near: Array = battle.mobs.filter(func(mob): return ((Vector2(mob.position.x, mob.position.z) - here) / REACH).abs() <= Vector2.ONE)
	near.sort_custom(func(a, b): return a.position.x + a.position.z < b.position.x + b.position.z)
	for mob in near:
		var p := _near(Vector2(mob.position.x, mob.position.z))
		board.draw_circle(p, 12, Color(0.85, 0.2, 0.2, 0.55))
		board.draw_texture_rect(mob.get_meta("sprite"), Rect2(p + Vector2(-24, -42), Vector2(48, 48)), false, mob.get_meta("tint"))
	_draw_peaks()
	_draw_route()
	_draw_hero()
	_write(Vector2(640, 626), "%.0f x %.0f m around you" % [REACH * 2, REACH * 2], 18, MUTED)


func _draw_land() -> void:
	# Gilid ng lupa sa harap.
	var drop := Vector2(0, DEPTH)
	var left := _iso(Vector2(-1, 1))
	var front := _iso(Vector2(1, 1))
	var right := _iso(Vector2(1, -1))
	board.draw_colored_polygon(PackedVector2Array([left, front, front + drop, left + drop]), Color("5a4330"))
	board.draw_colored_polygon(PackedVector2Array([front, right, right + drop, front + drop]), Color("45331f"))

	var core := MobData.CORE
	board.draw_colored_polygon(_tile(Vector2(-1, -1), Vector2(0, 1)), GROUND[1])
	board.draw_colored_polygon(_tile(Vector2(0, -1), Vector2(1, 1)), GROUND[2])
	board.draw_colored_polygon(_tile(Vector2(-core, -core), Vector2(core, core)), _ground(0))
	_draw_features()
	for i in range(-4, 5):  # tactical grid
		var t := i / 5.0
		board.draw_line(_iso(Vector2(t, -1)), _iso(Vector2(t, 1)), Color(1, 1, 1, 0.1), 1, true)
		board.draw_line(_iso(Vector2(-1, t)), _iso(Vector2(1, t)), Color(1, 1, 1, 0.1), 1, true)
	_draw_zones()
	for road in [[Vector2(-1, 0), Vector2(1, 0)], [Vector2(0, -1), Vector2(0, 1)]]:
		board.draw_line(_iso(road[0]), _iso(road[1]), _road(), 7, true)
	var safe := _tile(Vector2(-core, -core), Vector2(core, core))
	safe.append(safe[0])
	board.draw_polyline(safe, Color.WHITE, 2, true)
	var edge := _tile(-Vector2.ONE, Vector2.ONE)
	edge.append(edge[0])
	board.draw_polyline(edge, GOLD, 4, true)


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
		board.draw_dashed_line(_iso(from), _iso(to), Color(1, 1, 1, 0.55), 2, 8)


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
				board.draw_colored_polygon(part, shape.color)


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
		board.draw_colored_polygon(PackedVector2Array([left, top, p]), peak[2].lightened(0.15))
		board.draw_colored_polygon(PackedVector2Array([p, top, right]), peak[2].darkened(0.2))
		if peak[3]:  # niyebe sa tuktok
			board.draw_colored_polygon(PackedVector2Array([top.lerp(left, 0.35), top, top.lerp(right, 0.35), top.lerp(p, 0.25)]), Color.WHITE)


# Puno sa gitna, kabute sa kanluran, bato sa silangan.
func _draw_scenery(at: Vector2, area: int) -> void:
	var p := _iso(at)
	board.draw_circle(p, 5, Color(0, 0, 0, 0.2))
	if area == 0:
		board.draw_line(p, p - Vector2(0, 6), Color("7a4a21"), 3)
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -4), p + Vector2(0, -20), p + Vector2(7, -4)]), Color("2f6b3a"))
	elif area == 1:
		board.draw_line(p, p - Vector2(0, 8), Color("e8dcc8"), 3)
		board.draw_circle(p - Vector2(0, 10), 6, Color("c96a8a"))
		board.draw_circle(p - Vector2(2, 11), 1.5, Color.WHITE)
	else:
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(-3, -11), p + Vector2(4, -8), p + Vector2(9, 0)]), Color("5f5a57"))
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -11), p + Vector2(4, -8), p + Vector2(0, -3)]), Color("8b8580"))


# Puwesto ng kastilyo sa mapa; sa maliit na kontinente ay mas malayo sa gitna.
func _castle_icon() -> Vector2:
	return Vector2(0, -0.17 if continent == 0 else -0.53)


func _draw_castle() -> void:
	var at := _iso(_castle_icon())  # pinalaki para makita; sa laro ay 22 x 14 m lang
	for x in [-24.0, 24.0, 0.0]:
		var height := 40.0 if x == 0.0 else 28.0
		var base := at + Vector2(x, 0 if x == 0.0 else 6)
		board.draw_rect(Rect2(base + Vector2(-10, -height), Vector2(10, height)), Color("e8e4dc"))
		board.draw_rect(Rect2(base + Vector2(0, -height), Vector2(10, height)), Color("b9b4ab"))
		board.draw_colored_polygon(PackedVector2Array([base + Vector2(-13, -height), base + Vector2(0, -height - 18), base + Vector2(13, -height)]), Color("a8473f"))
	board.draw_rect(Rect2(at + Vector2(-5, -12), Vector2(10, 12)), Color("5a3a1e"))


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


func _draw_packs() -> void:
	for area in PACKS.size():
		var found := MobRoster.area(continent, area)
		for n in PACKS[area].size():
			var p := _iso(PACKS[area][n])
			var pulse := fmod(time * 0.7 + n * 0.33, 1.0)
			board.draw_arc(p, 8 + pulse * 18, 0, TAU, 32, Color(1, 0.42, 0.37, 1.0 - pulse), 2, true)
			board.draw_circle(p, 8, Color(0.85, 0.2, 0.2, 0.55))
			board.draw_texture_rect(found[n].sprite, Rect2(p + Vector2(-18, -32), Vector2(36, 36)), false, found[n].tint)
			_write(p + Vector2(0, 22), found[n].name, 13)


# Nasa continent na ito ba ang hero? Kung oo, puwedeng lakarin.
func _here() -> bool:
	return battle.world == 0 and battle.continent == continent


# Metro sa mundo papunta sa screen; sa zoom, ang malayo ay nasa gilid sa tamang direksyon.
func _spot(at: Vector2) -> Vector2:
	if not zoomed:
		return _iso(at / half)
	var local := (at - _hero_at()) / REACH
	return _iso(local / maxf(1.0, maxf(absf(local.x), absf(local.y))))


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
	for spot in [[0, Vector2(0.27, 0.27)], [1, Vector2(-0.62, 0.66)], [2, Vector2(0.78, -0.22)]]:
		_write(_iso(spot[1]) + Vector2(0, 12), (ZONES if continent == 0 else SIDES)[spot[0]], 22)


func _draw_compass() -> void:
	var north := Vector2(880, 170)  # pahilaga = -z, pataas-pakanan sa isometric
	var way := (_iso(Vector2(0, -1)) - CENTER).normalized()
	board.draw_circle(north, 22, PANEL)
	board.draw_arc(north, 22, 0, TAU, 32, GOLD, 2, true)
	board.draw_line(north - way * 14, north + way * 14, Color("ff6b5e"), 4, true)
	board.draw_circle(north + way * 14, 5, Color("ff6b5e"))
	_write(north + Vector2(0, -28), "N", 18, GOLD)


func _draw_panels() -> void:
	_panel(Rect2(370, 10, 540, 70), GOLD)
	_write(Vector2(640, 42), "%d. %s  Tactical Map" % [continent + 1, WorldData.continent_name(continent)], 28, GOLD)
	_write(Vector2(640, 68), "%s  |  Tap map or card to %s" % ["%.0f x %.0f km" % [half.x / 500, half.y / 500] if continent == 0 else "%.0f x %.0f m" % [half.x * 2, half.y * 2], "walk" if _here() else "travel"], 16, MUTED)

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
			board.draw_texture_rect(found[n].sprite, Rect2(at + Vector2(12, 38 + n * 25), Vector2(22, 22)), false, found[n].tint)
			_write(at + Vector2(40, 55 + n * 25), "%s  Lv %d" % [found[n].name, levels[n]], 15, Color.WHITE, 195)
		if i == hero_area:
			_write(at + Vector2(10, 124), "You are here", 14, Color("8fe0ff"), 220)

	_panel(quest_card, Color("ffd84a"))
	var top := quest_card.position
	_write(top + Vector2(14, 28), "QUEST ZONE", 16, Color("ffd84a"), 220)
	_write(top + Vector2(14, 56), QUEST.name, 22, Color.WHITE, 220)
	_write(top + Vector2(14, 84), "Hunt %s in the" % MobRoster.area(continent, 0)[2].name, 16, MUTED, 220)
	_write(top + Vector2(14, 104), "marked ring at the center.", 16, MUTED, 220)
	_write(top + Vector2(14, 144), "Tap to walk there" if _here() else "Tap to travel", 18, Color("ffd84a"), 220)

	_panel(Rect2(16, 516, 240, 188), GOLD)
	_write(Vector2(30, 544), "LEGEND", 16, GOLD, 200)
	var rows := [["You", Color("8fe0ff")], ["Mob pack", Color("ff6b5e")], ["Quest zone", Color("ffd84a")], ["Road", _road()], ["Center border", Color.WHITE]]
	for i in rows.size():
		var y := 570.0 + i * 28
		board.draw_circle(Vector2(40, y - 6), 7, rows[i][1])
		_write(Vector2(58, y), rows[i][0], 17, Color.WHITE, 190)


func _on_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var area := -1
	var at := Vector2.INF  # hinati sa kalahati ng mapa
	for i in cards.size():
		if cards[i].has_point(event.position):
			area = i
			var spot: Vector3 = battle._area_spot(i) if _here() else Vector3.ZERO
			at = Vector2(spot.x, spot.z) / half
	if quest_card.has_point(event.position):
		area = QUEST.area
		at = QUEST.at
	if area < 0:
		var point := _from_iso(event.position)
		if absf(point.x) > 1 or absf(point.y) > 1:
			return
		if zoomed:  # galing sa paligid ng hero papunta sa hati ng buong mapa
			point = ((_hero_at() + point * REACH) / half).clamp(-Vector2.ONE, Vector2.ONE)
		area = MobData.area_of(point)
		at = point
	if _here():
		battle._walk_to(Vector3(at.x * half.x, 0, at.y * half.y))  # bukas pa rin; X ang pangsara
	else:
		battle._enter(continent, area)

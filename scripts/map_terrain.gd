# FILE: map_terrain.gd
# PURPOSE: Itsura ng lupa, palamuti, at daan ng tactical map, ayon sa tema ng kontinente.
# DEPENDS: tactical_map.gd (board, _iso), world_data.gd
# VERSION: v1 | 2026-12-30
extends RefCounted

# Kasunod ng WorldData.THEMES: Earth, Desert, Snow, Swamp, Volcano, Night Forest, Sky.
# mark: detalye sa daan (bato, guhit, bakas, tabla).
const ROADS := [
	{"fill": Color("c2a675"), "edge": Color("8a7048"), "mark": Color("a58a5c"), "kind": "pebble"},
	{"fill": Color("ecd093"), "edge": Color("a8793f"), "mark": Color("b98c4e"), "kind": "dash"},
	{"fill": Color("a9c3da"), "edge": Color("ffffff"), "mark": Color("7f9db8"), "kind": "track"},
	{"fill": Color("80603c"), "edge": Color("3b2a18"), "mark": Color("4a351f"), "kind": "plank"},
	{"fill": Color("2b2224"), "edge": Color("ff7a2a"), "mark": Color("5a4648"), "kind": "pebble"},
	{"fill": Color("656b88"), "edge": Color("2e3048"), "mark": Color("9aa0bf"), "kind": "pebble"},
	{"fill": Color("ffd76a"), "edge": Color("ffffff"), "mark": Color("d9a93a"), "kind": "plank"},
]


static func theme_of(continent: int) -> int:
	return continent % ROADS.size()


static func road_color(continent: int) -> Color:
	var style: Dictionary = ROADS[theme_of(continent)]
	return style.edge if style.fill.v < 0.25 else style.fill  # kita pa rin sa legend


# Kulay ng gitna (0), kanluran (1), silangan (2): iisang tema, magkakaibang tono.
static func ground(base: Color, area: int) -> Color:
	if area == 0:
		return base
	if area == 1:
		return base.darkened(0.18).lerp(Color("3f6f6a"), 0.18)
	return base.darkened(0.12).lerp(Color("8a6a50"), 0.3)


# Daan mula a hanggang b. axis 0 = pahalang (x), 1 = pababa (y); lahat ay nasa -1..1 ng mapa.
static func road(map: Node, axis: int, cross: float, a: float, b: float, width: float, step: float, phase: float) -> void:
	if b <= a or absf(cross) - width >= 1.0:
		return
	var style: Dictionary = ROADS[theme_of(map.continent)]
	var at := func(t: float, s: float) -> Vector2:
		var c := clampf(cross + s, -1.0, 1.0)
		return map._iso(Vector2(t, c) if axis == 0 else Vector2(c, t))
	var strip := func(half_width: float, tint: Color) -> void:
		var points := PackedVector2Array([at.call(a, -half_width), at.call(b, -half_width), at.call(b, half_width), at.call(a, half_width)])
		if not Geometry2D.triangulate_polygon(points).is_empty():
			map.painter.draw_colored_polygon(points, tint)
	strip.call(width * 1.35, style.edge)
	strip.call(width, style.fill)
	var t := a + fposmod(phase - a, step)
	var odd := false
	while t < b:
		odd = not odd
		match style.kind:
			"plank":
				map.painter.draw_line(at.call(t, -width), at.call(t, width), style.mark, 2, true)
			"dash":
				map.painter.draw_line(at.call(t, 0.0), at.call(minf(t + step * 0.5, b), 0.0), style.mark, 2, true)
			"track":
				for side in [-0.45, 0.45]:
					map.painter.draw_line(at.call(t, width * side), at.call(minf(t + step * 0.7, b), width * side), style.mark, 2, true)
			_:
				map.painter.draw_circle(at.call(t, width * (0.45 if odd else -0.45)), 2.0, style.mark)
		t += step


# Mga patse ng lupa para hindi patag ang kulay. [puwesto, laki, liwanag]
static func patches() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var found := []
	for i in 170:
		found.append([Vector2(rng.randf_range(-0.94, 0.94), rng.randf_range(-0.94, 0.94)), rng.randf_range(0.015, 0.05), rng.randf_range(-0.09, 0.09)])
	return found


static func patch(map: Node, at: Vector2, size: float, shade: float) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(map._iso(at + Vector2.from_angle(TAU * i / 8) * size))
	map.painter.draw_colored_polygon(points, Color(1, 1, 1, shade) if shade > 0 else Color(0, 0, 0, -shade))


# Puno, cactus, bato, atbp. ayon sa tema; bato sa silangan.
static func scenery(map: Node, at: Vector2, area: int) -> void:
	var board: Control = map.painter
	var p: Vector2 = map._iso(at)
	var theme := theme_of(map.continent)
	var kind: String = map.WorldData.THEMES[theme].prop
	var leaf := Color(map.WorldData.THEMES[theme].leaf)
	board.draw_circle(p, 5, Color(0, 0, 0, 0.2))
	if area == 2 or kind == "rock":
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 0), p + Vector2(-3, -11), p + Vector2(4, -8), p + Vector2(9, 0)]), Color("5f5a57"))
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -11), p + Vector2(4, -8), p + Vector2(0, -3)]), Color("ff7a2a") if theme == 4 else Color("8b8580"))
	elif kind == "cactus":
		board.draw_line(p, p - Vector2(0, 18), leaf, 5)
		for side in [-1.0, 1.0]:
			board.draw_line(p + Vector2(0, -8 - side * 2), p + Vector2(6 * side, -8 - side * 2), leaf, 3)
			board.draw_line(p + Vector2(6 * side, -8 - side * 2), p + Vector2(6 * side, -15 - side * 2), leaf, 3)
	elif kind == "dead":
		board.draw_line(p, p - Vector2(0, 17), Color("3a2e22"), 3)
		board.draw_line(p - Vector2(0, 9), p + Vector2(7, -16), Color("3a2e22"), 2)
		board.draw_line(p - Vector2(0, 12), p + Vector2(-6, -18), Color("3a2e22"), 2)
	elif kind == "cloud":
		for x in [-6.0, 0.0, 6.0]:
			board.draw_circle(p + Vector2(x, -5 if x else -8), 6, Color(1, 1, 1, 0.9))
	else:
		board.draw_line(p, p - Vector2(0, 6), Color("7a4a21"), 3)
		board.draw_colored_polygon(PackedVector2Array([p + Vector2(-7, -4), p + Vector2(0, -20), p + Vector2(7, -4)]), leaf)
		if theme == 2:  # niyebe sa tuktok
			board.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -13), p + Vector2(0, -20), p + Vector2(3, -13)]), Color.WHITE)

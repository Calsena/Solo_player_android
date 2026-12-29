# FILE: map_layout.gd
# PURPOSE: Anyong-lupa ng tactical map, iba ang bawat kontinente ayon sa pangalan. Palamuti lang (walang harang).
# VERSION: v1 | 2026-12-29 | bago

# Lahat ng puwesto ay hinati sa kalahati ng mapa (-1 hanggang 1). -y = hilaga.
# Bawat hugis: {"points": PackedVector2Array, "color": Color}. Bawat bundok: [puwesto, laki, kulay, may niyebe].
const WATER := Color("3f86c0")
const ICE := Color("b9e6f7")
const SNOW := Color("eef4fa")
const LAVA := Color("e8621f")
const DARK := Color("1f1a22")
const MARSH := Color("35503a")
const MUD := Color("5a4a32")
const SAND := Color("e3c378")
const FOREST := Color("24502f")
const NIGHT := Color("2b2a55")
const FERN := Color("3f8f4a")
const ROCK := Color("6b6461")
const CLOUD := Color("f4f7ff")
const POISON := Color("7ac943")
const AMBER := Color("d98e2b")
const GOLD := Color("f6d365")
const BLOOM := Color("d879c9")


static func of(title: String) -> Dictionary:
	var shapes := []
	var peaks := []
	match title:
		"Greenvale":  # lambak: ilog sa gitna ng mga burol
			_line(shapes, WATER, 0.09, [-1, -0.75, -0.55, -0.3, -0.1, -0.35, 0.4, 0.05, 1, 0.02])
			for c in [[-0.6, -0.78], [0.3, -0.7], [-0.1, 0.78], [0.55, 0.82]]:
				_blob(shapes, FERN, c, 0.22, 0.13)
		"Sunscar":  # mahabang bitak na pahilis
			_line(shapes, MUD, 0.16, [-0.95, 0.85, -0.5, 0.3, -0.15, 0.4, 0.2, -0.2, 0.5, -0.15, 0.95, -0.9])
			_line(shapes, DARK, 0.05, [-0.95, 0.85, -0.5, 0.3, -0.15, 0.4, 0.2, -0.2, 0.5, -0.15, 0.95, -0.9])
		"Frostholm":  # pulo na napapaligiran ng yelo
			_ring(shapes, ICE, [0, 0], 0.55, 0.16)
			for c in [[-0.8, -0.8], [0.8, 0.8]]:
				_blob(shapes, SNOW, c, 0.18, 0.15)
		"Mirefen":  # maraming maliliit na latian
			for c in [[-0.6, -0.2], [-0.45, -0.75], [-0.15, 0.7], [-0.7, 0.75], [0.4, -0.65], [0.55, 0.1], [0.2, 0.45], [0.8, 0.75], [-0.85, 0.05], [0.15, -0.42]]:
				_blob(shapes, MARSH, c, 0.14, 0.1)
				_blob(shapes, WATER, c, 0.06, 0.04)
		"Emberfall":  # agos ng lava mula hilaga
			for x in [-0.6, 0.05, 0.55]:
				_line(shapes, LAVA, 0.07, [x, -1, x + 0.12, -0.6, x - 0.08, -0.3, x + 0.06, 0.0])
				_blob(shapes, LAVA, [x + 0.06, 0.0], 0.1, 0.08)
		"Duskwood":  # makapal na madilim na gubat
			for c in [[-0.65, -0.1], [-0.5, -0.75], [0.55, -0.1], [0.5, 0.8], [-0.2, 0.7], [0.3, -0.75]]:
				_blob(shapes, NIGHT, c, 0.24, 0.2)
		"Skyreach":  # matataas na tuktok sa ibabaw ng ulap
			for c in [[-0.6, -0.75], [0.6, -0.75], [-0.6, 0.75]]:
				_blob(shapes, CLOUD, c, 0.3, 0.14)
				_peaks(peaks, ROCK, [c], 2.2, true)
		"Oakheart":  # pusong kakahuyan sa gitna
			_poly(shapes, FOREST, [0, -0.45, 0.3, -0.75, 0.68, -0.6, 0.68, -0.15, 0, 0.75, -0.68, -0.15, -0.68, -0.6, -0.3, -0.75])
		"Dunemar":  # dagat ng buhangin: sunod-sunod na alon
			for y in [-0.75, -0.4, 0.4, 0.75]:
				_line(shapes, SAND, 0.07, [-0.95, y, -0.6, y - 0.12, -0.25, y, 0.1, y - 0.12, 0.45, y, 0.8, y - 0.12, 0.95, y - 0.04])
		"Whitepeak":  # isang malaking puting bundok
			_blob(shapes, SNOW, [0.45, -0.55], 0.45, 0.35)
			_peaks(peaks, ROCK, [[0.45, -0.6]], 4.0, true)
			_peaks(peaks, ROCK, [[0.25, -0.45], [0.7, -0.45]], 2.0, true)
		"Bogmoor":  # malalawak na lusak
			for c in [[-0.55, -0.15], [0.45, 0.2], [-0.25, 0.72]]:
				_blob(shapes, MUD, c, 0.38, 0.26)
				_blob(shapes, MARSH, c, 0.22, 0.14)
		"Ashcrag":  # hanay ng matutulis na bato at abo
			_line(shapes, ROCK, 0.2, [-0.9, -0.85, -0.3, -0.55, 0.3, -0.75, 0.9, -0.5])
			_peaks(peaks, DARK, [[-0.75, -0.78], [-0.45, -0.62], [-0.15, -0.6], [0.2, -0.72], [0.55, -0.64], [0.82, -0.54]], 1.6, false)
		"Moonshade":  # lawang hugis-buwan
			_ring(shapes, NIGHT, [-0.05, 0], 0.68, 0.24, PI * 0.45, PI * 1.55)
		"Cloudrest":  # mga kumpol ng ulap
			for c in [[-0.65, -0.65], [0.6, -0.6], [-0.55, 0.15], [0.55, 0.2], [0.0, 0.75], [0.05, -0.75]]:
				for o in [[-0.1, 0.02], [0.08, -0.05], [0.1, 0.06]]:
					_blob(shapes, CLOUD, [c[0] + o[0], c[1] + o[1]], 0.13, 0.09)
		"Fernhollow":  # hukay na napapalibutan ng pako
			_blob(shapes, FOREST, [0, 0], 0.55, 0.55)
			for i in 10:
				var at := Vector2.from_angle(TAU * i / 10) * 0.75
				_blob(shapes, FERN, [at.x, at.y], 0.12, 0.09)
		"Goldsand":  # gintong buhangin na may oasis
			_blob(shapes, GOLD, [0.35, -0.4], 0.55, 0.42)
			_blob(shapes, GOLD, [-0.55, 0.45], 0.36, 0.3)
			_blob(shapes, WATER, [0.35, -0.4], 0.16, 0.11)
		"Icevein":  # sumasangang mga ugat ng yelo
			_line(shapes, ICE, 0.08, [0, -1, -0.1, -0.5, 0.1, 0, -0.08, 0.5, 0.05, 1])
			for b in [[-0.1, -0.5, -0.45, -0.65, -0.9, -0.55], [0.1, 0, 0.45, -0.3, 0.9, -0.2], [-0.08, 0.5, -0.45, 0.65, -0.85, 0.9], [0.02, 0.6, 0.4, 0.75, 0.7, 0.95]]:
				_line(shapes, ICE, 0.04, b)
		"Blackmarsh":  # itim na tubig
			_poly(shapes, DARK, [-1, 0.2, -0.6, 0.1, -0.35, 0.45, 0.1, 0.55, 0.3, 1, -1, 1])
			_poly(shapes, DARK, [0.15, -1, 1, -1, 1, -0.2, 0.65, -0.3, 0.5, -0.65, 0.2, -0.7])
		"Cinderholm":  # pulo sa loob ng bilog ng lava
			_ring(shapes, DARK, [0, 0], 0.55, 0.2)
			_ring(shapes, LAVA, [0, 0], 0.55, 0.09)
			for c in [[-0.8, -0.75], [0.8, 0.75]]:
				_blob(shapes, LAVA, c, 0.13, 0.11)
		"Nightbloom":  # mga bulaklak na namumukadkad sa gabi
			for c in [[-0.55, -0.55], [0.55, 0.15], [-0.15, 0.68]]:
				_blob(shapes, NIGHT, c, 0.3, 0.3)
				for i in 6:
					var at := Vector2(c[0], c[1]) + Vector2.from_angle(TAU * i / 6) * 0.17
					_blob(shapes, BLOOM, [at.x, at.y], 0.075, 0.075)
				_blob(shapes, GOLD, c, 0.07, 0.07)
		"Starspire":  # bituin na may tore ng bato sa dulo
			var star := []
			for i in 10:
				var at := Vector2.from_angle(TAU * i / 10 - PI * 0.75) * (0.95 if i % 2 == 0 else 0.38)
				star.append_array([at.x, at.y])
			_poly(shapes, NIGHT, star)
			_peaks(peaks, GOLD, [[-0.62, -0.62]], 3.0, false)
		"Elderglen":  # dalawang gulod at sapa sa pagitan
			_line(shapes, FOREST, 0.2, [-0.95, -0.6, -0.3, -0.8, 0.35, -0.55, 0.95, -0.75])
			_line(shapes, FOREST, 0.2, [-0.95, 0.75, -0.3, 0.6, 0.35, 0.82, 0.95, 0.65])
			_line(shapes, WATER, 0.04, [-1, -0.2, -0.4, -0.1, 0.3, -0.3, 1, -0.15])
			_peaks(peaks, ROCK, [[-0.6, -0.72], [0.6, -0.66], [-0.6, 0.7], [0.62, 0.73]], 1.5, false)
		"Mirage Reach":  # pahabang kumikislap na tubig sa buhangin
			_blob(shapes, SAND, [0, 0], 0.95, 0.85)
			for r in [[-0.7, -0.65, 0.3], [0.15, -0.35, 0.35], [-0.45, 0.1, 0.25], [0.3, 0.38, 0.3], [-0.3, 0.75, 0.4]]:
				_blob(shapes, WATER.lightened(0.3), [r[0], r[1]], r[2], 0.04)
		"Snowmere":  # bilog na nagyelong lawa
			_blob(shapes, SNOW, [-0.4, -0.35], 0.52, 0.52)
			_blob(shapes, ICE, [-0.4, -0.35], 0.4, 0.4)
		"Rotwater":  # mabagal na bulok na ilog
			_line(shapes, MARSH, 0.18, [-1, -0.45, -0.5, -0.2, -0.55, 0.3, 0.0, 0.5, 0.45, 0.2, 0.55, 0.65, 1, 0.8])
			for c in [[-0.5, -0.2], [0.0, 0.5], [0.55, 0.65]]:
				_blob(shapes, POISON.darkened(0.4), c, 0.15, 0.11)
		"Magmaris":  # dagat ng lava sa silangan
			_poly(shapes, LAVA, [0.55, -1, 1, -1, 1, 1, 0.3, 1, 0.55, 0.65, 0.42, 0.25, 0.7, -0.05, 0.45, -0.5])
			for c in [[0.75, -0.7], [0.85, 0.15], [0.65, 0.85]]:
				_blob(shapes, DARK, c, 0.09, 0.07)
		"Gloomroot":  # higanteng mga ugat mula gitna
			for r in [[0, 0, -0.3, -0.35, -0.85, -0.85], [0, 0, 0.4, -0.25, 0.9, -0.8], [0, 0, -0.45, 0.25, -0.9, 0.85], [0, 0, 0.3, 0.45, 0.85, 0.9], [-0.3, -0.35, -0.85, -0.2], [0.3, 0.45, 0.0, 0.92]]:
				_line(shapes, DARK, 0.07, r)
		"Halocrest":  # bilog na sinag na may taluktok
			_ring(shapes, GOLD, [0, 0], 0.72, 0.09)
			_peaks(peaks, ROCK, [[-0.51, -0.51], [0.51, -0.51], [-0.51, 0.51]], 1.8, true)
		"Willowmere":  # lawa na may mga kakahuyan sa paligid
			_blob(shapes, WATER, [-0.3, 0.1], 0.5, 0.34)
			for c in [[-0.85, -0.15], [-0.6, 0.55], [0.0, 0.55], [0.2, -0.2], [-0.45, -0.35]]:
				_blob(shapes, FERN, c, 0.12, 0.12)
		"Amberwaste":  # tigang na lupa na may mga hukay
			for c in [[-0.55, -0.5, 0.28], [0.45, -0.35, 0.2], [0.55, 0.6, 0.3], [-0.35, 0.6, 0.18], [-0.75, 0.05, 0.14]]:
				_blob(shapes, AMBER, [c[0], c[1]], c[2], c[2] * 0.85)
				_blob(shapes, MUD, [c[0], c[1]], c[2] * 0.55, c[2] * 0.45)
		"Glacierfang":  # dalawang pangil ng yelo mula hilaga
			_poly(shapes, ICE, [-0.85, -1, -0.3, -1, -0.45, 0.35])
			_poly(shapes, ICE, [0.3, -1, 0.85, -1, 0.45, 0.35])
			_peaks(peaks, ICE.darkened(0.25), [[-0.55, -0.85], [0.58, -0.85]], 2.4, true)
		"Venomfen":  # magkakadugtong na lason
			_line(shapes, POISON, 0.05, [-0.7, -0.65, 0.1, -0.4, 0.65, 0.05, 0.1, 0.6, -0.6, 0.45, -0.7, -0.65])
			for c in [[-0.7, -0.65], [0.1, -0.4], [0.65, 0.05], [0.1, 0.6], [-0.6, 0.45]]:
				_blob(shapes, MARSH, c, 0.2, 0.16)
				_blob(shapes, POISON, c, 0.12, 0.09)
		"Dragonmaw":  # bunganga: dalawang hanay ng ngipin at lalamunang lava
			_poly(shapes, DARK, [-0.95, -0.05, -0.3, -0.6, 0.95, -0.7, 0.4, 0.05, 0.95, 0.75, -0.3, 0.6])
			_blob(shapes, LAVA, [-0.45, 0.0], 0.2, 0.14)
			_peaks(peaks, SNOW.darkened(0.15), [[-0.55, -0.35], [-0.25, -0.57], [0.1, -0.6], [0.45, -0.64], [-0.55, 0.35], [-0.25, 0.55], [0.1, 0.62], [0.45, 0.68]], 1.3, false)
	return {"shapes": shapes, "peaks": peaks}


static func _points(flat: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		points.append(Vector2(flat[i], flat[i + 1]))
	return points


static func _poly(shapes: Array, color: Color, flat: Array) -> void:
	shapes.append({"points": _points(flat), "color": color})


static func _blob(shapes: Array, color: Color, at: Array, rx: float, ry: float) -> void:
	var points := PackedVector2Array()
	for i in 24:
		var angle := TAU * i / 24
		var wobble := 1.0 + 0.1 * sin(angle * 3 + at[0] * 7)  # hindi perpektong bilog
		points.append(Vector2(at[0], at[1]) + Vector2(cos(angle) * rx, sin(angle) * ry) * wobble)
	shapes.append({"points": points, "color": color})


static func _strip(shapes: Array, color: Color, width: float, line: PackedVector2Array) -> void:
	for part in Geometry2D.offset_polyline(line, width / 2, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		if not Geometry2D.is_polygon_clockwise(part):  # laktawan ang butas
			shapes.append({"points": part, "color": color})


static func _line(shapes: Array, color: Color, width: float, flat: Array) -> void:
	var line := _points(flat)
	# Saradong linya: hatiin sa dalawa para hindi mapuno ang loob.
	if line[0].is_equal_approx(line[-1]):
		var half := line.size() / 2
		_strip(shapes, color, width, line.slice(0, half + 1))
		_strip(shapes, color, width, line.slice(half))
	else:
		_strip(shapes, color, width, line)


static func _ring(shapes: Array, color: Color, at: Array, radius: float, width: float, from := 0.0, to := TAU) -> void:
	var flat := []
	for i in 33:
		var point := Vector2(at[0], at[1]) + Vector2.from_angle(lerpf(from, to, i / 32.0)) * radius
		flat.append_array([point.x, point.y])
	if is_equal_approx(to - from, TAU):
		flat[-2] = flat[0]
		flat[-1] = flat[1]
	_line(shapes, color, width, flat)


static func _peaks(peaks: Array, color: Color, spots: Array, size: float, snow: bool) -> void:
	for spot in spots:
		peaks.append([Vector2(spot[0], spot[1]), size, color, snow])

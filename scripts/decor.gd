# FILE: decor.gd
# PURPOSE: Palamuti ng lupa sa 33 kontinente: puno, halaman, bato, damo, campsite, at tile ng lupa.
# DEPENDS: battle.gd, world_data.gd, mine_data.gd, graveyard.gd, models.gd
# VERSION: v1 | 2027-01-01 | bago
extends RefCounted

const Models := preload("res://scripts/models.gd")
const MineData := preload("res://scripts/mine_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")

# ===== Pang-balance: dami bawat piraso (40 x 40 metro) =====
const TREES := 14
const BUSHES := 18
const ROCKS := 10
const TUFTS := 90
const EXTRAS := 6
# Sariling GLB na puno (Earth na tema). Mabigat ang mga ito, kaya tig-isa lang bawat piraso.
const REAL_TREES := ["tree", "tree (1)", "tree (2)", "tree (4)", "tree (5)"]
const TREE_PATH := "res://assets/trees/%s.glb"
const TREE_LITE := "res://assets/trees_lite/%s.glb"  # pinagaang kopya ng puno mo (iwas lag)
const TREE_HEIGHT := 13.0  # metro (bago ang random na laki): mas mataas sa hero
const TREE_SCALE := 4.2  # laki ng basic shape na puno
const ROCK_BIG := 3.5  # may mga batong mas malaki; ang iba ay dati pa rin
const ROCK_BIG_CHANCE := 0.4
const TREE_FAR := 70.0  # metro: hindi na iginuguhit lampas dito
# Sariling palamuti: assets/decor/<tema>_<uri>.glb (hal. snow_tree_1, volcano_rock).
const WIDE_MAX := 2.0  # malapad na model: hanggang ganitong beses lang ng taas ang lapad
const DECOR_PATH := "res://assets/decor/%s.glb"
const THEME_NAMES := ["earth", "desert", "snow", "swamp", "volcano", "night_forest", "sky"]
const DECOR_HEIGHT := {"tree_1": 13.0, "tree_2": 13.0, "bush": 0.9, "rock": 1.1, "extra_1": 1.5, "extra_2": 1.5, "camp": 1.8}
const DECOR_COUNT := {"tree_1": 3, "tree_2": 3, "bush": 4, "rock": 3, "extra_1": 2, "extra_2": 2}  # mabigat kaya kaunti
# Damo para sa berdeng lupa (Earth na tema), galing sa Emerald Grassland na model.
const GRASS_GROUND := "res://assets/decor/grass_ground.jpg"
const GRASS_PATCH := "res://assets/decor/earth_grass.glb"
const GRASS_TILE := 10.0  # metro bawat ulit ng texture
const GRASS := 7  # 3D na patse bawat piraso; bawasan kapag nag-lag
const GRASS_FAR := 32.0  # metro: hindi na iginuguhit ang patse lampas dito
# Gubat sa Continent 1 (x, z, lapad, haba sa metro) at dagdag na puno bawat piraso.
const FOREST := Rect2(-440, 80, 320, 320)
const FOREST_TREES := 14
const LENS_HIDDEN := 2  # kapareho ng lens.gd HIDDEN_LAYER
const CAMP_CHANCE := 0.12  # tsansa ng campsite sa bawat piraso
const ROAD_CLEAR := 4.0  # walang palamuti sa daan
const TUFT_FAR := 35.0  # metro: hanggang dito lang ang maliliit na damo
const SHAPE_FAR := 90.0
# Kasunod ng WorldData.THEMES: Earth, Desert, Snow, Swamp, Volcano, Night Forest, Sky.
const STYLES := [
	{"trees": ["round", "pine"], "extras": ["log", "shrooms"], "leaf": "2f7a3b", "bush": "4f9a43", "rock": "9a9a92", "tuft": "74ac4e", "accent": "ff6fae"},
	{"trees": ["cactus", "palm"], "extras": ["bones", "ruin"], "leaf": "4f8a4a", "bush": "a08a48", "rock": "b8895a", "tuft": "b59a4e", "accent": "ff8a3a"},
	{"trees": ["snowpine", "snowpine"], "extras": ["snowman", "crystal"], "leaf": "5f8f86", "bush": "c4d8e4", "rock": "93a6b8", "tuft": "b9d0dc", "accent": "8fe0ff"},
	{"trees": ["dead", "shroomtree"], "extras": ["log", "reeds"], "leaf": "55703a", "bush": "41582c", "rock": "6a6e58", "tuft": "7a8a3c", "accent": "b07ae0"},
	{"trees": ["dead", "crystal"], "extras": ["bones", "lava"], "leaf": "6b4038", "bush": "5a342c", "rock": "5c4e4e", "tuft": "8a4a30", "accent": "ff6a1f"},
	{"trees": ["pine", "shroomtree"], "extras": ["shrooms", "ruin"], "leaf": "5a4696", "bush": "386a66", "rock": "5f6488", "tuft": "4f8a80", "accent": "6ff0e0"},
	{"trees": ["cloud", "crystal"], "extras": ["ruin", "shrooms"], "leaf": "ffffff", "bush": "ffe9a8", "rock": "d8d2f0", "tuft": "cdbcf0", "accent": "ffd76a"},
]
# Bawat ulit ng tema (kada 7 kontinente) ay may konting ibang kulay.
const HUES := [0.0, 0.05, -0.05, 0.1, -0.1]

var battle: Node
var style: Dictionary
var meshes := {}  # pangalan -> ArrayMesh, iisa para sa lahat ng kopya
var material := StandardMaterial3D.new()
var sites: Array = []
var models := {}  # path ng GLB -> [[mesh, transform], ...]


func _init(owner: Node) -> void:
	battle = owner
	style = STYLES[battle.continent % STYLES.size()]
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	sites = MineData.sites(battle.half, battle.castle, battle.grave, battle.continent, battle.world)


# Tile ng lupa: mapusyaw at madilim na patse. Naka-world triplanar kaya hindi sumasama sa hero.
static func tile(ground: MeshInstance3D, continent: int) -> void:
	var paint: StandardMaterial3D = ground.mesh.material
	if continent % STYLES.size() == 0 and ResourceLoader.exists(GRASS_GROUND):
		paint.albedo_color = Color.WHITE  # nasa texture na ang berde
		paint.albedo_texture = load(GRASS_GROUND)
		paint.uv1_triplanar = true
		paint.uv1_world_triplanar = true
		paint.uv1_scale = Vector3.ONE / GRASS_TILE
		return
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.045
	var shades := noise.get_seamless_image(128, 128)
	var image := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for x in 128:
		for y in 128:
			var light := snappedf(0.82 + 0.18 * shades.get_pixel(x, y).r, 0.045)
			image.set_pixel(x, y, Color(light, light, light))
	image.generate_mipmaps()
	paint.albedo_texture = ImageTexture.create_from_image(image)
	paint.uv1_triplanar = true
	paint.uv1_world_triplanar = true
	paint.uv1_scale = Vector3.ONE / 24.0  # isang ulit kada 24 metro


# Pwesto ng dagdag na puno ng gubat sa isang piraso; ito rin ang ginuguhit sa tactical map.
static func forest_spots(key: Vector2i, size: float) -> Array:
	var spots: Array = []
	if not FOREST.has_point((Vector2(key) + Vector2(0.5, 0.5)) * size):
		return spots
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["forest", key])
	for i in FOREST_TREES:
		spots.append(Vector3((key.x + rng.randf()) * size, 0, (key.y + rng.randf()) * size))
	return spots


func fill(chunk: Node3D, key: Vector2i, size: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([battle.continent, key])  # pareho tuwing babalikan
	var light: bool = battle.quality == 0
	var camps: Array = []
	if rng.randf() < CAMP_CHANCE:
		var camp := Vector3((key.x + rng.randf_range(0.2, 0.8)) * size, 0, (key.y + rng.randf_range(0.2, 0.8)) * size)
		if _free(camp, 4.0):
			camps.append(camp)
			var stand := [Transform3D(Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)), camp)]
			var tent := _custom("camp", light)
			if tent.is_empty():
				_place(chunk, "camp", stand, true)
			else:
				_place_model(chunk, tent, DECOR_HEIGHT.camp, stand)
	var plan := [["bush", BUSHES, 1.0, false],
		["rock", ROCKS, 1.0, false], ["tuft", TUFTS / (2 if light else 1), 0.0, false],
		[style.extras[(battle.continent / 7) % 2], EXTRAS, 1.5, false]]
	# Earth: sariling puno mo; sa ibang tema at sa Low quality, basic shapes.
	var real: Array = []
	if battle.continent % STYLES.size() == 0 and not light:
		real = REAL_TREES.filter(func(file): return ResourceLoader.exists(TREE_PATH % file))
	if real.is_empty():
		plan.append([style.trees[0], TREES / 2, 3.5, true])
		plan.append([style.trees[1], TREES / 2, 3.5, true])
	else:
		for file: String in real:
			plan.append(["glb:" + file, 1, 4.0, true])
	# Kapag may sariling GLB sa assets/decor, ito ang papalit sa basic shape.
	var slots := {"bush": "bush", "rock": "rock"}
	slots[style.extras[(battle.continent / 7) % 2]] = "extra_%d" % ((battle.continent / 7) % 2 + 1)
	var mine: Array = []
	for slot: String in ["tree_1", "tree_2"]:
		var path := _custom(slot, light)
		if not path.is_empty():
			mine.append([slot, path])
	if battle.continent == 0 and battle.world == 0:
		var woods := forest_spots(key, size)
		for i in woods.size():
			if real.is_empty():
				plan.append([style.trees[i % 2], 1, 2.0, not light and i < 4, woods[i]])
			else:
				plan.append(["glb:" + real[i % real.size()], 1, 2.0, i < 4, woods[i]])
	if not mine.is_empty():  # sariling puno ang mananaig sa lahat ng ibang puno
		plan = plan.filter(func(entry): return not (entry[0] in style.trees or entry[0].begins_with("glb:")))
	for entry: Array in plan:
		var slot: String = slots.get(entry[0], "")
		var path := _custom(slot, light) if not slot.is_empty() else ""
		if not path.is_empty():
			mine.append([slot, path])
	plan = plan.filter(func(entry): return _custom(slots.get(entry[0], ""), light).is_empty())
	for item: Array in mine:
		plan.append(["mine:" + item[0], DECOR_COUNT[item[0]], 3.5 if item[0].begins_with("tree") else 1.5, true])
	if battle.continent % STYLES.size() == 0 and not light and ResourceLoader.exists(GRASS_PATCH):
		plan.append(["grass", GRASS, 1.0, false])
	for entry: Array in plan:
		var spots: Array = []
		var count: int = entry[1]
		for i in count:
			var spot: Vector3 = entry[4] if entry.size() > 4 else Vector3((key.x + rng.randf()) * size, 0, (key.y + rng.randf()) * size)
			var turn := rng.randf() * TAU
			var grow := rng.randf_range(0.75, 1.25)
			if not _free(spot, entry[2]) or camps.any(func(camp): return camp.distance_to(spot) < 4.0):
				continue
			var kind_name: String = entry[0]
			if kind_name in style.trees:
				grow *= TREE_SCALE
			elif kind_name in ["rock", "mine:rock"] and i < count * ROCK_BIG_CHANCE:
				grow *= ROCK_BIG
			spots.append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * grow), spot))
			_block(key, kind_name, spot, grow)
		var kind: String = entry[0]
		if kind == "grass":
			_place_model(chunk, GRASS_PATCH, 0.7, spots, GRASS_FAR, false)
		elif kind.begins_with("glb:"):
			var file := kind.trim_prefix("glb:")
			var path: String = TREE_LITE % file
			_place_model(chunk, path if ResourceLoader.exists(path) else TREE_PATH % file, TREE_HEIGHT, spots)
		elif kind.begins_with("mine:"):
			var slot := kind.trim_prefix("mine:")
			_place_model(chunk, _custom(slot, light), DECOR_HEIGHT[slot], spots)
		else:
			_place(chunk, kind, spots, entry[3] and not light)


# Itinatala ang puno, bato, atbp. para sa banggaan at sa lens.
func _block(key: Vector2i, kind: String, at: Vector3, grow: float) -> void:
	var obstacles: RefCounted = battle.obstacles
	if kind.begins_with("glb:") or kind.begins_with("mine:tree"):
		var tall := TREE_HEIGHT * grow
		obstacles.add(key, at, 0.05 * tall, 0.3 * tall, tall)
	elif kind in style.trees:  # "grow" ay kasama na ang TREE_SCALE
		obstacles.add(key, at, 0.2 * grow, 0.8 * grow, 2.7 * grow)
	elif kind == "rock":
		obstacles.add(key, at, 0.55 * grow, 0.6 * grow, 0.6 * grow)
	elif kind == "mine:rock":
		obstacles.add(key, at, 0.75 * grow, 0.8 * grow, DECOR_HEIGHT.rock * grow)
	elif kind in ["log", "ruin", "snowman", "crystal"] or kind.begins_with("mine:extra"):
		obstacles.add(key, at, 0.6 * grow, 0.7 * grow, 1.4 * grow)


# Path ng sariling GLB ng temang ito; "" kung wala o Low quality.
func _custom(slot: String, light: bool) -> String:
	if light or slot.is_empty():
		return ""
	var path: String = DECOR_PATH % (THEME_NAMES[battle.continent % STYLES.size()] + "_" + slot)
	return path if ResourceLoader.exists(path) else ""


# Loob ng mapa, at wala sa daan, kastilyo, graveyard, o job site.
func _free(at: Vector3, room: float) -> bool:
	if absf(at.x) > battle.half.x or absf(at.z) > battle.half.y:
		return false
	# Malinis lang ang gilid ng daang mayroon talaga.
	if absf(at.z) < ROAD_CLEAR and (absf(at.x) < ROAD_CLEAR or battle.road_open("W" if at.x < 0 else "E")):
		return false
	if absf(at.x) < ROAD_CLEAR and battle.road_open("N" if at.z < 0 else "S"):
		return false
	if battle.castle.has_area() and battle.castle.grow(3.0 + room).has_point(Vector2(at.x, at.z)):
		return false
	if battle.grave != Vector3.INF and at.distance_to(battle.grave) < Graveyard.CLEAR + room:
		return false
	return not sites.any(func(site): return at.distance_to(site.at) < site.radius + room)


func _place(chunk: Node3D, kind: String, spots: Array, shadow: bool) -> void:
	if spots.is_empty():
		return
	if not meshes.has(kind):
		meshes[kind] = _mesh(kind)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = meshes[kind]
	multi.instance_count = spots.size()
	for n in spots.size():
		multi.set_instance_transform(n, spots[n])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = TUFT_FAR if kind == "tuft" else SHAPE_FAR
	node.layers = LENS_HIDDEN  # hindi kita sa loob ng lens
	chunk.add_child(node)


# Bawat mesh ng GLB ay sariling MultiMesh, para manatili ang materyales at LOD.
func _place_model(chunk: Node3D, path: String, height: float, spots: Array, far := TREE_FAR, shadow := true) -> void:
	if spots.is_empty():
		return
	if not models.has(path):
		models[path] = _load_model(path, height)
	for part: Array in models[path]:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = part[0]
		multi.instance_count = spots.size()
		for n in spots.size():
			multi.set_instance_transform(n, (spots[n] as Transform3D) * (part[1] as Transform3D))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.visibility_range_end = far
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers = LENS_HIDDEN  # hindi kita sa loob ng lens
		chunk.add_child(node)


# Mga mesh ng GLB, pinaliit sa taas na "height" at nakatayo sa y = 0.
func _load_model(path: String, height: float) -> Array:
	var body: Node3D = (load(path) as PackedScene).instantiate()
	var parts: Array = []
	var box := AABB()
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var xform := node.transform
		var parent := node.get_parent()
		while parent != body:
			xform = (parent as Node3D).transform * xform
			parent = parent.get_parent()
		xform = body.transform * xform
		var bounds := xform * node.mesh.get_aabb()
		box = bounds if parts.is_empty() else box.merge(bounds)
		parts.append([node.mesh, xform])
	body.free()
	var size := height / maxf(maxf(box.size.y, maxf(box.size.x, box.size.z) / WIDE_MAX), 0.001)
	var middle := box.get_center()
	var fit := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(-middle.x, -box.position.y, -middle.z) * size)
	for part: Array in parts:
		part[1] = fit * (part[1] as Transform3D)
	return parts


func _color(name: String) -> Color:
	var tint := Color(style[name])
	tint.h = fposmod(tint.h + HUES[(battle.continent / 7) % HUES.size()], 1.0)
	return tint


func _ball(radius: float, height := 0.0) -> SphereMesh:
	var mesh := Models.ball(radius, height)
	mesh.radial_segments = 7
	mesh.rings = 3
	return mesh


func _tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := Models.tube(top, bottom, height)
	mesh.radial_segments = 6
	return mesh


# Bawat piraso: [mesh, kulay, puwesto, ikot sa degrees]. Nasa y = 0 ang paa.
func _parts(kind: String) -> Array:
	var wood := Color("7a4a21")
	var leaf := _color("leaf")
	var rock := _color("rock")
	var accent := _color("accent")
	match kind:
		"pine", "snowpine":
			var snow := kind == "snowpine"
			return [[_tube(0.14, 0.2, 0.8), wood, Vector3(0, 0.4, 0)],
				[_tube(0.0, 0.95, 1.2), leaf, Vector3(0, 1.25, 0)],
				[_tube(0.0, 0.72, 1.0), leaf.lightened(0.12), Vector3(0, 1.9, 0)],
				[_tube(0.0, 0.45, 0.7), Color.WHITE if snow else leaf.lightened(0.22), Vector3(0, 2.45, 0)]]
		"round":
			return [[_tube(0.14, 0.22, 1.2), wood, Vector3(0, 0.6, 0)],
				[_ball(0.85), leaf, Vector3(0, 1.75, 0)],
				[_ball(0.55), leaf.lightened(0.14), Vector3(0.55, 1.5, 0.25)],
				[_ball(0.5), leaf.darkened(0.12), Vector3(-0.55, 1.55, -0.1)],
				[_ball(0.1), accent, Vector3(0.3, 2.0, 0.72)], [_ball(0.1), accent, Vector3(-0.45, 1.6, 0.4)]]
		"cactus":
			return [[_tube(0.2, 0.24, 1.9), leaf, Vector3(0, 0.95, 0)], [_ball(0.2), leaf, Vector3(0, 1.9, 0)],
				[_tube(0.11, 0.11, 0.5), leaf, Vector3(-0.35, 0.9, 0), Vector3(0, 0, 90)], [_tube(0.12, 0.12, 0.7), leaf, Vector3(-0.55, 1.2, 0)],
				[_tube(0.11, 0.11, 0.5), leaf, Vector3(0.35, 1.2, 0), Vector3(0, 0, 90)], [_tube(0.12, 0.12, 0.55), leaf, Vector3(0.55, 1.45, 0)],
				[_ball(0.1), accent, Vector3(0, 2.12, 0)]]
		"palm":
			var out: Array = [[_tube(0.11, 0.2, 2.4), wood.lightened(0.15), Vector3(0, 1.2, 0), Vector3(0, 0, -6)]]
			for n in 5:
				var way := Vector3(cos(n * TAU / 5), 0, sin(n * TAU / 5))
				out.append([_ball(0.6, 0.18), leaf.lightened(0.05 * n), Vector3(0.12, 2.4, 0) + way * 0.55, Vector3(way.z * 20, 0, -way.x * 20)])
			out.append([_ball(0.14), wood.darkened(0.2), Vector3(0.25, 2.25, 0.15)])
			return out
		"dead":
			var bark := leaf.darkened(0.25)
			return [[_tube(0.09, 0.24, 2.0), bark, Vector3(0, 1.0, 0)],
				[_tube(0.03, 0.09, 1.0), bark, Vector3(0.35, 1.6, 0), Vector3(0, 0, -50)],
				[_tube(0.03, 0.08, 0.8), bark, Vector3(-0.3, 1.3, 0), Vector3(0, 0, 55)],
				[_tube(0.02, 0.06, 0.6), bark, Vector3(0, 2.15, 0.15), Vector3(35, 0, 0)]]
		"shroomtree":
			return [[_tube(0.16, 0.26, 1.4), Color("e8dfc8"), Vector3(0, 0.7, 0)],
				[_ball(0.95, 0.9), accent, Vector3(0, 1.55, 0)],
				[_ball(0.14), Color.WHITE, Vector3(0.35, 1.93, 0.25)], [_ball(0.12), Color.WHITE, Vector3(-0.4, 1.88, 0.1)],
				[_ball(0.35, 0.35), accent.darkened(0.15), Vector3(0.6, 0.5, 0.3)], [_tube(0.07, 0.1, 0.45), Color("e8dfc8"), Vector3(0.6, 0.22, 0.3)]]
		"crystal":
			return [[_tube(0.0, 0.35, 1.9), accent, Vector3(0, 0.85, 0), Vector3(0, 0, -5)],
				[_tube(0.0, 0.25, 1.2), accent.lightened(0.3), Vector3(0.4, 0.5, 0.1), Vector3(0, 0, -28)],
				[_tube(0.0, 0.22, 1.0), accent.darkened(0.15), Vector3(-0.38, 0.45, -0.1), Vector3(0, 0, 30)],
				[_ball(0.55, 0.35), rock, Vector3(0, 0.08, 0)]]
		"cloud":
			return [[_tube(0.1, 0.16, 1.1), Color("c9b6e8"), Vector3(0, 0.55, 0)],
				[_ball(0.75), leaf, Vector3(0, 1.6, 0)], [_ball(0.55), leaf, Vector3(0.65, 1.45, 0)], [_ball(0.5), leaf, Vector3(-0.65, 1.45, 0)]]
		"bush":
			var bush := _color("bush")
			return [[_ball(0.42, 0.62), bush, Vector3(0, 0.25, 0)], [_ball(0.3, 0.45), bush.lightened(0.14), Vector3(0.38, 0.18, 0.1)],
				[_ball(0.28, 0.4), bush.darkened(0.12), Vector3(-0.36, 0.16, -0.05)], [_ball(0.07), accent, Vector3(0.12, 0.52, 0.2)], [_ball(0.07), accent, Vector3(-0.18, 0.42, 0.28)]]
		"rock":
			return [[_ball(0.48, 0.6), rock, Vector3(0, 0.18, 0), Vector3(8, 0, 12)], [_ball(0.28, 0.36), rock.lightened(0.15), Vector3(0.45, 0.1, 0.2)],
				[_ball(0.18, 0.22), rock.darkened(0.12), Vector3(-0.45, 0.06, 0.25)]]
		"tuft":
			var tuft := _color("tuft")
			return [[_tube(0.0, 0.06, 0.32), tuft, Vector3(0, 0.15, 0)], [_tube(0.0, 0.05, 0.26), tuft.lightened(0.15), Vector3(0.11, 0.12, 0.03), Vector3(0, 0, -22)],
				[_tube(0.0, 0.05, 0.24), tuft.darkened(0.1), Vector3(-0.11, 0.11, -0.02), Vector3(0, 0, 24)]]
		"log":
			return [[_tube(0.24, 0.24, 1.6), wood, Vector3(0, 0.24, 0), Vector3(0, 0, 90)], [_tube(0.19, 0.19, 1.62), Color("c99a5c"), Vector3(0, 0.24, 0), Vector3(0, 0, 90)],
				[_tube(0.26, 0.32, 0.45), wood, Vector3(0.4, 0.22, 0.9)], [_tube(0.22, 0.22, 0.02), Color("d9b074"), Vector3(0.4, 0.46, 0.9)]]
		"shrooms":
			var out: Array = []
			for spot in [[Vector3(0, 0, 0), 1.0], [Vector3(0.4, 0, 0.2), 0.65], [Vector3(-0.3, 0, 0.3), 0.5]]:
				var s: float = spot[1]
				out.append([_tube(0.07 * s, 0.1 * s, 0.4 * s), Color("efe6d2"), spot[0] + Vector3(0, 0.2 * s, 0)])
				out.append([_ball(0.25 * s, 0.3 * s), accent, spot[0] + Vector3(0, 0.45 * s, 0)])
			return out
		"bones":
			var bone := Color("e9e2cf")
			return [[_ball(0.28, 0.48), bone, Vector3(0, 0.2, 0)], [_ball(0.07), Color("2b1d1a"), Vector3(-0.1, 0.24, 0.24)], [_ball(0.07), Color("2b1d1a"), Vector3(0.1, 0.24, 0.24)],
				[_tube(0.06, 0.06, 0.8), bone, Vector3(0.65, 0.07, 0.1), Vector3(0, 30, 90)], [_tube(0.06, 0.06, 0.7), bone, Vector3(-0.6, 0.07, 0.2), Vector3(0, -40, 90)]]
		"ruin":
			var stone := rock.lightened(0.25)
			return [[_tube(0.24, 0.28, 1.5), stone, Vector3(-0.5, 0.75, 0)], [Models.box(Vector3(0.7, 0.18, 0.7)), stone, Vector3(-0.5, 1.55, 0)],
				[_tube(0.24, 0.28, 0.7), stone, Vector3(0.55, 0.35, 0.1)], [Models.box(Vector3(0.5, 0.35, 0.4)), stone.darkened(0.1), Vector3(0.2, 0.18, 0.7), Vector3(0, 25, 8)]]
		"snowman":
			return [[_ball(0.42), Color.WHITE, Vector3(0, 0.38, 0)], [_ball(0.29), Color.WHITE, Vector3(0, 0.95, 0)],
				[_tube(0.0, 0.06, 0.25), Color("ff8a2a"), Vector3(0, 0.95, 0.38), Vector3(90, 0, 0)], [_ball(0.04), Color("2b1d1a"), Vector3(-0.1, 1.04, 0.26)],
				[_ball(0.04), Color("2b1d1a"), Vector3(0.1, 1.04, 0.26)], [_tube(0.17, 0.17, 0.28), Color("3b3f5a"), Vector3(0, 1.3, 0)]]
		"reeds":
			var out: Array = [[_tube(0.9, 0.9, 0.04), Color("3f6a5a"), Vector3(0, 0.03, 0)]]
			for n in 7:
				var at := Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * (0.25 + 0.08 * n)
				out.append([_tube(0.02, 0.03, 0.9), _color("tuft"), at + Vector3(0, 0.45, 0)])
				out.append([_tube(0.05, 0.05, 0.2), wood, at + Vector3(0, 0.9, 0)])
			return out
		"lava":
			return [[_tube(0.85, 0.95, 0.05), accent.darkened(0.25), Vector3(0, 0.03, 0)], [_tube(0.55, 0.55, 0.06), accent.lightened(0.2), Vector3(0.1, 0.05, 0.05)],
				[_ball(0.25, 0.3), rock.darkened(0.2), Vector3(0.9, 0.1, 0.2)], [_ball(0.2, 0.24), rock.darkened(0.2), Vector3(-0.85, 0.08, -0.3)]]
		_:  # camp: tent, apoy, upuang troso, at kahon
			var cloth := accent.darkened(0.1)
			var out: Array = [[_tube(0.0, 1.35, 1.5), cloth, Vector3(-1.3, 0.75, -0.8)], [_tube(0.0, 0.45, 0.9), Color("2b1d1a"), Vector3(-0.72, 0.45, -0.25)],
				[_tube(0.04, 0.04, 0.5), wood, Vector3(-1.3, 1.7, -0.8)],
				[_tube(0.0, 0.25, 0.6), Color("ff7a1f"), Vector3(0.6, 0.35, 0.3)], [_tube(0.0, 0.14, 0.4), Color("ffd84a"), Vector3(0.6, 0.35, 0.42)],
				[_tube(0.08, 0.08, 0.8), wood.darkened(0.2), Vector3(0.6, 0.08, 0.3), Vector3(0, 40, 90)], [_tube(0.08, 0.08, 0.8), wood.darkened(0.2), Vector3(0.6, 0.1, 0.3), Vector3(0, -40, 90)],
				[_tube(0.18, 0.18, 1.1), wood, Vector3(0.7, 0.18, 1.35), Vector3(0, 0, 90)], [_tube(0.18, 0.18, 0.9), wood, Vector3(1.75, 0.18, 0.2), Vector3(90, 0, 0)],
				[Models.box(Vector3(0.6, 0.5, 0.5)), Color("a06c36"), Vector3(1.4, 0.25, -0.9), Vector3(0, 20, 0)]]
			for n in 8:
				out.append([_ball(0.12, 0.16), rock, Vector3(0.6, 0.06, 0.3) + Vector3(cos(n * TAU / 8), 0, sin(n * TAU / 8)) * 0.45])
			return out


# Pinagsasama ang mga piraso sa iisang mesh na may kulay bawat tuldok: isang draw lang.
func _mesh(kind: String) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for part: Array in _parts(kind):
		var arrays: Array = (part[0] as PrimitiveMesh).get_mesh_arrays()
		var turn: Vector3 = part[3] if part.size() > 3 else Vector3.ZERO
		var basis := Basis.from_euler(turn * (PI / 180.0))
		var base := points.size()
		for point: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			points.append(basis * point + part[2])
			colors.append(part[1])
		for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
			normals.append(basis * normal)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			indices.append(base + index)
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = points
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	mesh.surface_set_material(0, material)
	return mesh

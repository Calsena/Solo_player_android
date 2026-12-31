# FILE: loot.gd
# PURPOSE: Drop ng napatay na mob: blue orbs (XP), chest (potions/materials), at bag ng pera (Gold).
#          Nasa lupa nang 2 segundo, tapos lilipad bilang particles papunta sa hero.
# DEPENDS: battle.gd, unit.gd (Models)
# VERSION: v4 | 2026-12-30 | materials ng boss
extends Node3D

const Models := preload("res://scripts/models.gd")

# Pang-balance: dito baguhin.
const WAIT := 2.0  # segundo sa lupa bago kunin
const FLY := 0.6  # segundo ng lipad ng particle
const SIZE := 1.5  # laki ng chest at bag sa lupa
const CHEST_CHANCE := 1.0  # 1.0 = bawat mob may chest; 0.25 = 25%
const ITEMS := [  # [pangalan, bigat ng tsansa, kulay]
	["HP Potion", 30, "ff5a5a"], ["SP Potion", 20, "5a8bff"],
	["Iron Ore", 0, "c9ced6"], ["Leather", 20, "c08a52"], ["Magic Crystal", 0, "c58bff"],
	# Bigat 0 (gem at ore) = sa boss lang galing (tingnan ang roll_materials). Pang-upgrade ng gear.
	["Mithril Ore", 0, "9fe8ff"], ["Adamantite Ore", 0, "6fd6a0"], ["Ruby", 0, "ff3a5a"],
	["Sapphire", 0, "3a6aff"], ["Emerald", 0, "2fd66a"], ["Upgrade Stone", 0, "ffd84a"],
	["Teleport Scroll", 10, "8fe0ff"],  # laging sa dulo: index ang nakatala sa drop
]
# Drop ng boss: [pangalan, bigat ng tsansa]
const BOSS_ITEMS := [
	["Iron Ore", 25], ["Magic Crystal", 15], ["Mithril Ore", 25], ["Adamantite Ore", 15], ["Ruby", 10], ["Sapphire", 10], ["Emerald", 10], ["Upgrade Stone", 30],
]

# Mga Meshy model. Kapag wala pa ang file, basic shapes muna.
const DIR := "res://assets/models/loot/"
const CHEST_YAW := 0.0  # degrees; palitan (90, 180, -90) kung hindi nakaharap sa camera
const CASH_YAW := 0.0
const ITEM_DIR := "res://assets/items/"  # image ng item (kapareho ng nasa bag)
const ITEM_WIDTH := 0.34  # laki ng image na lumalabas sa chest

var battle: Node
var xp := 0
var gold := 0
var items: Array = []  # index sa ITEMS
var claimed := false
var age := 0.0
var orbs: Array[MeshInstance3D] = []
var chest: Node3D
var lid: Node3D  # bisagra ng takip
var cash: Node3D
var sparks: Array = []  # [node, simula, delay, taas]


static func roll(boss: bool) -> Array:
	var found: Array = []
	if not boss and randf() >= CHEST_CHANCE:
		return found
	var total := 0
	for item in ITEMS:
		total += item[1]
	for n in (4 if boss else randi_range(1, 2)):
		var pick := randi_range(1, total)
		for i in ITEMS.size():
			pick -= ITEMS[i][1]
			if pick <= 0:
				found.append(i)
				break
	return found


static func roll_materials(count: int) -> Array:
	var total := 0
	for entry in BOSS_ITEMS:
		total += entry[1]
	var found: Array = []
	for n in count:
		var pick := randi_range(1, total)
		for entry in BOSS_ITEMS:
			pick -= entry[1]
			if pick <= 0:
				for i in ITEMS.size():
					if ITEMS[i][0] == entry[0]:
						found.append(i)
				break
	return found


func _ready() -> void:
	for i in 5:
		var orb := _glow(self, 0.14, Color("39a8ff"))
		orb.position = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 5) * 0.6
		orbs.append(orb)
	if gold > 0:
		cash = _cash()
		cash.position = Vector3(1.1, 0, 0.5)
		_drop(cash)
		_animate_cash()
	if items:
		_chest()
		chest.position = Vector3(-1.0, 0, 0.1)
		_drop(chest)


# Talbog paglabas.
func _drop(node: Node3D) -> void:
	node.scale = Vector3.ONE * 0.01
	node.create_tween().tween_property(node, "scale", Vector3.ONE * SIZE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _cash() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var body := Node3D.new()  # hiwalay para makatalon nang hindi nagagalaw ang barya
	body.name = "Body"
	root.add_child(body)
	if not _model(body, "cash_bag.glb", 0.65, CASH_YAW):
		var cloth := Color("b08a55")
		Models.part(body, Models.ball(0.3, 0.5), cloth, Vector3(0, 0.25, 0))
		Models.part(body, Models.tube(0.14, 0.09, 0.16), cloth, Vector3(0, 0.56, 0))
		Models.part(body, Models.tube(0.11, 0.11, 0.05), Color("7a2e22"), Vector3(0, 0.49, 0))
		Models.part(body, Models.tube(0.12, 0.12, 0.03), Color("ffd84a"), Vector3(0, 0.27, 0.3), Vector3(90, 0, 0))
	return root


# Talon, pisa, at alog ng bag habang nasa lupa, tapos tumatalsik ang mga barya.
func _animate_cash() -> void:
	var body: Node3D = cash.get_node("Body")
	var hop := body.create_tween().set_loops()
	hop.tween_interval(0.25)
	hop.tween_property(body, "scale", Vector3(1.2, 0.75, 1.2), 0.1)  # pisa bago tumalon
	hop.tween_property(body, "scale", Vector3(0.85, 1.2, 0.85), 0.1)
	hop.parallel().tween_property(body, "position:y", 0.3, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(body, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(body, "scale", Vector3(1.15, 0.85, 1.15), 0.08)
	hop.tween_property(body, "scale", Vector3.ONE, 0.1)
	for angle in [-12.0, 10.0, -6.0, 0.0]:
		hop.tween_property(body, "rotation_degrees:z", angle, 0.07)
	for n in 6:
		_toss(n)


# Isang barya: lalabas sa bunganga ng bag, iikot, at lalapag sa paligid.
func _toss(n: int) -> void:
	var coin := _glow(cash, 0.09, Color("ffd84a"))
	coin.scale = Vector3(1, 0.3, 1)  # pipi = barya
	coin.visible = false
	var from := Vector3(0, 0.6, 0)
	var to := Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6 + 0.3) * randf_range(0.4, 0.6) + Vector3(0, 0.03, 0)
	var tween := coin.create_tween()
	tween.tween_interval(0.5 + n * 0.12)
	tween.tween_callback(coin.show)
	tween.tween_method(func(t: float):
		coin.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.7, 0)
		coin.rotation.x = t * TAU * 2, 0.0, 1.0, 0.45)


# Katawan at hiwalay na takip para may opening animation.
func _chest() -> void:
	chest = Node3D.new()
	add_child(chest)
	var wood := Color("8a5a2b")
	var metal := Color("e0b341")
	var height := 0.4
	var depth := 0.55
	var body := _model(chest, "chest_base.glb", 0.85, CHEST_YAW)
	if body:
		var box := _bounds(body)
		height = box.end.y
		depth = box.size.z
	else:
		Models.part(chest, Models.box(Vector3(0.85, 0.4, 0.55)), wood, Vector3(0, 0.2, 0))
		for x in [-0.3, 0.3]:
			Models.part(chest, Models.box(Vector3(0.08, 0.42, 0.57)), metal, Vector3(x, 0.2, 0))
		Models.part(chest, Models.box(Vector3(0.74, 0.02, 0.44)), Color("2b1a0c"), Vector3(0, 0.42, 0))  # loob
		Models.part(chest, Models.box(Vector3(0.18, 0.18, 0.05)), Color("ffd84a"), Vector3(0, 0.25, 0.29))  # kandado
	lid = Node3D.new()
	lid.position = Vector3(0, height, -depth / 2)  # bisagra sa likod
	chest.add_child(lid)
	var top := _model(lid, "chest_lid.glb", 0.85, CHEST_YAW)
	if top:
		top.position.z += depth / 2
	else:
		Models.part(lid, Models.box(Vector3(0.85, 0.18, 0.55)), wood, Vector3(0, 0.09, depth / 2))
		for x in [-0.3, 0.3]:
			Models.part(lid, Models.box(Vector3(0.08, 0.2, 0.57)), metal, Vector3(x, 0.09, depth / 2))
		Models.part(lid, Models.box(Vector3(0.14, 0.14, 0.05)), metal, Vector3(0, 0.04, depth))
	# Auto open, tapos lalabas ang laman.
	var tween := lid.create_tween()
	tween.tween_interval(0.45)
	tween.tween_property(lid, "rotation:x", deg_to_rad(-110), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for n in items.size():
		var gem := _item_node(chest, items[n])
		gem.position = Vector3(0, 0.15, 0)
		var out := gem.create_tween()
		out.tween_interval(0.75 + n * 0.12)
		out.tween_property(gem, "position", Vector3((n - (items.size() - 1) / 2.0) * 0.36, height + 0.45, 0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Image ng item na laging nakaharap sa camera; orb kapag wala pang image.
func _item_node(parent: Node3D, index: int) -> Node3D:
	var path := ITEM_DIR + String(ITEMS[index][0]).to_snake_case() + ".png"
	if not ResourceLoader.exists(path):
		return _glow(parent, 0.1, Color(ITEMS[index][2]))
	var sprite := Sprite3D.new()
	sprite.texture = load(path)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = ITEM_WIDTH / maxf(sprite.texture.get_width(), sprite.texture.get_height())
	sprite.visible = false  # lalabas lang pagbukas ng takip
	parent.add_child(sprite)
	sprite.create_tween().tween_callback(sprite.show).set_delay(0.75)
	return sprite


# Nilalagay ang GLB na nakasentro, nakapatong sa lupa, at "width" metro ang lapad kahit ano ang laki galing Meshy.
func _model(parent: Node3D, file: String, width: float, yaw: float) -> Node3D:
	if not ResourceLoader.exists(DIR + file):
		return null
	var holder := Node3D.new()
	var model: Node3D = load(DIR + file).instantiate()
	var turn := Node3D.new()
	turn.rotation_degrees.y = yaw
	turn.add_child(model)
	holder.add_child(turn)
	var box := _bounds(holder)
	if box.size.x <= 0:
		holder.free()
		return null
	var size := width / box.size.x
	turn.scale = Vector3.ONE * size
	turn.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * size
	parent.add_child(holder)
	return holder


# Sukat ng lahat ng mesh sa loob ng node (sa space ng node).
func _bounds(node: Node3D, base := Transform3D.IDENTITY) -> AABB:
	var box := AABB()
	for child in node.get_children():
		if not child is Node3D:
			continue
		var at: Transform3D = base * child.transform
		var found := _bounds(child, at)
		if child is MeshInstance3D and child.mesh:
			var own: AABB = at * child.mesh.get_aabb()
			found = own.merge(found) if found.has_volume() else own
		if found.has_volume():
			box = box.merge(found) if box.has_volume() else found
	return box


func _glow(parent: Node3D, radius: float, color: Color) -> MeshInstance3D:
	var mesh := Models.ball(radius)
	mesh.radial_segments = 8
	mesh.rings = 4
	var node := Models.part(parent, mesh, color, Vector3.ZERO)
	var mat: StandardMaterial3D = mesh.material
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _process(delta: float) -> void:
	age += delta
	if age < WAIT:
		for i in orbs.size():
			orbs[i].position.y = 0.3 + sin(age * 5.0 + i) * 0.1
		return
	if orbs:
		_launch()
	var goal: Vector3 = battle.hero.position + Vector3(0, 1.0, 0) - position
	var done := true
	for spark in sparks:
		var t := clampf((age - WAIT - spark[2]) / FLY, 0.0, 1.0)
		var node: MeshInstance3D = spark[0]
		node.position = spark[1].lerp(goal, t * t) + Vector3(0, sin(t * PI) * spark[3], 0)
		node.visible = t < 1.0
		if t < 1.0:
			done = false
	if done:
		collect()
		queue_free()


# Ginagawang particles ang orbs, pera, at laman ng chest.
func _launch() -> void:
	for orb in orbs:
		_spray(orb.position, Color("39a8ff"), 3)
		orb.queue_free()
	orbs.clear()
	if cash:
		_spray(cash.position + Vector3(0, 0.4, 0), Color("ffd84a"), 10)
		cash.queue_free()
	if chest:
		for i in items:
			_spray(chest.position + Vector3(0, 1.2, 0), Color(ITEMS[i][2]), 6)
		chest.queue_free()


func _spray(from: Vector3, color: Color, count: int) -> void:
	var first := _glow(self, 0.06, color)
	for i in count:
		var node := first
		if i > 0:
			node = first.duplicate()  # iisang mesh at material lang
			add_child(node)
		var start := from + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2))
		node.position = start
		sparks.append([node, start, randf() * 0.3, randf_range(0.4, 1.2)])


# Dito lang napupunta sa hero ang reward; isang beses lang.
func collect() -> void:
	if claimed:
		return
	claimed = true
	battle.collect(self)

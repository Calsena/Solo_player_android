# FILE: pet.gd
# PURPOSE: Pet ng hero: HP, SP, EXP, level, 4 na bag (tig-isa bawat uri), at model na sumusunod.
# DEPENDS: item_data.gd, models.gd
# VERSION: v2 | 2026-12-30 | Water Spirit at anyo ng na-tame
extends RefCounted

const ItemData := preload("res://scripts/item_data.gd")
const Models := preload("res://scripts/models.gd")
const MAX_LEVEL := 500
const NAME := "Water Spirit"
const WATER := preload("res://assets/shaders/water.gdshader")
const WATER_GLB := "res://assets/pets/water_spirit.glb"  # dito ang Meshy model

var level := 1
var xp := 0
var hp := 60.0
var sp := 100.0
var loot := {}  # pangalan -> bilang
var gear := []  # [{slot, name}]
var bags := {}  # uri -> capacity ng nakakabit na bag; 0 = walang bag
var spare := {}  # uri -> capacity ng bag na tinanggal, para maikabit ulit
var node: Node3D  # model sa mundo
var time := 0.0
var form := {}  # itsura ng na-tame na mob; walang laman = Water Spirit


func load_data(data: Dictionary) -> void:
	level = data.get("level", 1)
	xp = data.get("xp", 0)
	loot = data.get("loot", {}).duplicate()
	gear = data.get("gear", []).duplicate(true)
	spare = data.get("spare", {}).duplicate()
	form = data.get("form", {}).duplicate()
	bags = data.get("bags", {}).duplicate()
	for type in ItemData.BAG_TYPES:
		if not bags.has(type):
			bags[type] = ItemData.DEFAULT_BAG
	hp = max_hp()


func data() -> Dictionary:
	return {"level": level, "xp": xp, "loot": loot, "gear": gear, "bags": bags, "spare": spare, "form": form}


func max_hp() -> float:
	return 50.0 + level * 10


func need_xp() -> int:
	return 500 * level


func gain_xp(amount: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += amount
	while level < MAX_LEVEL and xp >= need_xp():
		xp -= need_xp()
		level += 1
		hp = max_hp()
	if level >= MAX_LEVEL:
		xp = 0


func used(type: String) -> int:
	return ItemData.used(type, gear, loot)


# Ilagay sa bag ng pet hangga't kasya; ibinabalik kung ilan ang nailagay.
func take(item: String, count: int) -> int:
	var type := ItemData.bag_of(item)
	var have: int = loot.get(item, 0)
	var room: int = maxi(bags[type] - used(type), 0) * ItemData.STACK
	if bags[type] > 0:
		room += posmod(-have, ItemData.STACK)  # puwang sa huling patong
	var amount := mini(count, room)
	if amount > 0:
		loot[item] = have + amount
	return amount


# Tanggalin ang bag (kung walang laman) o ikabit ulit ang tinanggal.
func toggle_bag(type: String) -> bool:
	if bags[type] > 0:
		if used(type) > 0:
			return false
		spare[type] = bags[type]
		bags[type] = 0
	else:
		bags[type] = spare.get(type, 0)
		spare.erase(type)
	return true


# Maliit na kasamang hayop na gawa sa basic shapes.
func spawn(parent: Node, at: Vector3) -> void:
	node = make_model(form)
	node.position = at + Vector3(-1.2, 0, 0.6)
	parent.add_child(node)


func title() -> String:
	return form.get("name", NAME)


# Palitan ang anyo ayon sa na-tame na mob.
func set_form(mob: Dictionary) -> void:
	form = {}
	for key in ["name", "shape", "color"]:
		if mob.has(key):
			form[key] = mob[key]
	if form.has("shape"):
		form.boss = false  # maliit lang bilang pet
	if node:
		var old := node
		node = make_model(form)
		node.position = old.position
		node.rotation = old.rotation
		old.get_parent().add_child(node)
		old.queue_free()


static func make_model(look := {}) -> Node3D:
	var root := Node3D.new()
	if not look.is_empty():
		var tamed: Node3D = Models.make(look.name, look)
		tamed.scale = Vector3.ONE * 0.6
		root.add_child(tamed)
	elif ResourceLoader.exists(WATER_GLB):
		var model: Node3D = load(WATER_GLB).instantiate()
		var box: AABB = Models.bounds(model)
		var size := 0.75 / maxf(box.size.y, 0.01)
		model.scale = Vector3.ONE * size
		model.position.y = -box.position.y * size
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var original := mesh.get_active_material(0) as BaseMaterial3D
			var material := _water(Color.WHITE, 0.03 / size)
			if original and original.albedo_texture:
				material.set_shader_parameter("albedo_tex", original.albedo_texture)
			mesh.material_override = material
		root.add_child(model)
	else:  # pansamantala habang wala pa ang Meshy model
		var body := Models.part(root, Models.ball(0.32, 0.6), Color.WHITE, Vector3(0, 0.34, 0))
		body.material_override = _water(Color("4fb8ff"), 0.03)
		var crest := Models.part(root, Models.tube(0.0, 0.14, 0.24), Color.WHITE, Vector3(0, 0.7, 0))
		crest.material_override = body.material_override
		Models.eyes(root, 0.4, 0.3)
	return root


static func _water(tint: Color, wobble: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WATER
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("wobble", wobble)
	return material


# Sumusunod sa likod ng hero.
func follow(hero: Node3D, delta: float) -> void:
	sp = minf(sp + delta * 4.0, 100.0)
	if not node:
		return
	var goal := hero.position + Vector3(-1.2, 0, 0.6)
	var gap := node.position.distance_to(goal)
	if gap > 12.0:  # naiwan nang malayo (teleport o cinematic)
		node.position = goal
		return
	if gap > 0.15:
		time += delta
		var way := goal - node.position
		node.rotation.y = atan2(way.x, way.z)
		node.position = node.position.move_toward(goal, maxf(gap * 3.0, 2.0) * delta)
		node.position.y = absf(sin(time * 10.0)) * 0.12
	else:
		node.position.y = 0.0

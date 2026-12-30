# FILE: pet.gd
# PURPOSE: Pet ng hero: HP, SP, EXP, level, 4 na bag (tig-isa bawat uri), at model na sumusunod.
# DEPENDS: item_data.gd, models.gd
# VERSION: v1 | 2026-12-30
extends RefCounted

const ItemData := preload("res://scripts/item_data.gd")
const Models := preload("res://scripts/models.gd")
const MAX_LEVEL := 500
const NAME := "Pet"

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


func load_data(data: Dictionary) -> void:
	level = data.get("level", 1)
	xp = data.get("xp", 0)
	loot = data.get("loot", {}).duplicate()
	gear = data.get("gear", []).duplicate(true)
	spare = data.get("spare", {}).duplicate()
	bags = data.get("bags", {}).duplicate()
	for type in ItemData.BAG_TYPES:
		if not bags.has(type):
			bags[type] = ItemData.DEFAULT_BAG
	hp = max_hp()


func data() -> Dictionary:
	return {"level": level, "xp": xp, "loot": loot, "gear": gear, "bags": bags, "spare": spare}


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
	node = make_model()
	node.position = at + Vector3(-1.2, 0, 0.6)
	parent.add_child(node)


static func make_model() -> Node3D:
	var root := Node3D.new()
	var fur := Color("f2a65a")
	var light := Color("fff1dc")
	Models.part(root, Models.ball(0.32), fur, Vector3(0, 0.34, 0))
	Models.part(root, Models.ball(0.2), light, Vector3(0, 0.27, 0.17))
	for x in [-0.18, 0.18]:
		Models.part(root, Models.tube(0.0, 0.1, 0.24), fur, Vector3(x, 0.7, 0), Vector3(0, 0, -x * 120))
		Models.part(root, Models.ball(0.09), light, Vector3(x, 0.08, 0.14))
	Models.eyes(root, 0.45, 0.29)
	Models.part(root, Models.ball(0.13), light, Vector3(0, 0.32, -0.34))  # buntot
	return root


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

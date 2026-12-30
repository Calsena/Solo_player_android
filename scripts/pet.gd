# FILE: pet.gd
# PURPOSE: Pet ng hero: HP, SP, EXP, level, 4 na bag (tig-isa bawat uri), at model na sumusunod.
# DEPENDS: item_data.gd, models.gd, stat_data.gd, mob_roster.gd, mob_data.gd, mobs/mob.gd
# VERSION: v4 | 2026-12-30 | umaatake lang sa mob na inatake ng player
extends RefCounted

const ItemData := preload("res://scripts/item_data.gd")
const Models := preload("res://scripts/models.gd")
const StatData := preload("res://scripts/stat_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const Mob := preload("res://scripts/mobs/mob.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const MobData := preload("res://scripts/mob_data.gd")
const HUNT_RANGE := 6.0  # layo mula sa hero na puwedeng atakihin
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
var side := -1.2  # kaliwa o kanan ng hero
var form := {}  # itsura at stats ng na-tame na mob; walang laman = Water Spirit
var prey: Variant  # inaatakeng mob
var down := 0.0  # segundo bago mag-respawn
var wait := 0.0  # oras bago ang susunod na atake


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
	if not form.is_empty() and not form.has("atk"):  # na-tame bago nagkaroon ng stats
		_fill_stats()
	hp = max_hp()


func data() -> Dictionary:
	return {"level": level, "xp": xp, "loot": loot, "gear": gear, "bags": bags, "spare": spare, "form": form}


func max_hp() -> float:
	if form.is_empty():
		return 50.0 + level * 10
	return _grown("hp", 0.12)


# Eksaktong stats ng mob sa level nang ma-tame; lumalaki sa parehong formula ng mob.
func _grown(key: String, rate: float) -> float:
	return form[key] * (1.0 + rate * (level - 1)) / (1.0 + rate * (form.level - 1))


func atk() -> float:
	return _grown("atk", 0.10)


# Para sa lumang save: stats ng mob na may parehong pangalan, sa kasalukuyang level ng pet.
func _fill_stats() -> void:
	var scripts: Array = MobData.SCRIPTS.duplicate()
	for list in MobRoster.LIST:
		scripts.append_array(list)
	for script in scripts:
		if script.DATA.name == form.name:
			var values := Mob.stats(script.DATA, level, 1.0)
			_copy_stats(script.DATA, {"level": level, "hp": values.hp, "atk": values.atk, "pdef": values.pdef, "mdef": values.mdef, "guard": 0.8 * script.DATA.mult})
			return
	form = {}  # wala na ang mob: balik Water Spirit


func _copy_stats(info: Dictionary, stats: Dictionary) -> void:
	for key in ["level", "hp", "atk", "pdef", "mdef", "guard"]:
		form[key] = stats[key]
	form.magic = Mob.is_magic(info)
	for key in ["reach", "cooldown", "speed"]:
		form[key] = info[key]


func need_xp() -> int:
	return 500 * level


func gain_xp(amount: int) -> void:
	if form.is_empty() or level >= MAX_LEVEL:  # Water Spirit: walang EXP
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
	for key in ["name", "shape", "color", "tint", "glb"]:
		if mob.has(key):
			form[key] = mob[key]
	if form.has("shape"):
		form.boss = false  # maliit lang bilang pet
	_copy_stats(mob, mob)
	level = mob.level
	xp = 0
	hp = max_hp()
	prey = null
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


# Umaatake lang kapag may anyo na, at sa mob lang na inatake ng player (tingnan ang assist).
func turn(battle: Node, delta: float) -> void:
	wait -= delta
	if form.is_empty() or not node or down > 0:
		return
	var hero: Node3D = battle.hero
	if hero.hp <= 0 or Graveyard.inside(battle, hero.position):
		prey = null
		return
	if not _valid(battle, prey):
		prey = null
		if battle.pet_auto:  # Auto Battle ng pet: pinakamalapit; hindi gagalawin ang tahimik na boss
			for mob in battle.mobs:
				if _valid(battle, mob) and (mob.angry or not mob.has_meta("tier")) and (not prey or node.position.distance_to(mob.position) < node.position.distance_to(prey.position)):
					prey = mob
	if not prey or wait > 0 or node.position.distance_to(prey.position) > form.reach + 0.3:
		return
	wait = form.cooldown
	var way: Vector3 = prey.position - node.position
	node.rotation.y = atan2(way.x, way.z)
	var model := node.get_child(0) as Node3D
	var rest := model.position
	var lunge := model.create_tween()
	lunge.tween_property(model, "position", rest + Vector3(0, 0, 0.5), 0.1)
	lunge.tween_property(model, "position", rest, 0.15)
	var dealt := StatData.damage(atk(), prey.mdef if form.magic else prey.pdef)
	prey.pet_hit()
	prey.hurt(dealt)
	prey.flinch()
	battle._popup(prey.position, str(int(dealt)), Color("8fe0ff"))
	if prey.hp <= 0:
		battle._reward(prey)
		prey = null


# Tinatawag ng player_attack kapag tinamaan ng player ang mob.
func assist(mob: Variant) -> void:
	if not form.is_empty():
		prey = mob


func _valid(battle: Node, mob: Variant) -> bool:
	return is_instance_valid(mob) and mob.hp > 0 and battle.mobs.has(mob) and battle.hunt.allows(mob) and battle.hero.position.distance_to(mob.position) < HUNT_RANGE


func hurt(battle: Node, damage: float) -> void:
	hp = maxf(hp - damage, 0.0)
	battle._popup(node.position, str(int(damage)), Color("ff6b5e"))
	if hp > 0:
		return
	down = 3.0
	prey = null
	node.visible = false
	for mob in battle.mobs:
		if mob.foe == "pet":
			mob.calm()


func revive(hero: Node3D) -> void:
	down = 0.0
	prey = null
	hp = max_hp()
	sp = 100.0
	if node:
		node.visible = true
		node.position = hero.position + Vector3(side, 0, 0.6)


# Sumusunod sa likod ng hero, o lumalapit sa inaatake.
func follow(hero: Node3D, delta: float) -> void:
	sp = minf(sp + delta * 4.0, 100.0)
	if not node:
		return
	if down > 0:  # patay: babalik sa tabi ng hero, malinis ang estado
		down -= delta
		if down <= 0:
			revive(hero)
		return
	hp = minf(hp + max_hp() * 0.01 * delta, max_hp())
	var goal := hero.position + Vector3(side, 0, 0.6)
	if is_instance_valid(prey):
		var from: Vector3 = node.position - prey.position
		from.y = 0.0
		goal = prey.position + from.normalized() * form.reach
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

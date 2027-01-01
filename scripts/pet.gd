# FILE: pet.gd
# PURPOSE: Pet ng hero: HP, SP, EXP, level, 4 na bag (tig-isa bawat uri), at model na sumusunod.
# DEPENDS: item_data.gd, models.gd, stat_data.gd, mob_roster.gd, mob_data.gd, mobs/mob.gd
# VERSION: v5 | 2026-12-30 | aggro 100-300 m (Settings); tumatakbo pabalik sa 300 m
extends RefCounted

const ItemData := preload("res://scripts/item_data.gd")
const Models := preload("res://scripts/models.gd")
const StatData := preload("res://scripts/stat_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const Mob := preload("res://scripts/mobs/mob.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const MobData := preload("res://scripts/mob_data.gd")
const REST := 60 * 60  # segundo bago puwedeng i-summon ulit ang namatay na pet
const LEASH := 300.0  # metro: ganito kalayo sa player, iiwan ang laban at tatakbo pabalik
const RUN_SPEED := 9.0  # pinakamabilis na takbo ng pet, metro bawat segundo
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
var locked: Variant = null  # target lock ng pet
var resting := []  # mga pet na nasa bag ng player: {form, level, xp, ready_at}
var down := 0.0  # segundo bago mag-respawn
var returning := false  # tumatakbo pabalik sa player; hindi muna umaatake
var wait := 0.0  # oras bago ang susunod na atake
var fx := {}  # mga status ng pet (mob_skills.gd)
var waits := {}  # active -> segundo ng cooldown
var bled_at := Vector3.ZERO
var wind_at := 0  # Second Wind


func load_data(data: Dictionary) -> void:
	level = data.get("level", 1)
	xp = data.get("xp", 0)
	loot = data.get("loot", {}).duplicate()
	gear = data.get("gear", []).duplicate(true)
	spare = data.get("spare", {}).duplicate()
	form = data.get("form", {}).duplicate()
	resting = data.get("resting", []).duplicate(true)
	bags = data.get("bags", {}).duplicate()
	for type in ItemData.BAG_TYPES:
		if not bags.has(type):
			bags[type] = ItemData.DEFAULT_BAG
	if not form.is_empty() and not form.has("atk"):  # na-tame bago nagkaroon ng stats
		_fill_stats()
	hp = max_hp()


func data() -> Dictionary:
	return {"level": level, "xp": xp, "loot": loot, "gear": gear, "bags": bags, "spare": spare, "form": form, "resting": resting}


func max_hp() -> float:
	if form.is_empty():
		return 50.0 + level * 10
	return _grown("hp", 0.12) * (1.0 + MobSkills.total(skills(), "hp"))


# Eksaktong stats ng mob sa level nang ma-tame; lumalaki sa parehong formula ng mob.
func _grown(key: String, rate: float) -> float:
	return form[key] * (1.0 + rate * (level - 1)) / (1.0 + rate * (form.level - 1))


func atk() -> float:
	return _grown("atk", 0.10) * MobSkills.power(skills(), fx, hp / max_hp())


# Skills ng na-tame; walang laman ang Water Spirit at ang mga lumang save.
func skills() -> Dictionary:
	if not form.has("skills"):
		return MobSkills.none()
	var own: Dictionary = form.skills.duplicate()  # kopya: hindi sine-save ang "ranks"
	own.ranks = _ranks(own, level)
	return own


# Salitan bawat 3 level: passive 1, passive 2, active 1, active 2, ultimate (Lv 3, 6, 9, 12, 15, 18...).
func _ranks(own: Dictionary, at: int) -> Dictionary:
	var turns := [own.p[0] if own.p.size() > 0 else "", own.p[1] if own.p.size() > 1 else "",
		own.a[0] if own.a.size() > 0 else "", own.a[1] if own.a.size() > 1 else "", own.get("u", "")]
	var ranks := {}
	for turn in turns.size():
		if turns[turn] != "":
			ranks[turns[turn]] = mini((at - 3 * (turn + 1) + 15) / 15, MobSkills.MAX_RANK)
	return ranks


func rank(id: String) -> int:
	return skills().get("ranks", {}).get(id, 0)


# Pangalan na may rank, hal. "Fierce II".
func ranked(id: String, base: String) -> String:
	var at := rank(id)
	return base if at == 0 else "%s %s" % [base, MobSkills.roman(at)]


func defense(magic: bool) -> float:
	return form.get("mdef" if magic else "pdef", 0.0) * (1.0 + MobSkills.total(skills(), "mdef" if magic else "pdef"))


# Active (0, 1) o ultimate (2) sa slot; "" kung wala.
func skill_at(index: int) -> String:
	var own := skills()
	if index == 2:
		return own.u
	return own.a[index] if index < own.a.size() else ""


# Gamitin ang skill ng pet. "manual" = may paliwanag kapag hindi tumuloy.
func use_skill(battle: Node, index: int, manual := false) -> bool:
	var id := skill_at(index)
	var hero: Node3D = battle.hero
	if id == "" or not node or down > 0 or hero.hp <= 0 or battle.cinema or battle.indoors or MobSkills.held(fx) or fx.has("fear") or fx.has("silence") or waits.get(id, 0.0) > 0:
		return false
	var info: Dictionary = MobSkills.ACTIVES[id]
	var boost: float = 1.0 + MobSkills.RANK_POWER * rank(id)
	if info.has("heal"):
		if not manual and hp > max_hp() * 0.7 and hero.hp > hero.max_hp * 0.7:
			return false
		hp = minf(hp + max_hp() * info.heal * boost, max_hp())
		hero.hp = minf(hero.hp + hero.max_hp * info.heal * boost, hero.max_hp)
		hero.bar.value = hero.hp
		battle._refresh()
	elif info.has("cleanse"):
		if not manual and not MobSkills.BAD.any(func(kind): return fx.has(kind) or hero.fx.has(kind)):
			return false
		MobSkills.cleanse(fx)
		MobSkills.cleanse(hero.fx)
	elif info.has("me") or info.has("ally"):
		var fighting: bool = battle.mobs.any(func(mob): return mob.angry)
		if not manual and not fighting:
			return false
		var buff: Array = info.get("me", info.get("ally", [])).duplicate()
		buff[2] = buff[2] * boost
		if buff[0] == "guard":
			buff[2] = minf(buff[2], 0.8)  # hindi puwedeng maging immune
		MobSkills.put(fx if info.has("me") else hero.fx, buff)
	else:
		var targets := _targets(battle, info)
		if targets.is_empty():
			if manual:
				battle._popup(hero.position, "No target", Color("9fb0c8"))
			return false
		node.rotation.y = atan2(targets[0].position.x - node.position.x, targets[0].position.z - node.position.z)
		for mob in targets:
			for n in info.get("hits", 1):
				if mob.hp > 0:
					_strike(battle, mob, info.get("hit", 0.0) * boost, _foe(info, boost), info.get("drain", 0.0))
	waits[id] = info.cd * (1.0 - MobSkills.RANK_CD * rank(id))
	battle._popup(node.position + Vector3(0, 0.5, 0), ranked(id, info.name), Color("8fe0ff"))
	return true


# Status sa kalaban; ang lakas ng damage bawat segundo lang ang lumalaki sa rank.
func _foe(info: Dictionary, boost: float) -> Array:
	var status: Array = info.get("foe", []).duplicate()
	if status and status[0] in ["poison", "burn", "tempest", "bleed"]:
		status[2] = status[2] * boost
	return status


# Una ang inaatake ng pet; kapag "area", kasama ang mga galit na mob sa paligid nito.
func _targets(battle: Node, info: Dictionary) -> Array:
	var radius: float = MobSkills.ULT_AREA if info.has("ult") else MobSkills.AREA
	var reach: float = info.get("range", radius if info.has("area") else form.reach + 0.5)
	var close := func(mob: Variant) -> bool: return _reachable(battle, mob) and node.position.distance_to(mob.position) <= reach
	var first: Variant = null
	for mob in [prey, locked, battle.target]:
		if close.call(mob):
			first = mob
			break
	if not first:
		return []
	var found := [first]
	if info.has("area"):
		for mob in battle.mobs:
			if mob != first and mob.angry and _reachable(battle, mob) and first.position.distance_to(mob.position) <= radius and found.size() < info.get("most", 99):
				found.append(mob)
	return found


# Isang tama ng pet, kasama ang passives ng pet at ng kalaban. mult 0 = status lang.
func _strike(battle: Node, mob: Variant, mult: float, status := [], drain := 0.0) -> void:
	var own := skills()
	var magic: bool = form.magic
	var guard: float = mob.mdef if magic else mob.pdef
	var pierce: float = guard * MobSkills.total(own, "mpen" if magic else "ppen")
	var bite: float = StatData.damage(atk(), guard, pierce)
	mob.pet_hit()
	if MobSkills.misses(fx):  # paralysis o blind ng pet
		battle._popup(mob.position, "MISS", Color("9fb0c8"))
		return
	var dealt := 0.0
	if mult > 0:
		dealt = StatData.damage(atk() * mult, guard, pierce) * (1.0 + battle.bonus("beast") + MobSkills.total(own, "slayer" if mob.has_meta("tier") else "hunter"))
		var crit: bool = randf() < MobSkills.total(own, "crit")
		if crit:
			dealt *= StatData.CRIT_POWER + MobSkills.total(own, "critdmg")
		dealt = MobSkills.incoming(mob.skills, mob.fx, dealt, magic)
		if dealt <= 0:
			battle._popup(mob.position, "DODGE", Color("9fb0c8"))
			return
	if status:
		var strength: float = status[2] * bite if status[0] in ["poison", "burn", "tempest", "bleed"] else status[2]
		MobSkills.put(mob.fx, status, strength, mob.skills)
	if mult > 0 and randf() < MobSkills.total(own, "venom"):
		MobSkills.put(mob.fx, ["poison", 3.0, 0.0], bite * 0.2)
	if mult > 0 and randf() < MobSkills.total(own, "frost"):
		MobSkills.put(mob.fx, ["slow", 2.0, 0.3], -1.0, mob.skills)
	if dealt <= 0:
		return
	var back: float = dealt * (MobSkills.total(mob.skills, "thorns") + MobSkills.value(mob.fx, "reflect"))
	if node.position.distance_to(mob.position) < 2.5:
		back += mob.atk * MobSkills.total(mob.skills, "scorch")
	mob.hurt(dealt)
	mob.flinch()
	battle._popup(mob.position, str(int(dealt)), Color("8fe0ff"))
	hp = minf(hp + dealt * (MobSkills.total(own, "steal") + drain), max_hp())
	if back > 0 and hp > 1.0:
		hurt(battle, minf(back, hp - 1.0))
	if mob.hp <= 0:
		battle._reward(mob)
		if is_same(prey, mob):
			prey = null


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


# Ibinabalik ang mga skill na tumaas ang rank (para sa popup).
func gain_xp(amount: int) -> PackedStringArray:
	var news := PackedStringArray()
	if form.is_empty() or level >= MAX_LEVEL:  # Water Spirit: walang EXP
		return news
	var before: Dictionary = skills().get("ranks", {})
	xp += amount
	while level < MAX_LEVEL and xp >= need_xp():
		xp -= need_xp()
		level += 1
		hp = max_hp()
	if level >= MAX_LEVEL:
		xp = 0
	var after: Dictionary = skills().get("ranks", {})
	for id: String in after:
		if after[id] > before.get(id, 0):
			var info: Dictionary = MobSkills.PASSIVES.get(id, MobSkills.ACTIVES.get(id, {}))
			news.append("%s!" % ranked(id, info.name))
	return news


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


# Maliit na kasamang hayop na gawa sa basic shapes.
func spawn(parent: Node, at: Vector3) -> void:
	node = make_model(form)
	node.position = at + Vector3(-1.2, 0, 0.6)
	parent.add_child(node)


func title() -> String:
	return form.get("name", NAME)


# Anyo ng boss pet na ilalagay sa Pet Bag (parehong laman ng ginagawa ng set_form).
func boss_form(mob: Dictionary) -> Dictionary:
	var keep := form
	form = {}
	for key in ["name", "shape", "color", "tint", "glb", "skills"]:
		if mob.has(key):
			form[key] = mob[key]
	if form.has("shape"):
		form.boss = false  # maliit lang bilang pet
	_copy_stats(mob, mob)
	var made := form
	form = keep
	return made


# Palitan ang anyo ayon sa na-tame na mob.
func set_form(mob: Dictionary) -> void:
	form = {}
	fx.clear()
	for key in ["name", "shape", "color", "tint", "glb", "skills"]:
		if mob.has(key):
			form[key] = mob[key]
	if form.has("shape"):
		form.boss = false  # maliit lang bilang pet
	_copy_stats(mob, mob)
	level = mob.level
	xp = 0
	hp = max_hp()
	prey = null
	locked = null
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


# Umaatake lang kapag may anyo na. Uunahin ang naka-lock, sunod ang umaatake sa player (Auto Protect),
# sunod ang inatake ng player (tingnan ang assist).
func turn(battle: Node, delta: float) -> void:
	wait -= delta * MobSkills.speed(skills(), fx, hp / max_hp())
	for id in waits:
		waits[id] -= delta
	if form.is_empty() or not node or down > 0:
		return
	var dot := MobSkills.tick(fx, delta, node.position.distance_to(bled_at) > 0.01)
	bled_at = node.position
	if dot > 0:
		hurt(battle, dot)
		if down > 0:
			return
	hp = minf(hp + max_hp() * MobSkills.total(skills(), "regen") * delta, max_hp())
	if MobSkills.held(fx) or fx.has("fear"):
		return
	var hero: Node3D = battle.hero
	if hero.hp <= 0 or Graveyard.inside(battle, hero.position):
		prey = null
		return
	if battle.pet_follow:  # Pet Follow (skill slot 4)
		prey = null
		locked = null
		return
	if node.position.distance_to(hero.position) >= LEASH:
		_go_back(battle)
	if returning:
		prey = null
		return
	if not _reachable(battle, locked):
		locked = null
	var guard: Variant = _guard(battle) if battle.pet_protect else null
	if locked:
		prey = locked
	elif guard:
		prey = guard
	elif not _valid(battle, prey):
		prey = null
		if battle.pet_auto:  # Auto Battle ng pet: pinakamalapit; hindi gagalawin ang tahimik na boss
			for mob in battle.mobs:
				if _valid(battle, mob) and (mob.angry or not mob.has_meta("tier")) and (not prey or node.position.distance_to(mob.position) < node.position.distance_to(prey.position)):
					prey = mob
	for i in 3:
		if battle.pet_skill_auto[i] and use_skill(battle, i):
			return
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
	_strike(battle, prey, 1.0)


# Tinatawag ng player_attack kapag tinamaan ng player ang mob.
func assist(mob: Variant) -> void:
	if not form.is_empty() and not returning and not is_instance_valid(locked):
		prey = mob


func _valid(battle: Node, mob: Variant) -> bool:
	return _reachable(battle, mob) and battle.hunt.allows(mob)


func _reachable(battle: Node, mob: Variant) -> bool:
	# Aggro: sinusukat mula sa pet o sa player; hindi lalampas sa LEASH mula sa player.
	if node == null or not is_instance_valid(mob) or mob.hp <= 0 or not battle.mobs.has(mob):
		return false
	var from_hero: float = battle.hero.position.distance_to(mob.position)
	return from_hero < LEASH and minf(from_hero, node.position.distance_to(mob.position)) < battle.pet_range


# Lampas sa LEASH: bibitaw sa laban, at kakalma ang mga mob na humahabol sa pet.
func _go_back(battle: Node) -> void:
	returning = true
	prey = null
	locked = null
	for mob in battle.mobs:
		if mob.angry and mob.foe == "pet":
			mob.calm()


# Mob na umaatake sa player: ang target ng player kung isa siya roon, kung hindi ang pinakamalapit.
func _guard(battle: Node) -> Variant:
	var threatens := func(mob: Variant) -> bool: return _reachable(battle, mob) and mob.angry and mob.foe == "hero"
	if threatens.call(battle.target):
		return battle.target
	if threatens.call(prey):
		return prey
	var best: Variant = null
	for mob in battle.mobs:
		if threatens.call(mob) and (not best or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(best.position)):
			best = mob
	return best


func toggle_lock(battle: Node) -> void:
	if is_instance_valid(locked):
		locked = null
		return
	if form.is_empty() or not node or down > 0:
		battle._popup(battle.hero.position, "No pet", Color("9fb0c8"))
		return
	var nearest: Array = battle.mobs.duplicate()
	nearest.sort_custom(func(a, b): return node.position.distance_to(a.position) < node.position.distance_to(b.position))
	for mob in [prey, battle.target] + nearest:
		if _reachable(battle, mob) and (mob == prey or mob == battle.target or mob.angry or not mob.has_meta("tier")):
			locked = mob
			prey = mob
			return
	battle._popup(battle.hero.position, "No target", Color("9fb0c8"))


func hurt(battle: Node, damage: float) -> void:
	var wind := MobSkills.total(skills(), "wind")
	if wind > 0 and damage >= hp and int(Time.get_unix_time_from_system()) >= wind_at:
		wind_at = int(Time.get_unix_time_from_system()) + 180
		damage = 0.0
		hp = max_hp() * wind
	hp = maxf(hp - damage, 0.0)
	battle._popup(node.position, str(int(damage)), Color("ff6b5e"))
	if hp > 0:
		return
	if not form.is_empty():
		_fall(battle)
	down = 3.0
	fx.clear()
	returning = false
	prey = null
	locked = null
	node.visible = false
	for mob in battle.mobs:
		if mob.foe == "pet":
			mob.calm()


# Namatay ang na-tame na pet: magiging bilog na liwanag, babalik sa bag, at Water Spirit muna.
func _fall(battle: Node) -> void:
	_light_ball(battle)
	battle._popup(node.position, "%s returned to your bag" % title(), Color("fff2a8"))
	resting.append({"form": form, "level": level, "xp": xp, "ready_at": int(Time.get_unix_time_from_system()) + REST})
	form = {}
	level = 1
	xp = 0
	_swap_model(node.position)
	node.visible = false
	battle._store.call_deferred()


# Lumiliit ang pet papasok sa liwanag, aangat, lilipad sa player, at maglalaho.
func _light_ball(battle: Node) -> void:
	var ball := Node3D.new()
	ball.position = node.position + Vector3(0, 0.5, 0)
	node.get_parent().add_child(ball)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 0.95, 0.6, 0.95)
	for spec in [[0.3, 0.95], [0.55, 0.35]]:  # gitna at sinag sa paligid
		var glow := material.duplicate() as StandardMaterial3D
		glow.albedo_color.a = spec[1]
		var shell := Models.part(ball, Models.ball(spec[0], spec[0] * 2), Color.WHITE, Vector3.ZERO)
		shell.material_override = glow
	var light := OmniLight3D.new()
	light.light_color = Color("ffe48a")
	light.light_energy = 3.0
	ball.add_child(light)
	var ghost := make_model(form)
	ghost.position = node.position
	node.get_parent().add_child(ghost)
	var shrink := ghost.create_tween().set_parallel()
	shrink.tween_property(ghost, "scale", Vector3.ONE * 0.01, 0.5)
	shrink.tween_property(ghost, "position", ball.position, 0.5)
	shrink.chain().tween_callback(ghost.queue_free)
	ball.scale = Vector3.ONE * 0.01
	var hero: Node3D = battle.hero
	var from: Vector3 = ball.position + Vector3(0, 1.4, 0)
	var flight := ball.create_tween()
	flight.tween_property(ball, "scale", Vector3.ONE, 0.5)
	flight.tween_property(ball, "position", from, 0.6).set_trans(Tween.TRANS_SINE)
	flight.tween_method(func(t: float): ball.position = from.lerp(hero.position + Vector3(0, 1.0, 0), t), 0.0, 1.0, 0.7)
	flight.tween_property(ball, "scale", Vector3.ONE * 0.01, 0.3)
	flight.tween_callback(ball.queue_free)


func _swap_model(at: Vector3) -> void:
	if not node:
		return
	var old := node
	node = make_model(form)
	node.position = at
	old.get_parent().add_child(node)
	old.queue_free()


# Segundo na natitira bago puwede ulit.
func rest_left(entry: Dictionary) -> int:
	return maxi(entry.ready_at - int(Time.get_unix_time_from_system()), 0)


# Ilabas ang pet mula sa bag; ang kasalukuyang na-tame (kung meron) ang papasok kapalit.
func summon(battle: Node, index: int) -> void:
	var entry: Dictionary = resting.pop_at(index)
	if not form.is_empty():
		resting.append({"form": form, "level": level, "xp": xp, "ready_at": 0})
	form = entry.form
	level = entry.level
	xp = entry.xp
	hp = max_hp()
	sp = 100.0
	down = 0.0
	returning = false
	prey = null
	locked = null
	fx.clear()
	_swap_model(battle.hero.position + Vector3(side, 0, 0.6))
	battle._popup(battle.hero.position, "%s summoned!" % title(), Color("fff2a8"))
	battle._store()


# Pagpasok sa graveyard: wala nang cooldown, at babalik agad ang huling namatay.
func visit_graveyard(battle: Node) -> void:
	if resting.is_empty():
		return
	for entry in resting:
		entry.ready_at = 0
	if form.is_empty():
		summon(battle, resting.size() - 1)
	else:
		battle._store()


func revive(hero: Node3D) -> void:
	down = 0.0
	returning = false
	prey = null
	fx.clear()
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
	if gap > LEASH + 50.0:  # teleport o cinematic lang; sa karaniwang layo ay tatakbo
		node.position = goal
		returning = false
		return
	if returning and gap < 1.0:
		returning = false
	_animate(gap > 0.15)
	if gap > 0.15:
		time += delta
		var way := goal - node.position
		node.rotation.y = atan2(way.x, way.z)
		var pace: float = (1.0 + MobSkills.total(skills(), "speed")) * MobSkills.pace(fx)
		if not fx.has("root") and not MobSkills.held(fx):
			node.position = node.position.move_toward(goal, clampf(gap * 3.0, 2.0, RUN_SPEED) * pace * delta)
		node.position.y = 0.0 if returning or gap > 3.0 else absf(sin(time * 10.0)) * 0.12  # malayo: takbo, walang talon
	else:
		node.position.y = 0.0


# Takbo o idle ng na-tame na mob na may sariling animation.
func _animate(moving: bool) -> void:
	if form.is_empty() or node.get_child_count() == 0 or not node.get_child(0).has_meta("anim"):
		return
	var model := node.get_child(0)
	var anim: AnimationPlayer = model.get_meta("anim")
	var clips: Dictionary = model.get_meta("clips", {"idle": "Idle_4", "run": "Running"})
	var clip: String = clips.run if moving else clips.idle
	if clip == "":
		anim.stop()
	elif anim.current_animation != clip:
		anim.play(clip)
